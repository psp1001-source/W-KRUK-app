import Foundation
import Observation

enum BrandFilter: Hashable, Identifiable {
    case all, premium, favorites, category(BrandCategory)

    var id: String {
        switch self {
        case .all: "all"
        case .premium: "premium"
        case .favorites: "favorites"
        case .category(let c): c.rawValue
        }
    }

    var label: String {
        switch self {
        case .all: "Wszystkie"
        case .premium: "Premium"
        case .favorites: "Ulubione"
        case .category(let c): c.label
        }
    }

    var symbol: String {
        switch self {
        case .all: "square.grid.2x2"
        case .premium: "crown"
        case .favorites: "heart"
        case .category(let c): c.symbol
        }
    }

    static let ordered: [BrandFilter] =
        [.all, .premium, .favorites] + BrandCategory.allCases.map { .category($0) }
}

enum BrandSort: String, CaseIterable, Identifiable {
    case alphabetical, prestige, founded
    var id: String { rawValue }
    var label: String {
        switch self {
        case .alphabetical: "Alfabetycznie"
        case .prestige: "Prestiż"
        case .founded: "Rok założenia"
        }
    }
}

@Observable
final class BrandStore {
    private(set) var brands: [Brand] = []
    var query = ""
    var filter: BrandFilter = .all
    var sort: BrandSort = .alphabetical
    private(set) var favoriteIDs: Set<String>

    private static let favoritesKey = "favoriteBrandIDs"

    init(bundle: Bundle = .main) {
        favoriteIDs = Set(UserDefaults.standard.stringArray(forKey: Self.favoritesKey) ?? [])
        if let url = bundle.url(forResource: "brands", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Brand].self, from: data) {
            brands = decoded
        }
    }

    var results: [Brand] {
        brands
            .filter { $0.matches(query) }
            .filter { brand in
                switch filter {
                case .all: true
                case .premium: brand.tier.isPremium
                case .favorites: favoriteIDs.contains(brand.id)
                case .category(let c): brand.categories.contains(c)
                }
            }
            .sorted { a, b in
                switch sort {
                case .alphabetical:
                    return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                case .prestige:
                    return a.tier.rank == b.tier.rank
                        ? a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
                        : a.tier.rank < b.tier.rank
                case .founded:
                    return a.founded < b.founded
                }
            }
    }

    func count(for filter: BrandFilter) -> Int {
        switch filter {
        case .all: brands.count
        case .premium: brands.filter { $0.tier.isPremium }.count
        case .favorites: favoriteIDs.count
        case .category(let c): brands.filter { $0.categories.contains(c) }.count
        }
    }

    var premiumCount: Int { count(for: .premium) }

    func isFavorite(_ brand: Brand) -> Bool { favoriteIDs.contains(brand.id) }

    func toggleFavorite(_ brand: Brand) {
        if favoriteIDs.contains(brand.id) {
            favoriteIDs.remove(brand.id)
        } else {
            favoriteIDs.insert(brand.id)
        }
        UserDefaults.standard.set(Array(favoriteIDs), forKey: Self.favoritesKey)
    }
}
