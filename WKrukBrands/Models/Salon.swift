import Foundation

/// A W.KRUK salon and the external brands it carries.
struct Salon: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let place: String
    let address: String
    let postal: String
    let city: String
    let brands: [String]
    /// Optional extra info, e.g. "Strefa po kontroli bezpieczeństwa".
    var note: String? = nil

    var fullAddress: String { "\(address), \(postal) \(city)" }

    /// Opens Apple Maps on iPhone.
    var mapsURL: URL? {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "q", value: "W.KRUK \(place), \(fullAddress)")]
        return components?.url
    }
}

/// Link to the official W.KRUK salon finder, shown when a brand has no salon list yet.
let salonFinderURL = URL(string: "https://wkruk.pl/1840/salony")!
