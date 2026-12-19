import SwiftUI

/// Primeiro ecrã da app. Troca isto pelo ecrã da tua ideia.
struct ContentView: View {
    @State private var toques = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Image(systemName: "iphone.gen3")
                    .font(.system(size: 64))
                    .foregroundStyle(.tint)

                Text(AppConfig.subtitulo)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                Text("Tocaste \(toques) vez\(toques == 1 ? "" : "es")")
                    .font(.title2.monospacedDigit())

                Button("Toca aqui") {
                    toques += 1
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
            .navigationTitle(AppConfig.titulo)
        }
    }
}

#Preview {
    ContentView()
}
