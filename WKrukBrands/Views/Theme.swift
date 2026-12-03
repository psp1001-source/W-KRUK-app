import SwiftUI

enum Theme {
    static let gold = Color(red: 0.788, green: 0.651, blue: 0.420)
    static let goldLight = Color(red: 0.925, green: 0.835, blue: 0.635)
    static let ink = Color(red: 0.055, green: 0.051, blue: 0.047)
    static let surface = Color(red: 0.102, green: 0.094, blue: 0.086)
    static let surfaceHigh = Color(red: 0.149, green: 0.137, blue: 0.122)
    static let cream = Color(red: 0.961, green: 0.941, blue: 0.902)
    static let muted = Color(red: 0.604, green: 0.580, blue: 0.541)

    static let goldGradient = LinearGradient(
        colors: [goldLight, gold, Color(red: 0.62, green: 0.49, blue: 0.28)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    static let background = LinearGradient(
        colors: [Color(red: 0.09, green: 0.08, blue: 0.07), ink],
        startPoint: .top, endPoint: .bottom
    )

    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }
}

extension BrandTier {
    var color: Color {
        switch self {
        case .luxury: Theme.gold
        case .premium: Theme.goldLight
        case .standard: Theme.cream.opacity(0.8)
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
        .foregroundStyle(tier == .luxury ? Theme.ink : tier.color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background {
            if tier == .luxury {
                Capsule().fill(Theme.goldGradient)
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
                .fill(Theme.surfaceHigh)
            Circle()
                .strokeBorder(brand.tier.isPremium ? AnyShapeStyle(Theme.goldGradient)
                                                   : AnyShapeStyle(Theme.muted.opacity(0.4)),
                              lineWidth: size * 0.025)
            Circle()
                .strokeBorder(Theme.gold.opacity(0.15), lineWidth: 0.6)
                .padding(size * 0.08)
            Text(brand.monogram)
                .font(Theme.display(size * (brand.monogram.count > 2 ? 0.27 : 0.36), weight: .medium))
                .foregroundStyle(brand.tier.isPremium ? AnyShapeStyle(Theme.goldGradient)
                                                      : AnyShapeStyle(Theme.cream))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}
