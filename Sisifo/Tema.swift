import SwiftUI

/// Cores, medidas e tipos de letra da app.
/// A cor de destaque não está aqui: vem do AccentColor, em Assets.xcassets.
enum Tema {
    /// Série feita: o ✓ e o fundo da linha.
    static let feito = Color(claro: 0x1F9D55, escuro: 0x34C26B)
    /// Recorde pessoal (fase 2).
    static let recorde = Color(claro: 0xC8900A, escuro: 0xF2B705)

    /// Fundo dos campos de peso e repetições.
    static let fundoCampo = Color(.tertiarySystemFill)
    static let raioCampo: CGFloat = 10

    /// Área de toque do ✓. A Apple pede 44 pt; no ginásio, com as mãos suadas, 56.
    static let alvoMarcar: CGFloat = 56
    /// Largura da coluna com o número da série.
    static let colunaNumero: CGFloat = 44
}

extension Font {
    /// Peso e repetições.
    static let numeroSerie = Font.title2.weight(.semibold).monospacedDigit()
    /// Cronómetro de descanso.
    static let cronometro = Font.system(.largeTitle, design: .rounded, weight: .bold).monospacedDigit()
}

extension Color {
    /// Cor que muda com o modo escuro, a partir de dois valores hexadecimais.
    init(claro: UInt32, escuro: UInt32) {
        self.init(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? escuro : claro
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }
}

/// Cabeçalho de colunas por exercício, para as linhas mostrarem só números.
struct CabecalhoSeries: View {
    let nome: String
    let unidade: String
    let porTempo: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(nome)
                .font(.headline)
                .foregroundStyle(Color.primary)
                .textCase(nil)
            HStack(spacing: 8) {
                Text("Série").frame(width: Tema.colunaNumero)
                Text(unidade).frame(maxWidth: .infinity)
                Text(porTempo ? "Seg" : "Reps").frame(maxWidth: .infinity)
                Color.clear.frame(width: Tema.alvoMarcar, height: 1)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(Color.secondary)
            .textCase(.uppercase)
            .accessibilityHidden(true)
        }
    }
}
