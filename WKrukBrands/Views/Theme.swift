import SwiftUI

enum Theme {
    // Brand palette: white with pink accents.
    static let accent = Color(red: 0.831, green: 0.365, blue: 0.529)        // #D45D87
    static let accentDark = Color(red: 0.698, green: 0.247, blue: 0.412)    // #B23F69
    static let accentLight = Color(red: 0.965, green: 0.788, blue: 0.847)   // #F6C9D8
    static let blush = Color(red: 0.992, green: 0.949, blue: 0.965)         // #FDF2F6
    static let base = Color.white
    static let surface = Color.white
    static let surfaceHigh = Color(red: 0.969, green: 0.953, blue: 0.961)   // #F7F3F5
    static let text = Color(red: 0.122, green: 0.102, blue: 0.114)          // #1F1A1D
    static let muted = Color(red: 0.541, green: 0.498, blue: 0.522)         // #8A7F85

    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.910, green: 0.525, blue: 0.659), accent, Color(red: 0.722, green: 0.271, blue: 0.435)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let background = LinearGradient(
        colors: [blush, .white, .white],
        startPoint: .top, endPoint: .bottom
    )

    static let cardShadow = Color(red: 0.698, green: 0.247, blue: 0.412).opacity(0.12)

    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

extension BrandTier {
    var color: Color {
        switch self {
        case .luxury: Theme.accent
        case .premium: Theme.accentDark
        case .standard: Theme.text.opacity(0.75)
        case .fashion: Theme.muted
        }
    }
}

struct TierBadge: View {
    let tier: BrandTier

    var body: some View {
        HStack(spacing: 4) {
            if tier == .luxury {
                Image(systemName: "crown.fill").font(.system(size: 8))
            }
            Text(tier.label.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .tracking(1.4)
        }
        .foregroundStyle(tier == .luxury ? Theme.base : tier.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background {
            if tier == .luxury {
                Capsule().fill(Theme.accentGradient)
            } else {
                Capsule().strokeBorder(tier.color.opacity(0.5), lineWidth: 0.8)
            }
        }
    }
}

struct Monogram: View {
    let brand: Brand
    var size: CGFloat = 56

    var body: some View {
        ZStack {
            Circle()
                .fill(brand.tier.isPremium ? Theme.blush : Theme.surfaceHigh)
            Circle()
                .strokeBorder(brand.tier.isPremium ? AnyShapeStyle(Theme.accentGradient)
                                                   : AnyShapeStyle(Theme.muted.opacity(0.4)),
                              lineWidth: size * 0.025)
            Circle()
                .strokeBorder(Theme.accent.opacity(0.15), lineWidth: 0.6)
                .padding(size * 0.08)
            Text(brand.monogram)
                .font(Theme.display(size * (brand.monogram.count > 2 ? 0.27 : 0.36), weight: .medium))
                .foregroundStyle(brand.tier.isPremium ? AnyShapeStyle(Theme.accentGradient)
                                                      : AnyShapeStyle(Theme.text))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
