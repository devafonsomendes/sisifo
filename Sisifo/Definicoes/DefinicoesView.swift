import SwiftUI
import SwiftData
import UniformTypeIdentifiers

/// Definições, abertas pelo botão da roda dentada no separador Treinar.
/// Tudo fica guardado com @AppStorage (UserDefaults), menos os treinos.
struct DefinicoesView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt)
    private var treinos: [Workout]
    @Query private var rotinas: [Routine]
    @Query(filter: #Predicate<Exercise> { $0.isCustom }) private var meusExercicios: [Exercise]
    @Query(filter: #Predicate<WorkoutSet> { $0.isDone }) private var seriesFeitas: [WorkoutSet]

    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.descanso) private var descanso = 90
    @AppStorage(Preferencias.descansoAutomatico) private var descansoAutomatico = true
    @AppStorage(Preferencias.vibrar) private var vibrar = true
    @AppStorage(Preferencias.aparencia) private var aparencia = Aparencia.sistema
    @AppStorage(Preferencias.abertura) private var abertura = true
    @AppStorage(Preferencias.ecraLigado) private var ecraLigado = true
    @AppStorage(Preferencias.progressao) private var progressao = true
    @AppStorage(Preferencias.incremento) private var incremento = 2.5

    @State private var aImportar = false
    @State private var importado: String?
    @State private var erro: String?

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Unidade de peso", selection: $unidade) {
                        ForEach(UnidadePeso.allCases) { Text($0.rawValue).tag($0) }
                    }
                    Stepper(value: $descanso, in: 15...300, step: 15) {
                        LabeledContent("Descanso", value: Self.minutos(descanso))
                    }
                    Toggle("Começar o descanso ao marcar uma série", isOn: $descansoAutomatico)
                    Toggle("Vibrar quando o descanso acaba", isOn: $vibrar)
                        .disabled(!descansoAutomatico)
                    Toggle("Ecrã sempre ligado durante o treino", isOn: $ecraLigado)
                } header: {
                    Text("Treino")
                } footer: {
                    Text("Os pesos ficam sempre guardados em kg. Mudar para lb só muda o que vês. Com o iPhone bloqueado, o fim do descanso chega como notificação.")
                }

                Section {
                    Toggle("Sugerir subir o peso", isOn: $progressao)
                    Picker("Quanto sobe", selection: $incremento) {
                        ForEach([1.0, 1.25, 2.5, 5.0], id: \.self) { Text(unidade.texto($0)).tag($0) }
                    }
                    .disabled(!progressao)
                } header: {
                    Text("Progressão")
                } footer: {
                    Text("Nos treinos de uma rotina: se da última vez fizeste as repetições alvo em todas as séries, o peso já vem com mais \(unidade.texto(incremento)). Se não, fica igual e tentas chegar lá.")
                }

                Section("Aspeto") {
                    Picker("Aparência", selection: $aparencia) {
                        ForEach(Aparencia.allCases) { Text($0.nome).tag($0) }
                    }
                    Toggle("Animação de abertura", isOn: $abertura)
                }

                Section {
                    LabeledContent("Treinos", value: "\(treinos.count)")
                    LabeledContent("Séries feitas", value: "\(seriesFeitas.count)")
                    LabeledContent("Rotinas", value: "\(rotinas.count)")
                    LabeledContent("Exercícios criados por ti", value: "\(meusExercicios.count)")
                    ShareLink(
                        item: FicheiroJSON { [context] in try CopiaSeguranca.json(CopiaSeguranca.criar(context)) },
                        preview: SharePreview("Cópia de segurança do Sísifo")
                    ) {
                        Label("Fazer cópia de segurança", systemImage: "externaldrive")
                    }
                    Button("Repor de uma cópia", systemImage: "square.and.arrow.down") { aImportar = true }
                    ShareLink(
                        item: FicheiroCSV { [treinos] in ExportarCSV.texto(treinos) },
                        preview: SharePreview("Treinos do Sísifo")
                    ) {
                        Label("Exportar para folha de cálculo (CSV)", systemImage: "tablecells")
                    }
                    .disabled(treinos.isEmpty)
                } header: {
                    Text("Os teus dados")
                } footer: {
                    Text("Os treinos ficam só neste iPhone. Guarda a cópia de segurança no Ficheiros ou no iCloud Drive: se mudares de iPhone, repões tudo a partir dela. Repor não duplica nada. O CSV é para o Numbers, o Excel ou o Google Sheets.")
                }

                Section("Sobre") {
                    LabeledContent("Versão", value: Self.versao)
                    Link(destination: URL(string: "https://github.com/devafonsomendes/sisifo")!) {
                        Label("Código no GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    }
                }
            }
            .fundoSobrio()
            // Sem isto os interruptores ficam verdes, a única cor fora da paleta.
            .tint(Color.accentColor)
            .fileImporter(isPresented: $aImportar, allowedContentTypes: [.json]) { resultado in
                importar(resultado)
            }
            .alert("Cópia reposta", isPresented: Binding(get: { importado != nil }, set: { if !$0 { importado = nil } })) {
                Button("OK") {}
            } message: {
                Text(importado ?? "")
            }
            .alertaErro($erro)
            .navigationTitle("Definições")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
        }
    }

    private func importar(_ resultado: Result<URL, Error>) {
        do {
            let url = try resultado.get()
            // Ficheiros de fora da app (Ficheiros, iCloud Drive) pedem autorização para ler.
            let acesso = url.startAccessingSecurityScopedResource()
            defer { if acesso { url.stopAccessingSecurityScopedResource() } }
            let ficheiro = try CopiaSeguranca.ler(Data(contentsOf: url))
            importado = try CopiaSeguranca.importar(ficheiro, em: context).texto
        } catch {
            erro = "Não foi possível ler a cópia. \(error.localizedDescription)"
        }
    }

    /// 90 → "1:30 min", 45 → "45 s".
    static func minutos(_ segundos: Int) -> String {
        segundos < 60 ? "\(segundos) s" : String(format: "%d:%02d min", segundos / 60, segundos % 60)
    }

    private static var versao: String {
        let info = Bundle.main.infoDictionary
        let curta = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(curta) (\(build))"
    }
}

/// O CSV como ficheiro, para o ShareLink o poder enviar (AirDrop, Ficheiros, Mail...).
/// O ficheiro só é escrito quando a pessoa escolhe para onde o mandar.
struct FicheiroCSV: Transferable {
    let gerar: () -> String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { csv in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("sisifo-treinos.csv")
            try Data(csv.gerar().utf8).write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}
