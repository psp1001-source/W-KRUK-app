import SwiftUI

struct FilterChips: View {
    @Environment(BrandStore.self) private var store
    @Namespace private var selection

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.visibleFilters) { filter in
                    chip(filter)
                }
            }
            .padding(.horizontal, 20)
        }
        .scrollClipDisabled()
    }

    private func chip(_ filter: BrandFilter) -> some View {
        let isSelected = store.filter == filter
        return Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                store.filter = filter
            }
        } label: {
            HStack(spacing: 6) {
                Image(systemName: filter.symbol)
                    .symbolVariant(isSelected ? .fill : .none)
                    .font(.system(size: 12, weight: .medium))
                Text(filter.label)
                    .font(.system(size: 14, weight: .medium))
                Text("\(store.count(for: filter))")
                    .font(.system(size: 11, weight: .semibold).monospacedDigit())
                    .opacity(0.6)
            }
            .foregroundStyle(isSelected ? Theme.base : Theme.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    Capsule().fill(Theme.accentGradient)
                        .matchedGeometryEffect(id: "chip", in: selection)
                } else {
                    Capsule().fill(Theme.surface)
                        .overlay(Capsule().strokeBorder(Theme.text.opacity(0.08)))
                }
            }
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
