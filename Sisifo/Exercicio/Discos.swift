import Foundation

/// Calculadora de discos: que discos pôr em cada lado da barra para chegar a um peso.
enum Discos {
    /// Os discos normais de um ginásio, em kg, do maior para o menor.
    static let padrao: [Double] = [25, 20, 15, 10, 5, 2.5, 1.25]

    struct Resultado: Equatable {
        /// Discos para UM lado da barra, do maior para o menor.
        let porLado: [Double]
        /// O peso que a barra fica a ter (pode ficar abaixo do pedido).
        let total: Double
        var exato: Bool
    }

    /// Algoritmo guloso: em cada passo põe o maior disco que ainda cabe.
    /// Com estes valores (cada um é soma de menores ou múltiplo do seguinte)
    /// o guloso dá sempre o menor número de discos.
    static func calcular(total: Double, barra: Double, discos: [Double] = padrao) -> Resultado {
        var falta = (total - barra) / 2
        var lado: [Double] = []
        guard falta > 0 else { return Resultado(porLado: [], total: barra, exato: abs(total - barra) < 0.001) }
        for disco in discos.sorted(by: >) {
            // A tolerância evita que 2,5 vire 2,4999999 e falhe por erros de vírgula flutuante.
            while falta >= disco - 0.0001 {
                lado.append(disco)
                falta -= disco
            }
        }
        let conseguido = barra + 2 * lado.reduce(0, +)
        return Resultado(porLado: lado, total: conseguido, exato: abs(conseguido - total) < 0.001)
    }
}
