import SwiftUI
import SwiftData

/// Definições, abertas pelo botão da roda dentada no separador Treinar.
/// Tudo fica guardado com @AppStorage (UserDefaults), menos os treinos.
struct DefinicoesView: View {
    @Environment(\.dismiss) private var dismiss
    @Query(filter: #Predicate<Workout> { $0.endedAt != nil }, sort: \Workout.startedAt)
    private var treinos: [Workout]
    @Query private var rotinas: [Routine]
    @Query(filter: #Predicate<Exercise> { $0.isCustom }) private var meusExercicios: [Exercise]

    @AppStorage(Preferencias.unidade) private var unidade = UnidadePeso.kg
    @AppStorage(Preferencias.descanso) private var descanso = 90
    @AppStorage(Preferencias.descansoAutomatico) private var descansoAutomatico = true
    @AppStorage(Preferencias.vibrar) private var vibrar = true
    @AppStorage(Preferencias.aparencia) private var aparencia = Aparencia.sistema
    @AppStorage(Preferencias.abertura) private var abertura = true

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
                } header: {
                    Text("Treino")
                } footer: {
                    Text("Os pesos ficam sempre guardados em kg. Mudar para lb só muda o que vês.")
                }

                Section("Aspeto") {
                    Picker("Aparência", selection: $aparencia) {
                        ForEach(Aparencia.allCases) { Text($0.nome).tag($0) }
                    }
                    Toggle("Animação de abertura", isOn: $abertura)
                }

                Section {
                    LabeledContent("Treinos", value: "\(treinos.count)")
                    LabeledContent("Séries feitas", value: "\(treinos.reduce(0) { $0 + $1.doneSets.count })")
                    LabeledContent("Rotinas", value: "\(rotinas.count)")
                    LabeledContent("Exercícios criados por ti", value: "\(meusExercicios.count)")
                    ShareLink(
                        item: FicheiroCSV(texto: ExportarCSV.texto(treinos)),
                        preview: SharePreview("Treinos do Sísifo")
                    ) {
                        Label("Exportar treinos (CSV)", systemImage: "square.and.arrow.up")
                    }
                    .disabled(treinos.isEmpty)
                } header: {
                    Text("Os teus dados")
                } footer: {
                    Text("Os treinos ficam só neste iPhone. O CSV abre no Numbers, no Excel ou no Google Sheets, e serve de cópia de segurança.")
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
            .navigationTitle("Definições")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK") { dismiss() }
                }
            }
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
    let texto: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { csv in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent("sisifo-treinos.csv")
            try Data(csv.texto.utf8).write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }
}
