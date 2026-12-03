import Foundation

enum BrandTier: String, Codable, CaseIterable, Identifiable {
    case luxury, premium, standard, fashion

    var id: String { rawValue }

    var label: String {
        switch self {
        case .luxury: "Luxury"
        case .premium: "Premium"
        case .standard: "Classic"
        case .fashion: "Fashion"
        }
    }

    /// Lower number = higher prestige (used for sorting).
    var rank: Int {
        switch self {
        case .luxury: 0
        case .premium: 1
        case .standard: 2
        case .fashion: 3
        }
    }

    /// Luxury and premium both count as "premium" in the main filter.
    var isPremium: Bool { self == .luxury || self == .premium }
}

enum BrandCategory: String, Codable, CaseIterable, Identifiable {
    case watches, jewelry, accessories

    var id: String { rawValue }

    var label: String {
        switch self {
        case .watches: "Zegarki"
        case .jewelry: "Biżuteria"
        case .accessories: "Akcesoria"
        }
    }

    var symbol: String {
        switch self {
        case .watches: "clock"
        case .jewelry: "sparkles"
        case .accessories: "bag"
        }
    }
}

struct Brand: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let tier: BrandTier
    let categories: [BrandCategory]
    let country: String
    let founded: Int
    let tagline: String
    let description: String
    let collections: [String]
    /// Brand category on wkruk.pl (each model there has an in-salon availability check).
    let wkrukPage: String?
    let verified: Bool

    var monogram: String {
        let words = name.split(separator: " ").map(String.init)
        guard let first = words.first else { return "" }
        if first.count <= 3, first == first.uppercased() { return first }   // e.g. IWC, TAG
        if words.count >= 2 { return (String(words[0].prefix(1)) + String(words[1].prefix(1))).uppercased() }
        return String(first.prefix(1)).uppercased()
    }

    /// The brand's category on wkruk.pl when known, otherwise search results for the brand.
    var shopURL: URL? {
        if let wkrukPage, let url = URL(string: wkrukPage) { return url }
        var components = URLComponents(string: "https://wkruk.pl/product/search_products")
        components?.queryItems = [
            URLQueryItem(name: "query", value: name),
            URLQueryItem(name: "category_id", value: "0"),
        ]
        return components?.url
    }

    func matches(_ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        let haystack = ([name, country, tagline, tier.label] + collections + categories.map(\.label))
        return haystack.contains { $0.localizedStandardContains(q) }
    }
}
