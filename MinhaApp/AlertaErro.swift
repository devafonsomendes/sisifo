import SwiftUI

extension View {
    /// Mostra um alerta enquanto `erro` tiver texto.
    func alertaErro(_ erro: Binding<String?>) -> some View {
        alert(
            "Não foi possível guardar",
            isPresented: Binding(get: { erro.wrappedValue != nil }, set: { if !$0 { erro.wrappedValue = nil } })
        ) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(erro.wrappedValue ?? "")
        }
    }
}
