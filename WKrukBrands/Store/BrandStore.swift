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
    private(set) var salons: [Salon] = []
    /// Models on wkruk.pl by brand id (models.json).
    private(set) var models: [String: [ProductModel]] = [:]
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
        if let url = bundle.url(forResource: "salons", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([Salon].self, from: data) {
            salons = decoded
        }
        if let url = bundle.url(forResource: "models", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: [ProductModel]].self, from: data) {
            models = decoded
        }
    }

    var results: [Brand] {
        brands
            .filter { $0.matches(query) || salonsMatch($0, query) }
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
        case .favorites: brands.filter { favoriteIDs.contains($0.id) }.count
        case .category(let c): brands.filter { $0.categories.contains(c) }.count
        }
    }

    /// Filter chips to show: a category chip only when some brand is in that category.
    var visibleFilters: [BrandFilter] {
        BrandFilter.ordered.filter { filter in
            if case .category = filter { return count(for: filter) > 0 }
            return true
        }
    }

    var premiumCount: Int { count(for: .premium) }

    func isFavorite(_ brand: Brand) -> Bool { favoriteIDs.contains(brand.id) }

    func salons(for brand: Brand) -> [Salon] {
        salons.filter { $0.brands.contains(brand.id) }
    }

    /// Salons grouped by city; cities with the most salons first.
    func salonsByCity(for brand: Brand) -> [(city: String, salons: [Salon])] {
        Dictionary(grouping: salons(for: brand), by: \.city)
            .map { (city: $0.key, salons: $0.value) }
            .sorted { $0.salons.count == $1.salons.count
                ? $0.city.localizedCompare($1.city) == .orderedAscending
                : $0.salons.count > $1.salons.count }
    }

    // MARK: Salons view

    /// Curated order from brands.json within each tier (most prestigious first).
    private func byPrestige(_ a: Brand, _ b: Brand) -> Bool {
        if a.tier.rank != b.tier.rank { return a.tier.rank < b.tier.rank }
        return (brands.firstIndex(of: a) ?? 0) < (brands.firstIndex(of: b) ?? 0)
    }

    func brands(in salon: Salon) -> [Brand] {
        brands.filter { salon.brands.contains($0.id) }.sorted(by: byPrestige)
    }

    func salons(inCity city: String) -> [Salon] {
        salons.filter { $0.city == city }
    }

    func brands(inCity city: String) -> [Brand] {
        let ids = Set(salons(inCity: city).flatMap(\.brands))
        return brands.filter { ids.contains($0.id) }.sorted(by: byPrestige)
    }

    /// Brands W.KRUK sells without a published salon list.
    var unlistedBrands: [Brand] {
        brands.filter { brand in !salons.contains { $0.brands.contains(brand.id) } }.sorted(by: byPrestige)
    }

    /// Salons matching the search (city, shopping centre, salon name or brand), grouped by city;
    /// biggest cities first. Street addresses are searched only when nothing else matches,
    /// so "Kraków" doesn't also list salons on Krakowskie Przedmieście.
    var salonResults: [(city: String, salons: [Salon])] {
        let q = query.trimmingCharacters(in: .whitespaces)
        func matches(_ salon: Salon, address: Bool) -> Bool {
            guard !q.isEmpty else { return true }
            if [salon.name, salon.place, salon.city].contains(where: { $0.localizedStandardContains(q) }) { return true }
            if brands(in: salon).contains(where: { $0.name.localizedStandardContains(q) }) { return true }
            return address && [salon.address, salon.postal].contains { $0.localizedStandardContains(q) }
        }
        var found = salons.filter { matches($0, address: false) }
        if found.isEmpty { found = salons.filter { matches($0, address: true) } }
        return Dictionary(grouping: found, by: \.city)
            .map { (city: $0.key, salons: $0.value) }
            .sorted { a, b in
                let na = salons(inCity: a.city).count, nb = salons(inCity: b.city).count
                return na == nb ? a.city.localizedCompare(b.city) == .orderedAscending : na > nb
            }
    }

    /// Lets users type a city or shopping centre ("Katowice", "Bonarka") to find brands sold there.
    private func salonsMatch(_ brand: Brand, _ query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return false }
        return salons(for: brand).contains { $0.city.localizedStandardContains(q) || $0.place.localizedStandardContains(q) }
    }

    func toggleFavorite(_ brand: Brand) {
        if favoriteIDs.contains(brand.id) {
            favoriteIDs.remove(brand.id)
        } else {
            favoriteIDs.insert(brand.id)
        }
        UserDefaults.standard.set(Array(favoriteIDs), forKey: Self.favoritesKey)
    }
}
