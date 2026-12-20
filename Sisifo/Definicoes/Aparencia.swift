import SwiftUI

/// Claro, escuro ou como o iPhone estiver.
enum Aparencia: String, CaseIterable, Identifiable {
    case sistema, claro, escuro

    var id: String { rawValue }

    var nome: String {
        switch self {
        case .sistema: "Como o iPhone"
        case .claro: "Clara"
        case .escuro: "Escura"
        }
    }
}

extension Aparencia {
    /// nil quer dizer "segue o sistema".
    var esquema: ColorScheme? {
        switch self {
        case .sistema: nil
        case .claro: .light
        case .escuro: .dark
        }
    }
}
