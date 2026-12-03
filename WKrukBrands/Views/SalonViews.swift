import SwiftUI

/// What the place sheet shows: one salon or all salons in a city.
enum PlaceRoute: Hashable, Identifiable {
    case salon(Salon)
    case city(String)

    var id: String {
        switch self {
        case .salon(let s): "salon-\(s.id)"
        case .city(let c): "city-\(c)"
        }
    }
}

/// "Salony" tab: salons grouped by city; each shows the brands available there.
struct SalonList: View {
    @Environment(BrandStore.self) private var store
    let onSelect: (PlaceRoute) -> Void

    var body: some View {
        let groups = store.salonResults
        if groups.isEmpty {
            VStack(spacing: 12) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 34, weight: .light))
                    .foregroundStyle(Theme.accent)
                Text("Nie znaleziono salonów")
                    .font(Theme.display(20))
                    .foregroundStyle(Theme.text)
                Text("Wpisz miasto, galerię albo markę.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 60)
        } else {
            LazyVStack(alignment: .leading, spacing: 22) {
                ForEach(groups, id: \.city) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        cityHeader(group.city)
                        ForEach(group.salons) { salon in
                            Button { onSelect(.salon(salon)) } label: {
                                SalonRow(salon: salon, brands: store.brands(in: salon))
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func cityHeader(_ city: String) -> some View {
        let total = store.salons(inCity: city).count
        let brandCount = store.brands(inCity: city).count
        return HStack(spacing: 8) {
            Text(city)
                .font(Theme.display(21, weight: .medium))
                .foregroundStyle(Theme.text)
            Text("\(total)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.muted)
            Spacer()
            if total > 1 {
                Button { onSelect(.city(city)) } label: {
                    HStack(spacing: 2) {
                        Text("\(brandCount) \(polishPlural(brandCount, "marka", "marki", "marek")) w mieście")
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold))
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.accentDark)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Capsule().fill(Theme.blush))
                }
                .buttonStyle(PressableStyle())
            }
        }
    }
}

struct SalonRow: View {
    let salon: Salon
    let brands: [Brand]

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "mappin.and.ellipse")
                .font(.system(size: 16))
                .foregroundStyle(Theme.accent)
                .frame(width: 38, height: 38)
                .background(Circle().fill(Theme.blush))
            VStack(alignment: .leading, spacing: 2) {
                Text(salon.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text)
                Text(salon.place)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.accentDark)
                Text(salon.fullAddress)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.muted)
                if let note = salon.note {
                    Text(note)
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.accentDark)
                }
                Text(brands.map(\.name).joined(separator: " · "))
                    .font(.system(size: 12.5))
                    .foregroundStyle(Theme.text.opacity(0.7))
                    .padding(.top, 3)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: 2) {
                Text("\(brands.count)")
                Image(systemName: "chevron.right").font(.system(size: 11, weight: .semibold))
            }
            .font(.system(size: 13, weight: .semibold).monospacedDigit())
            .foregroundStyle(Theme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.surface)
                .shadow(color: Theme.cardShadow, radius: 10, x: 0, y: 6)
        )
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.text.opacity(0.07)))
        .accessibilityElement(children: .combine)
    }
}

/// Sheet for a salon or a city, with navigation to brands (and from a city to its salons).
struct PlaceSheet: View {
    @Environment(\.dismiss) private var dismiss   // closes the whole sheet
    let route: PlaceRoute

    var body: some View {
        NavigationStack {
            PlaceDetailView(route: route)
                .toolbar { closeButton }
                .navigationDestination(for: Brand.self) {
                    BrandDetailView(brand: $0, showsCloseButton: false).toolbar { closeButton }
                }
                .navigationDestination(for: PlaceRoute.self) {
                    PlaceDetailView(route: $0).toolbar { closeButton }
                }
                .toolbarBackground(.hidden, for: .navigationBar)
        }
        .tint(Theme.accentDark)
    }

    private var closeButton: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted)
            }
            .accessibilityLabel("Zamknij")
        }
    }
}

struct PlaceDetailView: View {
    @Environment(BrandStore.self) private var store
    @Environment(\.openURL) private var openURL
    let route: PlaceRoute

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                hero
                switch route {
                case .salon(let salon):
                    if let url = salon.mapsURL {
                        Button { openURL(url) } label: {
                            Label("Pokaż na mapie", systemImage: "mappin.and.ellipse")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(Theme.text)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Capsule().fill(Theme.surface))
                                .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.35)))
                        }
                        .buttonStyle(PressableStyle())
                    }
                    let brands = store.brands(in: salon)
                    section("Marki w salonie", count: brands.count) {
                        ForEach(brands) { brand in brandLink(brand, subtitle: nil) }
                    }
                case .city(let city):
                    let salons = store.salons(inCity: city)
                    let brands = store.brands(inCity: city)
                    section("Marki w mieście", count: brands.count) {
                        ForEach(brands) { brand in
                            brandLink(brand, subtitle: salons.filter { $0.brands.contains(brand.id) }
                                .map(\.place).joined(separator: " · "))
                        }
                    }
                    section("Salony", count: salons.count) {
                        ForEach(salons) { salon in
                            NavigationLink(value: PlaceRoute.salon(salon)) {
                                SalonRow(salon: salon, brands: store.brands(in: salon))
                            }
                            .buttonStyle(PressableStyle())
                        }
                    }
                }
                note
            }
            .padding(.horizontal, 22)
            .padding(.top, 20)
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
    }

    private var hero: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Theme.accent.opacity(0.25), .clear],
                                         center: .center, startRadius: 10, endRadius: 100))
                    .frame(width: 200, height: 200)
                Image(systemName: isSalon ? "mappin.and.ellipse" : "building.2")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(.white)
                    .frame(width: 86, height: 86)
                    .background(Circle().fill(Theme.accentGradient))
                    .shadow(color: Theme.accentDark.opacity(0.35), radius: 16, y: 10)
            }
            .frame(height: 130)

            switch route {
            case .salon(let salon):
                eyebrow("Salon W.KRUK · \(salon.city)")
                title(salon.place)
                Text(salon.name)
                    .font(Theme.display(16).italic())
                    .foregroundStyle(Theme.accent)
                Text(salon.fullAddress)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
                if let note = salon.note {
                    Text(note).font(.system(size: 12)).foregroundStyle(Theme.accentDark)
                }
            case .city(let city):
                let n = store.salons(inCity: city).count
                eyebrow("Miasto")
                title(city)
                Text("\(n) \(polishPlural(n, "salon", "salony", "salonów")) W.KRUK")
                    .font(Theme.display(16).italic())
                    .foregroundStyle(Theme.accent)
            }
        }
    }

    private var isSalon: Bool {
        if case .salon = route { return true }
        return false
    }

    private func eyebrow(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .tracking(2.2)
            .foregroundStyle(Theme.muted)
    }

    private func title(_ text: String) -> some View {
        Text(text)
            .font(Theme.display(32, weight: .medium))
            .foregroundStyle(Theme.text)
            .multilineTextAlignment(.center)
    }

    private func section<Content: View>(_ title: String, count: Int, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(2.5)
                    .foregroundStyle(Theme.accent)
                Text("\(count)")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Theme.accentGradient))
                Rectangle().fill(Theme.accent.opacity(0.25)).frame(height: 0.5)
            }
            content()
        }
    }

    private func brandLink(_ brand: Brand, subtitle: String?) -> some View {
        NavigationLink(value: brand) {
            HStack(spacing: 12) {
                Monogram(brand: brand, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(brand.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(Theme.text)
                    Text(subtitle ?? "\(brand.tier.label) · \(brand.country)")
                        .font(.system(size: 12.5))
                        .foregroundStyle(Theme.muted)
                        .multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.muted.opacity(0.6))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.surface)
                    .shadow(color: Theme.cardShadow, radius: 10, x: 0, y: 6)
            )
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.text.opacity(0.07)))
        }
        .buttonStyle(PressableStyle())
    }

    private var note: some View {
        let names = store.unlistedBrands.prefix(3).map(\.name).joined(separator: ", ")
        return Text("Lista obejmuje marki, dla których W.KRUK lub producent publikuje salony. Inne marki z oferty (np. \(names)) też mogą tu być — dostępność konkretnego modelu sprawdzisz na [wkruk.pl](https://wkruk.pl/1840/salony).")
            .font(.system(size: 12))
            .foregroundStyle(Theme.muted.opacity(0.85))
            .tint(Theme.accentDark)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

func polishPlural(_ n: Int, _ one: String, _ few: String, _ many: String) -> String {
    if n == 1 { return one }
    if (2...4).contains(n % 10) && !(12...14).contains(n % 100) { return few }
    return many
}
