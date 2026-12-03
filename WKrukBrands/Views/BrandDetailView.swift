import SwiftUI

struct BrandDetailView: View {
    @Environment(BrandStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    let brand: Brand

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                hero
                facts
                section(title: "O marce") {
                    Text(brand.description)
                        .font(.system(size: 16))
                        .lineSpacing(5)
                        .foregroundStyle(Theme.text.opacity(0.88))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                section(title: "Kolekcje") {
                    FlowLayout(spacing: 8) {
                        ForEach(brand.collections, id: \.self) { name in
                            Text(name)
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(Theme.text)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Theme.base))
                                .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.3)))
                        }
                    }
                }
                actions
            }
            .padding(.horizontal, 22)
            .padding(.top, 36)
            .padding(.bottom, 30)
        }
        .background(Theme.background.ignoresSafeArea())
        .overlay(alignment: .topTrailing) {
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

/// Simple wrapping layout for collection tags.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, widest: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                y += rowHeight + spacing
                x = 0
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
            widest = max(widest, x - spacing)
        }
        return CGSize(width: proposal.width ?? widest, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX, x > bounds.minX {
                y += rowHeight + spacing
                x = bounds.minX
                rowHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    let store = BrandStore()
    return BrandDetailView(brand: store.brands.first!)
        .environment(store)
        .preferredColorScheme(.light)
}
