import Foundation

/// A model sold on wkruk.pl. Its product page has W.KRUK's own
/// "Sprawdź dostępność w salonie" button, which shows live salon stock.
struct ProductModel: Codable, Hashable, Identifiable {
    let name: String
    /// Product page path on wkruk.pl, without the leading slash.
    let path: String
    let price: Double?

    var id: String { path }
    var url: URL? { URL(string: "https://wkruk.pl/" + path) }

    var formattedPrice: String? {
        guard let price else { return nil }
        let f = NumberFormatter()
        f.locale = Locale(identifier: "pl_PL")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 2
        return f.string(from: NSNumber(value: price)).map { "\($0) zł" }
    }
}
