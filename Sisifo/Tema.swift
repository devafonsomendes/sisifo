import SwiftUI

// Direção visual "Sóbrio", paleta Egeu. Regras:
//   1. Sem gradientes, brilhos nem sombras coloridas.
//   2. Uma cor de destaque (AccentColor, em Assets.xcassets), usada só na ação
//      principal, na série atual e no ✓. Se tudo tem cor, nada se destaca.
//   3. O vidro (Liquid Glass) fica na camada de navegação: botões da barra,
//      separadores e cronómetro. O conteúdo é plano. É assim que a Apple o usa.
//   4. A hierarquia vem do tamanho e peso do texto e de linhas finas, não de cartões.

enum Tema {
    // MARK: Cores (o destaque vem do AccentColor: Color.accentColor)

    /// Fundo dos ecrãs: osso no claro, grafite quente no escuro.
    static let fundo = Color(claro: 0xF4F1EA, escuro: 0x131211)
    /// Superfícies elevadas (miniaturas, campo ativo).
    static let superficie = Color(claro: 0xFFFFFF, escuro: 0x1E1D1B)
    /// Linhas finas entre blocos.
    static let linha = Color(claro: 0xE2DDD2, escuro: 0x2E2C29)
    /// Fundo dos campos de peso e repetições.
    static let campo = Color(claro: 0xEFEBE3, escuro: 0x262421)
    /// Texto secundário. Mais quente que o .secondary do sistema, para condizer com o fundo.
    static let texto2 = Color(claro: 0x6B675F, escuro: 0x9C978D)
    /// Texto por cima da cor de destaque.
    static let sobreDestaque = Color(claro: 0xFFFFFF, escuro: 0x131211)
    /// Recorde pessoal (fase 2).
    static let recorde = Color(claro: 0x9A6B00, escuro: 0xE0B04A)

    // MARK: Medidas

    /// Área de toque do ✓. A Apple pede 44 pt; no ginásio, com as mãos suadas, 56.
    static let alvoMarcar: CGFloat = 56
    /// Largura da coluna com o número da série.
    static let colunaNumero: CGFloat = 32
    static let raioCampo: CGFloat = 12
    static let raioBotao: CGFloat = 16
    /// Margem lateral de todos os ecrãs.
    static let margem: CGFloat = 20
}

extension Font {
    /// Peso e repetições.
    static let numeroSerie = Font.title2.weight(.bold).monospacedDigit()
    /// Cronómetro de descanso.
    static let cronometro = Font.title.weight(.bold).monospacedDigit()
    /// Rótulos pequenos em maiúsculas ("ESTA SEMANA", "SÉRIE").
    static let rotulo = Font.caption.weight(.semibold)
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

// MARK: - Peças pequenas

extension View {
    /// Rótulo em maiúsculas espaçadas. Ex.: Text("Esta semana").rotulo()
    func rotulo() -> some View {
        font(.rotulo)
            .tracking(1)
            .textCase(.uppercase)
            .foregroundStyle(Tema.texto2)
    }

    /// Fundo osso/grafite atrás de uma List ou ScrollView.
    func fundoSobrio() -> some View {
        scrollContentBackground(.hidden)
            .background(Tema.fundo.ignoresSafeArea())
    }

    /// Vidro em cápsula, para controlos que flutuam sobre o conteúdo (cronómetro).
    /// No iOS 26 é Liquid Glass; antes disso, material desfocado com borda fina.
    @ViewBuilder
    func vidroCapsula() -> some View {
        if #available(iOS 26, *) {
            self.glassEffect(.regular, in: Capsule())
        } else {
            self
                .background(.regularMaterial, in: Capsule())
                .overlay(Capsule().strokeBorder(Tema.linha, lineWidth: 1))
        }
    }
}

/// Botão principal: cor de destaque lisa, cantos de 16, sem gradiente nem sombra.
struct BotaoPrincipal: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(Tema.sobreDestaque)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(Color.accentColor, in: RoundedRectangle(cornerRadius: Tema.raioBotao, style: .continuous))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension ButtonStyle where Self == BotaoPrincipal {
    static var principal: BotaoPrincipal { BotaoPrincipal() }
}

// MARK: - Pictogramas

/// Pictograma de um exercício: o corpo na cor do texto e o equipamento na cor
/// de destaque. As imagens estão em Pictogramas.xcassets: dois image sets em modo
/// template por exercício, "<seedID>" e "<seedID>-equip" (este só se houver equipamento).
/// Sem imagem (exercícios criados pela pessoa), mostra um símbolo SF.
struct Pictograma: View {
    let exercicio: Exercise?
    var lado: CGFloat = 48

    var body: some View {
        let forma = RoundedRectangle(cornerRadius: lado * 0.24, style: .continuous)
        Group {
            if let id = idComImagem {
                ZStack {
                    Image(id).resizable().scaledToFit().foregroundStyle(.primary)
                    if UIImage(named: id + "-equip") != nil {
                        Image(id + "-equip").resizable().scaledToFit().foregroundStyle(Color.accentColor)
                    }
                }
                .padding(lado * 0.08)
            } else {
                Image(systemName: "dumbbell")
                    .font(.system(size: lado * 0.36, weight: .medium))
                    .foregroundStyle(Tema.texto2)
            }
        }
        .frame(width: lado, height: lado)
        .background(Tema.superficie, in: forma)
        .overlay(forma.strokeBorder(Tema.linha, lineWidth: 1))
        .accessibilityHidden(true)
    }

    private var idComImagem: String? {
        guard let id = exercicio?.seedID, !id.isEmpty, UIImage(named: id) != nil else { return nil }
        return id
    }
}

// MARK: - Cabeçalho de colunas

/// "SÉRIE · KG · REPS" por cima das linhas, para as linhas mostrarem só números.
struct CabecalhoColunas: View {
    let unidade: String
    let porTempo: Bool
    /// O intervalo da rotina ("8–12"), mostrado ao lado de REPS.
    var faixa: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            // fixedSize: a palavra é mais larga do que a coluna e partia em duas linhas.
            Text("Série").lineLimit(1).fixedSize().frame(width: Tema.colunaNumero)
            Text(unidade).frame(maxWidth: .infinity)
            Text(porTempo ? "Seg" : faixa.map { "Reps · \($0)" } ?? "Reps").frame(maxWidth: .infinity)
            Color.clear.frame(width: Tema.alvoMarcar, height: 1)
        }
        .rotulo()
        // As colunas têm largura fixa: com texto enorme, os títulos tapavam-se uns aos outros.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}
