import Foundation
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Cópia de segurança completa em JSON: treinos, rotinas, exercícios teus, notas.
///
/// Ao contrário do CSV (que é para folhas de cálculo), esta volta a entrar na app.
/// Importar não duplica: treinos e rotinas têm um `uuid`, e o que já existe é saltado.
/// Por isso podes importar a mesma cópia duas vezes sem estragar nada.
enum CopiaSeguranca {
    static let versao = 1

    // MARK: O formato do ficheiro (Codable = o Swift converte de/para JSON sozinho)

    struct Ficheiro: Codable, Equatable {
        var versao: Int
        var criadaEm: Date
        var exercicios: [ExercicioJSON]
        var rotinas: [RotinaJSON]
        var treinos: [TreinoJSON]
    }

    /// Um exercício do catálogo só leva o que a pessoa mudou (notas, descanso);
    /// um criado por ela leva tudo.
    struct ExercicioJSON: Codable, Equatable {
        var ref: String
        var nome: String
        var musculo: String
        var equipamento: String
        var tipo: String
        var personalizado: Bool
        var notas: String
        var descanso: Int
    }

    struct RotinaJSON: Codable, Equatable {
        var uuid: UUID
        var nome: String
        var itens: [ItemJSON]
    }

    struct ItemJSON: Codable, Equatable {
        var ordem: Int
        var exercicio: String
        var series: Int
        var repeticoes: Int
        /// Opcionais: cópias feitas antes da v0.5 não os têm.
        var repeticoesMax: Int?
        var aquecimento: Int?
        var segundos: Int
    }

    struct TreinoJSON: Codable, Equatable {
        var uuid: UUID
        var inicio: Date
        var fim: Date?
        var rotina: String?
        var rotinaID: UUID?
        var series: [SerieJSON]
    }

    struct SerieJSON: Codable, Equatable {
        var exercicio: String
        var nomeExercicio: String
        var posicaoExercicio: Int
        var ordem: Int
        var pesoKg: Double
        var repeticoes: Int
        var segundos: Int
        var feita: Bool
        var aquecimento: Bool
    }

    /// Como um exercício é identificado no ficheiro: o id do catálogo, ou
    /// "meu:" + nome nos criados pela pessoa (esses não têm id).
    static func ref(_ e: Exercise) -> String {
        e.seedID.isEmpty ? "meu:\(e.name)" : e.seedID
    }

    // MARK: Exportar

    static func criar(_ context: ModelContext) throws -> Ficheiro {
        let exercicios = try context.fetch(FetchDescriptor<Exercise>())
            .filter { $0.isCustom || !$0.notes.isEmpty || $0.restSeconds > 0 }
            .map {
                ExercicioJSON(ref: ref($0), nome: $0.name, musculo: $0.muscleGroup, equipamento: $0.equipment,
                              tipo: $0.kindRaw, personalizado: $0.isCustom, notas: $0.notes, descanso: $0.restSeconds)
            }
        let rotinas = try context.fetch(FetchDescriptor<Routine>(sortBy: [SortDescriptor(\.name)])).map { r in
            RotinaJSON(uuid: r.uuid ?? UUID(), nome: r.name, itens: r.sortedItems.compactMap { i in
                i.exercise.map {
                    ItemJSON(ordem: i.order, exercicio: ref($0), series: i.targetSets,
                             repeticoes: i.targetReps, repeticoesMax: i.repsMax, aquecimento: i.warmupSets,
                             segundos: i.targetSeconds)
                }
            })
        }
        // Só treinos terminados: o que está a decorrer ainda não é história.
        let terminados = FetchDescriptor<Workout>(predicate: #Predicate { $0.endedAt != nil },
                                                  sortBy: [SortDescriptor(\.startedAt)])
        let treinos = try context.fetch(terminados).map { t in
            TreinoJSON(uuid: t.uuid ?? UUID(), inicio: t.startedAt, fim: t.endedAt, rotina: t.routineName,
                       rotinaID: t.routineID, series: t.allSets
                .sorted { ($0.exerciseOrder, $0.order) < ($1.exerciseOrder, $1.order) }
                .map { s in
                    SerieJSON(exercicio: s.exercise.map(ref) ?? "", nomeExercicio: s.exercise?.name ?? s.exerciseName,
                              posicaoExercicio: s.exerciseOrder, ordem: s.order, pesoKg: s.weightKg,
                              repeticoes: s.reps, segundos: s.durationSeconds, feita: s.isDone, aquecimento: s.isWarmup)
                })
        }
        return Ficheiro(versao: versao, criadaEm: .now, exercicios: exercicios, rotinas: rotinas, treinos: treinos)
    }

    static func json(_ f: Ficheiro) throws -> Data {
        let e = JSONEncoder()
        e.outputFormatting = [.prettyPrinted, .sortedKeys]
        e.dateEncodingStrategy = .iso8601
        return try e.encode(f)
    }

    static func ler(_ dados: Data) throws -> Ficheiro {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        let f = try d.decode(Ficheiro.self, from: dados)
        guard f.versao <= versao else { throw Erro.versaoNova }
        return f
    }

    enum Erro: LocalizedError {
        case versaoNova
        var errorDescription: String? {
            "Esta cópia foi feita por uma versão mais nova do Sísifo. Atualiza a app e tenta outra vez."
        }
    }

    // MARK: Importar

    struct Resultado: Equatable {
        var treinos = 0
        var rotinas = 0
        var exercicios = 0
        var texto: String {
            if treinos + rotinas + exercicios == 0 { return "Já tinhas tudo o que estava na cópia." }
            return "Entraram \(treinos) treinos, \(rotinas) rotinas e \(exercicios) exercícios teus."
        }
    }

    /// Junta a cópia ao que já existe. Ou entra tudo ou nada (rollback se falhar).
    static func importar(_ f: Ficheiro, em context: ModelContext) throws -> Resultado {
        var r = Resultado()
        var porRef: [String: Exercise] = [:]
        for e in try context.fetch(FetchDescriptor<Exercise>()) { porRef[ref(e)] = e }

        for e in f.exercicios {
            if let existente = porRef[e.ref] {
                if existente.notes.isEmpty { existente.notes = e.notas }
                if existente.restSeconds == 0 { existente.restSeconds = e.descanso }
            } else if e.personalizado {
                let novo = Exercise(name: e.nome, muscleGroup: e.musculo, equipment: e.equipamento, isCustom: true,
                                    kind: ExerciseKind(rawValue: e.tipo) ?? .weightReps)
                novo.notes = e.notas
                novo.restSeconds = e.descanso
                context.insert(novo)
                porRef[e.ref] = novo
                r.exercicios += 1
            }
        }

        let rotinasExistentes = Set(try context.fetch(FetchDescriptor<Routine>()).compactMap(\.uuid))
        for rj in f.rotinas where !rotinasExistentes.contains(rj.uuid) {
            let rotina = Routine(name: rj.nome)
            rotina.uuid = rj.uuid
            context.insert(rotina)
            for i in rj.itens {
                guard let ex = porRef[i.exercicio] else { continue }
                let item = RoutineItem(order: i.ordem, targetSets: i.series, targetReps: i.repeticoes,
                                       targetRepsMax: i.repeticoesMax, exercise: ex)
                item.targetSeconds = i.segundos
                item.warmupSets = i.aquecimento ?? 0
                context.insert(item)
                item.routine = rotina
            }
            r.rotinas += 1
        }

        let treinosExistentes = Set(try context.fetch(FetchDescriptor<Workout>()).compactMap(\.uuid))
        for tj in f.treinos where !treinosExistentes.contains(tj.uuid) {
            let treino = Workout(startedAt: tj.inicio, routineName: tj.rotina, routineID: tj.rotinaID)
            treino.uuid = tj.uuid
            treino.endedAt = tj.fim
            context.insert(treino)
            for sj in tj.series {
                let s = WorkoutSet(exerciseOrder: sj.posicaoExercicio, order: sj.ordem, weightKg: sj.pesoKg,
                                   reps: sj.repeticoes, durationSeconds: sj.segundos, exercise: porRef[sj.exercicio])
                s.exerciseName = sj.nomeExercicio
                s.isDone = sj.feita
                s.isWarmup = sj.aquecimento
                context.insert(s)
                s.workout = treino
            }
            r.treinos += 1
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return r
    }
}

/// A cópia como documento, para o `.fileExporter` a gravar no Ficheiros.
///
/// Primeiro tentei um ShareLink, como no CSV, mas o ShareLink gera o ficheiro
/// noutra thread, e o contexto do SwiftData só se pode usar na thread principal:
/// a folha de partilha nem abria. Aqui os dados são lidos antes, na thread principal.
struct CopiaDocumento: FileDocument {
    static let readableContentTypes: [UTType] = [.json]
    let dados: Data

    init(dados: Data) { self.dados = dados }

    init(configuration: ReadConfiguration) throws {
        dados = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: dados)
    }

    static var nome: String { "sisifo-\(Date.now.formatted(.iso8601.year().month().day()))" }
}
