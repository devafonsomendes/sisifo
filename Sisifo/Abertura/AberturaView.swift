import SwiftUI

/// Ecrã de abertura: o logo e uma barra fina que enche em pouco mais de meio segundo.
///
/// Não atrasa o arranque. O iOS mostra primeiro o ecrã de arranque (cor e logo em
/// Sisifo-Info.plist), e este ecrã desenha-se exatamente por cima, no mesmo sítio,
/// para a passagem não se notar. Por baixo, os separadores já estão a carregar.
struct AberturaView: View {
    /// Chamado quando a barra acaba de encher.
    let terminar: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduzirMovimento
    @State private var cheia = false

    /// Largura do logo (o desenho do Sorriso, sem o quadrado do ícone): 96 × 54 pt.
    /// Preto no modo claro e branco no escuro, com duas versões em Assets.xcassets.
    private let ladoLogo: CGFloat = 96

    var body: some View {
        ZStack {
            Color("FundoAbertura")
            Image("Logo")
                .overlay(alignment: .bottom) { barra.offset(y: 40) }
        }
        // O ecrã de arranque centra o logo no ecrã todo, não na área segura.
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Sísifo")
        .task {
            // Com "Reduzir movimento" ligado, a barra aparece cheia e não anda.
            withAnimation(reduzirMovimento ? nil : .easeInOut(duration: 0.55)) { cheia = true }
            try? await Task.sleep(for: .milliseconds(reduzirMovimento ? 250 : 650))
            terminar()
        }
    }

    private var barra: some View {
        Capsule()
            .fill(Tema.linha)
            .frame(width: ladoLogo, height: 3)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(Color.accentColor)
                    .frame(width: cheia ? ladoLogo : 0, height: 3)
            }
    }
}
