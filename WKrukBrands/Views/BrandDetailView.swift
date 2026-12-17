import SwiftUI

struct BrandDetailView: View {
    @Environment(BrandStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let brand: Brand
    /// Hidden when the view is pushed inside the salon sheet, which has its own close button.
    var showsCloseButton = true

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                hero
                facts
                section(title: "Dostępność w salonach") {
                    salonList
                }
                if let models = store.models[brand.id], !models.isEmpty {
                    section(title: "Sprawdź model · \(models.count)") {
                        ModelsSection(brand: brand, models: models)
                    }
                }
                section(title: "O marce") {
                    Text(brand.description)
                        .font(.system(size: 16))
                        .lineSpacing(5)
                        .foregroundStyle(Theme.text.opacity(0.88))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                actions
            }
            .padding(.horizontal, 22)
            .padding(.top, 36)
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
            if showsCloseButton {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.muted)
                        .frame(width: 32, height: 32)
                        .background(Circle().fill(Theme.base).shadow(color: .black.opacity(0.08), radius: 6, y: 2))
                }
                .padding(16)
                .accessibilityLabel("Zamknij")
            }
        }
    }

    private var hero: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [Theme.accent.opacity(0.25), .clear],
                                         center: .center, startRadius: 10, endRadius: 110))
                    .frame(width: 220, height: 220)
                Monogram(brand: brand, size: 108)
            }
            .frame(height: 150)

            TierBadge(tier: brand.tier)
            Text(brand.name)
                .font(Theme.display(34, weight: .medium))
                .foregroundStyle(Theme.text)
                .multilineTextAlignment(.center)
            Text(brand.tagline)
                .font(Theme.display(16).italic())
                .foregroundStyle(Theme.accent)
                .multilineTextAlignment(.center)
        }
    }

    /// Watch-only brand (jewelry brands, even ones that also sell watches, get the general wording).
    private var sellsWatches: Bool { brand.categories.contains(.watches) && !brand.categories.contains(.jewelry) }

    private var availabilitySteps: [String] {
        sellsWatches ? [
            "Otwórz wybrany zegarek na wkruk.pl.",
            "Sprawdź dostępność w salonie — wybierz miasto i salon.",
            "Zarezerwuj zegarek albo zamów go z bezpłatnym odbiorem w wybranym salonie (do 12 dni roboczych).",
        ] : [
            "Otwórz wybrany produkt na wkruk.pl.",
            "Sprawdź dostępność w salonie — wybierz miasto i salon.",
            "Zarezerwuj produkt albo zamów go z bezpłatnym odbiorem w wybranym salonie.",
        ]
    }

    @ViewBuilder
    private var salonList: some View {
        let groups = store.salonsByCity(for: brand)
        if groups.isEmpty {
            VStack(alignment: .leading, spacing: 14) {
                Text(sellsWatches
                     ? "W.KRUK sprzedaje markę **\(brand.name)** w salonach i na wkruk.pl — nie tylko online, ale też nie w każdym salonie. Listy salonów z tą marką W.KRUK nie publikuje, a dostępność konkretnego modelu widać na żywo w sklepie:"
                     : "Markę **\(brand.name)** znajdziesz na wkruk.pl i w salonach W.KRUK, ale listy salonów z tą marką W.KRUK nie publikuje. Dostępność konkretnego produktu widać w sklepie:")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.text.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(Array(availabilitySteps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(Theme.accentDark)
                                .frame(width: 22, height: 22)
                                .background(Circle().fill(Theme.base))
                                .overlay(Circle().strokeBorder(Theme.accent.opacity(0.4)))
                            Text(step)
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.text.opacity(0.8))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                if sellsWatches && brand.tier.isPremium {
                    // W.KRUK premium watch sales expert (listed on wkruk.pl premium brand pages).
                    Text("Przy markach premium pomoże też ekspert W.KRUK: [+48 726 150 099](tel:+48726150099), [zegarki.premium@wkruk.pl](mailto:zegarki.premium@wkruk.pl)")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.muted)
                        .tint(Theme.accentDark)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let url = brand.shopURL {
                    Button { openURL(url) } label: {
                        Label("Sprawdź dostępność na wkruk.pl", systemImage: "globe")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Capsule().fill(Theme.accentGradient))
                    }
                    .buttonStyle(PressableStyle())
                }
                Button { openURL(salonFinderURL) } label: {
                    Label("Znajdź salon W.KRUK", systemImage: "mappin.and.ellipse")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accentDark)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(Theme.base))
                        .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.4)))
                }
                .buttonStyle(PressableStyle())
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.blush))
        } else {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(groups, id: \.city) { group in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 8) {
                            Text(group.city)
                                .font(Theme.display(19, weight: .medium))
                                .foregroundStyle(Theme.text)
                            Text("\(group.salons.count)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.muted)
                        }
                        ForEach(group.salons) { salon in
                            salonRow(salon)
                        }
                    }
                }
                Text("Dostępność modeli może się różnić — przed wizytą warto zadzwonić do salonu.")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.muted.opacity(0.8))
            }
        }
    }

    private func salonRow(_ salon: Salon) -> some View {
        Button {
            if let url = salon.mapsURL { openURL(url) }
        } label: {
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
                        .fixedSize(horizontal: false, vertical: true)
                    if let note = salon.note {
                        Text(note)
                            .font(.system(size: 12))
                            .foregroundStyle(Theme.accentDark)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                HStack(spacing: 3) {
                    Text("Mapa")
                    Image(systemName: "arrow.up.right")
                }
                .font(.system(size: 12, weight: .semibold))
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
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel("\(salon.name), \(salon.place), \(salon.fullAddress). Pokaż na mapie")
    }

    private var facts: some View {
        HStack(spacing: 0) {
            fact(icon: "globe.europe.africa", value: brand.country, label: "Pochodzenie")
            Rectangle().fill(Theme.accent.opacity(0.2)).frame(width: 0.5, height: 40)
            fact(icon: "calendar", value: String(brand.founded), label: "Od roku")
            Rectangle().fill(Theme.accent.opacity(0.2)).frame(width: 0.5, height: 40)
            fact(icon: brand.categories.first?.symbol ?? "tag",
                 value: brand.categories.map(\.label).joined(separator: ", "),
                 label: "Kategorie")
        }
        .padding(.vertical, 16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.blush))
    }

    private func fact(icon: String, value: String, label: String) -> some View {
        VStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(Theme.accent)
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.text)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
            Text(label.uppercased())
                .font(.system(size: 9, weight: .medium))
                .tracking(1.2)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 4)
    }

    private func section<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .tracking(2.5)
                    .foregroundStyle(Theme.accent)
                Rectangle().fill(Theme.accent.opacity(0.25)).frame(height: 0.5)
            }
            content()
        }
    }

    private var actions: some View {
        VStack(spacing: 12) {
            if let url = brand.shopURL {
                Button { openURL(url) } label: {
                    HStack {
                        Text("Zobacz ofertę w W.KRUK")
                        Image(systemName: "arrow.up.right")
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.base)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Capsule().fill(Theme.accentGradient))
                }
                .buttonStyle(PressableStyle())
            }

            HStack(spacing: 12) {
                Button {
                    withAnimation { store.toggleFavorite(brand) }
                } label: {
                    Label(store.isFavorite(brand) ? "W ulubionych" : "Ulubione",
                          systemImage: store.isFavorite(brand) ? "heart.fill" : "heart")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(maxWidth: .infinity)
                }
                .sensoryFeedback(.success, trigger: store.isFavorite(brand))

                if let url = brand.shopURL {
                    ShareLink(item: url, subject: Text(brand.name),
                              message: Text("\(brand.name) w W.KRUK")) {
                        Label("Udostępnij", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Theme.text)
            .buttonStyle(OutlineButtonStyle())
        }
        .padding(.top, 4)
    }
}

private struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.vertical, 14)
            .background(Capsule().fill(Theme.surface))
            .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.35)))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

#Preview {
    let store = BrandStore()
    return BrandDetailView(brand: store.brands.first!)
        .environment(store)
        .preferredColorScheme(.light)
}
