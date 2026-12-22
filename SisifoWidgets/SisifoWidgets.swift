import ActivityKit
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
                .padding(16)
                .activityBackgroundTint(Color.black.opacity(0.85))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { contexto in
            let e = atual(contexto)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(contexto.attributes.titulo, systemImage: "dumbbell.fill")
                        .font(.caption.weight(.semibold))
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text("\(e.feitas)/\(e.total)").font(.caption.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Contagem(estado: e).font(.title.weight(.bold).monospacedDigit())
                        if let p = e.proxima { Text(p).font(.caption).lineLimit(1) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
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

private struct EcraBloqueado: View {
    let atributos: TreinoAtividade
    let estado: TreinoAtividade.ContentState

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text(atributos.titulo.uppercased())
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.6))
                if let fim = estado.fimDescanso, fim > .now {
                    Text("Descanso").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                } else {
                    Text("A seguir").font(.subheadline.weight(.semibold)).foregroundStyle(.white)
                }
                if let p = estado.proxima {
                    Text(p).font(.subheadline).foregroundStyle(.white.opacity(0.8)).lineLimit(2)
                }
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
    }
}
