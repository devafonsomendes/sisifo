import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// A extensão que desenha a Live Activity. Corre fora da app: não tem acesso à
/// base de dados, só ao que a app lhe manda em TreinoAtividade.ContentState.
@main
struct SisifoWidgets: WidgetBundle {
    var body: some Widget {
        TreinoLiveActivity()
    }
}

struct TreinoLiveActivity: Widget {
    /// Passado o fim do descanso (o staleDate), o estado que a app mandou já não é
    /// verdade: sem descanso, mostra "A seguir" e as séries feitas.
    private func atual(_ contexto: ActivityViewContext<TreinoAtividade>) -> TreinoAtividade.ContentState {
        var estado = contexto.state
        if contexto.isStale { estado.fimDescanso = nil }
        return estado
    }

    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TreinoAtividade.self) { contexto in
            EcraBloqueado(atributos: contexto.attributes, estado: atual(contexto))
                .padding(14)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { contexto in
            let e = atual(contexto)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(contexto.attributes.titulo, systemImage: "dumbbell.fill")
                        .font(.caption.weight(.semibold))
                        .padding(.leading, 6)  // o canto redondo cortava o ícone
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(e.feitas)/\(e.total)").font(.caption.monospacedDigit()).padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        if let p = e.proxima { Text(p).font(.caption).lineLimit(1).truncationMode(.middle) }
                        HStack(spacing: 8) {
                            Contagem(estado: e).font(.title.weight(.bold).monospacedDigit())
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Botoes(estado: e, curto: true)
                        }
                    }
                }
            } compactLeading: {
                Image(systemName: e.fimDescanso == nil ? "dumbbell.fill" : "timer")
            } compactTrailing: {
                Contagem(estado: e).monospacedDigit().frame(maxWidth: 48)
            } minimal: {
                Image(systemName: e.fimDescanso == nil ? "dumbbell.fill" : "timer")
            }
        }
    }
}

/// Contagem decrescente do descanso, ou séries feitas. `Text(timerInterval:)`
/// conta sozinho: o iOS atualiza-o sem a app ter de acordar.
private struct Contagem: View {
    let estado: TreinoAtividade.ContentState

    var body: some View {
        if let fim = estado.fimDescanso, fim > .now {
            Text(timerInterval: Date.now...fim, countsDown: true)
        } else {
            Text("\(estado.feitas)/\(estado.total)")
        }
    }
}

/// ✓ marca a série escrita por cima; +30 s só aparece durante o descanso.
/// O toque corre na app, em segundo plano (ver Partilhado/BotoesAtividade.swift).
private struct Botoes: View {
    let estado: TreinoAtividade.ContentState
    /// Na Dynamic Island não há largura para "Marcar série".
    var curto = false

    var body: some View {
        HStack(spacing: 8) {
            if estado.fimDescanso != nil {
                Button(intent: MaisDescansoIntent()) {
                    Text("+30 s").frame(minWidth: 64, minHeight: 40)
                        .background(.white.opacity(0.18), in: Capsule())
                }
                .foregroundStyle(.white)
                .accessibilityLabel("Mais 30 segundos de descanso")
            }
            if let exercicio = estado.exercicio, let serie = estado.serie {
                Button(intent: MarcarSerieIntent(exercicio: exercicio, serie: serie)) {
                    Label(curto ? "Série" : "Marcar série", systemImage: "checkmark")
                        .frame(maxWidth: curto ? nil : .infinity, minHeight: 40)
                        .padding(.horizontal, 14)
                        .background(.white, in: Capsule())
                }
                .foregroundStyle(.black)
                .accessibilityLabel("Marcar série como feita")
            }
        }
        .font(.subheadline.weight(.semibold))
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

private struct EcraBloqueado: View {
    let atributos: TreinoAtividade
    let estado: TreinoAtividade.ContentState

    var body: some View {
        // O iOS corta a Live Activity acima de 160 pt de altura: por isso o estado
        // está na mesma linha do título, para haver espaço para os botões.
        VStack(spacing: 10) {
            HStack(alignment: .center, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(atributos.titulo) · \(situacao)".uppercased())
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                        .lineLimit(1)
                    Text(estado.proxima ?? "Séries todas feitas")
                        .font(.subheadline.weight(.semibold)).foregroundStyle(.white).lineLimit(2)
                    ProgressView(value: Double(estado.feitas), total: Double(max(estado.total, 1)))
                        .tint(.white)
                }
                Spacer(minLength: 8)
                Contagem(estado: estado)
                    .font(.system(size: 40, weight: .bold).monospacedDigit())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 120, alignment: .trailing)
            }
            Botoes(estado: estado)
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var situacao: String {
        if let fim = estado.fimDescanso, fim > .now { return "Descanso" }
        return estado.proxima == nil ? "Fim" : "A seguir"
    }
}
