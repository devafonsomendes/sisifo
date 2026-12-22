import Foundation
import SwiftData

/// Lê o ficheiro exercicios.json e junta o catálogo à base de dados.
///
/// Corre em todos os arranques e é idempotente (correr duas vezes = correr uma):
///   - exercício do catálogo que ainda não existe → é inserido;
///   - exercício que já existe (pelo `seedID`, ou pelo nome se veio da versão antiga
///     do JSON sem `id`) → só se preenchem os campos novos que estiverem vazios.
/// Nunca apaga nada e nunca toca em exercícios personalizados (`isCustom`).
///
/// Porque não "só no primeiro arranque": a versão antiga fazia `fetchCount == 0`,
/// por isso um JSON maior nunca chegava a uma app já instalada. Assim chega.
///
/// Consequência: se um dia apagares um exercício do catálogo, ele volta no
/// arranque seguinte. Para esconder exercícios usa `isArchived` (fase 2 do plano),
/// nunca `context.delete`.
enum ExerciciosIniciais {
    /// O formato de cada linha do JSON. Os campos novos são opcionais para o
    /// decoder também aceitar o ficheiro antigo (só name/muscleGroup/equipment).
    struct Item: Decodable {
        let id: String?
        let name: String
        let nameEn: String?
        let muscleGroup: String
        let secondaryMuscles: [String]?
        let equipment: String
        let kind: ExerciseKind?
        /// Outros nomes por que se procura o exercício ("fly na máquina" → Peck deck).
        /// Não ficam na base de dados: só servem a pesquisa, e assim mudam com o JSON.
        let aliases: [String]?
    }

    static func lerCatalogo(bundle: Bundle = .main) throws -> [Item] {
        guard let url = bundle.url(forResource: "exercicios", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode([Item].self, from: Data(contentsOf: url))
    }

    /// Chamado em cada arranque, por BaseDeDados.abrir().
    static func carregarSeNecessario(em context: ModelContext) throws {
        try sincronizar(try lerCatalogo(), em: context)
    }

    /// Separado de `carregarSeNecessario` para os testes poderem passar itens à mão.
    static func sincronizar(_ items: [Item], em context: ModelContext) throws {
        let existentes = try context.fetch(
            FetchDescriptor<Exercise>(predicate: #Predicate { !$0.isCustom })
        )
        // `uniquingKeysWith` em vez de `uniqueKeysWithValues`: se houver duplicados
        // (ex.: dois iPhones com iCloud), não rebenta, fica com o primeiro.
        var porSeed = Dictionary(
            existentes.filter { !$0.seedID.isEmpty }.map { ($0.seedID, $0) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
        let porNome = Dictionary(
            existentes.filter { $0.seedID.isEmpty }.map { ($0.name, $0) },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )

        var mudou = false
        for item in items {
            let seed = item.id ?? item.name
            if let ex = porSeed[seed] ?? porNome[item.name] {
                mudou = completar(ex, com: item, seed: seed) || mudou
            } else {
                let novo = Exercise(name: item.name, muscleGroup: item.muscleGroup, equipment: item.equipment)
                _ = completar(novo, com: item, seed: seed)
                context.insert(novo)
                porSeed[seed] = novo
                mudou = true
            }
        }
        if mudou { try context.save() }
    }

    /// Preenche só o que está vazio, para não estragar o que já lá está.
    /// Devolve `true` se alterou alguma coisa.
    private static func completar(_ ex: Exercise, com item: Item, seed: String) -> Bool {
        var mudou = false
        // O tipo só se define quando o exercício recebe o seedID (inserção nova ou
        // upgrade da versão antiga). Depois disso, se o mudares na app, fica o teu.
        if ex.seedID.isEmpty {
            ex.seedID = seed
            if let kind = item.kind { ex.kind = kind }
            mudou = true
        }
        if ex.nameEn.isEmpty, let en = item.nameEn { ex.nameEn = en; mudou = true }
        if ex.secondaryMuscles.isEmpty, let sec = item.secondaryMuscles, !sec.isEmpty {
            ex.secondaryMuscles = sec; mudou = true
        }
        return mudou
    }
}

/// Sinónimos de pesquisa, por `seedID`, lidos do JSON uma vez quando são precisos.
enum Sinonimos {
    static let porSeed: [String: [String]] = {
        let itens = (try? ExerciciosIniciais.lerCatalogo()) ?? []
        return Dictionary(
            itens.compactMap { item in item.id.map { ($0, item.aliases ?? []) } },
            uniquingKeysWith: { primeiro, _ in primeiro }
        )
    }()

    /// Outros nomes para cada grupo muscular, em português e em inglês. "Braços"
    /// junta bíceps, tríceps e antebraço.
    static let grupos: [String: [String]] = [
        "Peito": ["peitoral", "chest", "pecs"],
        "Costas": ["dorsal", "dorsais", "back", "lats"],
        "Pernas": ["perna", "quadríceps", "glúteos", "isquiotibiais", "legs", "quads", "glutes", "hamstrings"],
        "Ombros": ["ombro", "deltoides", "shoulders", "delts"],
        "Bíceps": ["braço", "braços", "arms", "bicep"],
        "Tríceps": ["braço", "braços", "arms", "tricep"],
        "Antebraço": ["antebraços", "braço", "braços", "forearms", "grip"],
        "Core": ["abdominais", "abs", "abdómen", "barriga"],
        "Cardio": ["aeróbio"],
    ]

    /// `true` se cada palavra aparece no nome, no nome em inglês, num sinónimo, no
    /// grupo muscular ou no equipamento. `localizedStandardContains` ignora maiúsculas e acentos,
    /// por isso "biceps", "Bíceps" e "bicep" dão todos o mesmo.
    static func corresponde(_ ex: Exercise, a texto: String) -> Bool {
        // Palavra a palavra: "supino halteres" encontra "Supino plano com halteres".
        let palavras = texto.split(whereSeparator: \.isWhitespace).map(String.init)
        // "com", "de", "na" não dizem nada, a não ser que sejam a única coisa escrita.
        let uteis = palavras.filter { !ligacoes.contains($0.lowercased()) }
        return (uteis.isEmpty ? palavras : uteis).allSatisfy { contem(ex, palavra: $0) }
    }

    private static let ligacoes: Set = ["a", "o", "à", "ao", "com", "de", "do", "da", "e", "em", "na", "no", "para"]

    private static func contem(_ ex: Exercise, palavra texto: String) -> Bool {
        ex.name.localizedStandardContains(texto)
            || ex.nameEn.localizedStandardContains(texto)
            || (porSeed[ex.seedID] ?? []).contains { $0.localizedStandardContains(texto) }
            || ex.muscleGroup.localizedStandardContains(texto)
            || ex.equipment.localizedStandardContains(texto)
            || (grupos[ex.muscleGroup] ?? []).contains { $0.localizedStandardContains(texto) }
    }
}

/// Valores permitidos em `muscleGroup` e `equipment`, no JSON e nos ecrãs.
enum Catalogo {
    static let musculos = ["Peito", "Costas", "Pernas", "Ombros", "Bíceps", "Tríceps", "Antebraço", "Core", "Cardio"]
    static let equipamentos = ["Barra", "Halteres", "Máquina", "Cabo", "Peso do corpo", "Outro"]
}
