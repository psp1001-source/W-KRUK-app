import SwiftUI

struct BrandCard: View {
    @Environment(BrandStore.self) private var store
    let brand: Brand

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Monogram(brand: brand, size: 48)
                Spacer()
                Button {
                    withAnimation(.spring(response: 0.3)) { store.toggleFavorite(brand) }
                } label: {
                    Image(systemName: store.isFavorite(brand) ? "heart.fill" : "heart")
                        .font(.system(size: 15))
                        .foregroundStyle(store.isFavorite(brand) ? Theme.accent : Theme.muted)
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 32, height: 32)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact(weight: .light), trigger: store.isFavorite(brand))
                .accessibilityLabel(store.isFavorite(brand) ? "Usuń z ulubionych" : "Dodaj do ulubionych")
            }

            Spacer(minLength: 0)

            VStack(alignment: .leading, spacing: 4) {
                Text(brand.name)
                    .font(Theme.display(19, weight: .medium))
                    .foregroundStyle(Theme.text)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                Text("\(brand.country) · \(String(brand.founded))")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.muted)
            }

            HStack(spacing: 6) {
                TierBadge(tier: brand.tier)
                Spacer()
                ForEach(brand.categories) { category in
                    Image(systemName: category.symbol)
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.muted)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 190, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Theme.surface)
                .shadow(color: Theme.cardShadow, radius: 14, x: 0, y: 8)
                .overlay {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .strokeBorder(
                            brand.tier == .luxury
                                ? AnyShapeStyle(LinearGradient(colors: [Theme.accent.opacity(0.6), Theme.accent.opacity(0.05)],
                                                               startPoint: .topLeading, endPoint: .bottomTrailing))
                                : AnyShapeStyle(Theme.text.opacity(0.08)),
                            lineWidth: 1)
                }
        }
        .contentShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
