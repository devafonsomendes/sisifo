import SwiftUI

/// Mostra os discos a pôr em cada lado da barra. Abre pelo menu ⋯ de um exercício com barra.
struct CalculadoraDiscosView: View {
    @State var pesoKg: Double
    @AppStorage(Preferencias.barraKg) private var barraKg = 20.0
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let r = Discos.calcular(total: pesoKg, barra: barraKg)
        NavigationStack {
            Form {
                Section {
                    Stepper(value: $pesoKg, in: barraKg...400, step: 2.5) {
                        LabeledContent("Peso total", value: "\(UnidadePeso.kg.numero(pesoKg)) kg")
                    }
                    Picker("Barra", selection: $barraKg) {
                        Text("20 kg (olímpica)").tag(20.0)
                        Text("15 kg").tag(15.0)
                        Text("10 kg").tag(10.0)
                    }
                }
                Section {
                    if r.porLado.isEmpty {
                        Text("Só a barra.").foregroundStyle(Tema.texto2)
                    } else {
                        HStack(alignment: .center, spacing: 4) {
                            ForEach(Array(r.porLado.enumerated()), id: \.offset) { _, d in
                                DiscoDesenho(kg: d)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(r.porLado.map { UnidadePeso.kg.numero($0) }.joined(separator: " + ") + " kg")
                            .font(.headline.monospacedDigit())
                    }
                } header: {
                    Text("Em cada lado")
                } footer: {
                    if !r.exato {
                        Text("Com discos até 1,25 kg o mais perto é \(UnidadePeso.kg.numero(r.total)) kg.")
                    }
                }
            }
            .fundoSobrio()
            .tint(Color.accentColor)
            .navigationTitle("Discos")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() } }
            }
        }
    }
}

/// Um disco visto de lado: quanto mais pesado, mais alto.
private struct DiscoDesenho: View {
    let kg: Double

    var body: some View {
        RoundedRectangle(cornerRadius: 3)
            .fill(Color.primary.opacity(kg >= 15 ? 0.9 : kg >= 5 ? 0.6 : 0.35))
            .frame(width: kg >= 10 ? 16 : 11, height: 30 + CGFloat(kg) * 3)
            .overlay {
                Text(UnidadePeso.kg.numero(kg))
                    .font(.system(size: 9, weight: .bold).monospacedDigit())
                    .foregroundStyle(Tema.fundo)
                    .rotationEffect(.degrees(-90))
                    .fixedSize()
            }
            .accessibilityLabel("Disco de \(UnidadePeso.kg.numero(kg)) kg")
    }
}
