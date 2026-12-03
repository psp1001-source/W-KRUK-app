import SwiftUI

struct ContentView: View {
    @Environment(BrandStore.self) private var store
    @State private var selected: Brand?
    @State private var place: PlaceRoute?
    @State private var tab: Tab = .brands

    enum Tab: String, CaseIterable, Identifiable {
        case brands = "Marki", salons = "Salony"
        var id: String { rawValue }
    }

    private let columns = [GridItem(.adaptive(minimum: 160), spacing: 14)]

    var body: some View {
        @Bindable var store = store

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    Picker("Widok", selection: $tab.animation(.easeInOut(duration: 0.2))) {
                        ForEach(Tab.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 20)
                    if tab == .salons {
                        resultsBar
                        SalonList { place = $0 }
                    } else {
                        FilterChips()
                        resultsBar
                        if store.results.isEmpty {
                            emptyState
                        } else {
                            LazyVGrid(columns: columns, spacing: 14) {
                                ForEach(store.results) { brand in
                                    Button { selected = brand } label: {
                                        BrandCard(brand: brand)
                                    }
                                    .buttonStyle(PressableStyle())
                                    .transition(.opacity.combined(with: .scale(scale: 0.96)))
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                    footer
                }
                .padding(.bottom, 32)
                .animation(.spring(response: 0.4, dampingFraction: 0.85), value: store.results)
            }
            .scrollDismissesKeyboard(.immediately)
            .background(Theme.background.ignoresSafeArea())
            .searchable(text: $store.query,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: tab == .brands ? "Szukaj marki, kolekcji, kraju…" : "Szukaj miasta, galerii lub marki…")
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("W.KRUK")
                        .font(Theme.display(18, weight: .semibold))
                        .tracking(4)
                        .foregroundStyle(Theme.accentGradient)
                }
                if tab == .brands {
                    ToolbarItem(placement: .topBarTrailing) { sortMenu }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Theme.base, for: .navigationBar)
            .sheet(item: $selected) { brand in
                BrandDetailView(brand: brand)
                    .presentationDragIndicator(.visible)
                    .presentationBackground(Theme.base)
            }
        }
        .sheet(item: $place) { route in
            PlaceSheet(route: route)
                .presentationDragIndicator(.visible)
                .presentationBackground(Theme.base)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("JUBILER OD 1840")
                .font(.system(size: 11, weight: .semibold))
                .tracking(3)
                .foregroundStyle(Theme.accent)
            Text("Świat marek")
                .font(Theme.display(38))
                .foregroundStyle(Theme.text)
            Text("Odkryj zewnętrzne marki zegarków i biżuterii dostępne w salonach W.KRUK w Polsce — od klasyki po haute horlogerie.")
                .font(.system(size: 15))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 0) {
                stat(value: store.brands.count, label: polishPlural(store.brands.count, "marka", "marki", "marek"))
                divider
                stat(value: store.premiumCount, label: "premium")
                divider
                stat(text: "Polska", label: "dostępność")
            }
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Theme.surface)
                    .shadow(color: Theme.cardShadow, radius: 14, x: 0, y: 8)
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(Theme.accent.opacity(0.18)))
            )
            .padding(.top, 8)
        }
        .padding(.horizontal, 20)
        .padding(.top, 8)
    }

    private func stat(value: Int, label: String) -> some View {
        stat(text: "\(value)", label: label)
    }

    private func stat(text: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(text)
                .font(Theme.display(text.count > 3 ? 21 : 26, weight: .medium))
                .frame(height: 31)
                .foregroundStyle(Theme.accentGradient)
            Text(label.uppercased())
                .font(.system(size: 10, weight: .medium))
                .tracking(1.5)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
    }

    private var divider: some View {
        Rectangle().fill(Theme.accent.opacity(0.2)).frame(width: 0.5, height: 34)
    }

    private var resultsBar: some View {
        HStack {
            Text(resultsLabel)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Theme.muted)
            Spacer()
            if tab == .brands {
                Text(store.sort.label)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted.opacity(0.7))
            }
        }
        .padding(.horizontal, 20)
    }

    private var resultsLabel: String {
        if tab == .salons {
            let groups = store.salonResults
            let n = groups.reduce(0) { $0 + $1.salons.count }
            let cities = groups.count > 1 ? " · \(groups.count) \(polishPlural(groups.count, "miasto", "miasta", "miast"))" : ""
            return "\(n) \(polishPlural(n, "salon", "salony", "salonów"))" + cities
        }
        let n = store.results.count
        return "\(n) \(polishPlural(n, "marka", "marki", "marek"))"
    }

    private var sortMenu: some View {
        @Bindable var store = store
        return Menu {
            Picker("Sortuj", selection: $store.sort) {
                ForEach(BrandSort.allCases) { Text($0.label).tag($0) }
            }
        } label: {
            Image(systemName: "arrow.up.arrow.down.circle")
                .foregroundStyle(Theme.accent)
        }
        .accessibilityLabel("Sortowanie")
    }

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: store.filter == .favorites ? "heart" : "magnifyingglass")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Theme.accent)
            Text(store.filter == .favorites && store.query.isEmpty
                 ? "Brak ulubionych marek"
                 : "Nie znaleziono marek")
                .font(Theme.display(20))
                .foregroundStyle(Theme.text)
            Text(store.filter == .favorites && store.query.isEmpty
                 ? "Dotknij serca na karcie marki, aby dodać ją do ulubionych."
                 : "Spróbuj innej frazy lub zmień filtr.")
                .font(.system(size: 14))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
        .padding(.horizontal, 40)
    }

    private var footer: some View {
        Text("Dostępność marek i modeli może różnić się w zależności od salonu.\nAktualną ofertę sprawdzisz na wkruk.pl.")
            .font(.system(size: 11))
            .foregroundStyle(Theme.muted.opacity(0.7))
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 30)
            .padding(.top, 12)
    }
}

struct PressableStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

#Preview {
    ContentView()
        .environment(BrandStore())
        .preferredColorScheme(.light)
}
