import SwiftUI
import SwiftData

/// Ponto de entrada da app. Abre a base de dados e mostra os separadores.
@main
struct MinhaAppApp: App {
    private let baseDeDados = Result { try BaseDeDados.abrir() }

    var body: some Scene {
        WindowGroup {
            switch baseDeDados {
            case .success(let container):
                ContentView().modelContainer(container)
            case .failure(let erro):
                ErroArranqueView(erro: erro)
            }
        }
    }
}

/// Aparece se a base de dados não abrir. Os dados não são apagados.
private struct ErroArranqueView: View {
    let erro: Error

    var body: some View {
        ContentUnavailableView {
            Label("Não foi possível abrir os teus treinos", systemImage: "exclamationmark.triangle")
        } description: {
            Text("Os dados não foram apagados. Confirma que tens espaço livre no iPhone, fecha a app e volta a abrir.")
            Text(erro.localizedDescription).font(.footnote)
        }
    }
}
