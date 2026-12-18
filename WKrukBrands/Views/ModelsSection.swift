import SwiftUI

/// "Sprawdź model": each model opens its wkruk.pl page in AvailabilitySheet,
/// which presses W.KRUK's "Sprawdź dostępność w salonie" button.
struct ModelsSection: View {
    let brand: Brand
    let models: [ProductModel]
    @Environment(\.openURL) private var openURL
    @State private var query = ""
    @State private var shown = 20
    @State private var isOpen = false
    /// Model whose salon availability is shown in the in-app sheet.
    @State private var checking: ProductModel?

    private var hits: [ProductModel] {
        let words = query.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return models }
        return models.filter { m in words.allSatisfy { m.name.localizedStandardContains($0) } }
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { isOpen.toggle() }
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: brand.categories.contains(.watches) ? "watch.analog" : "sparkles")
                        .font(.system(size: 17))
                        .foregroundStyle(Theme.accent)
                        .frame(width: 38, height: 38)
                        .background(Circle().fill(Theme.blush))
                    VStack(alignment: .leading, spacing: 1) {
                        Text("Modele na wkruk.pl")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.text)
                        Text(isOpen ? "Ukryj listę" : "\(models.count) \(polishPlural(models.count, "model", "modele", "modeli")) · rozwiń, aby wyszukać")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.muted)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                        .rotationEffect(.degrees(isOpen ? 90 : 0))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "rozwinięta" : "zwinięta")
            .accessibilityHint("Lista modeli marki z wyszukiwarką")

            if isOpen {
                Divider()
                expanded
                    .padding(12)
                    .transition(.opacity)
            }
        }
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.base))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.text.opacity(0.07)))
        .shadow(color: Theme.cardShadow, radius: 12, y: 6)
        .onChange(of: brand.id) { isOpen = false; query = ""; shown = 20 }
        .sheet(item: $checking) { model in
            AvailabilitySheet(model: model, brandName: brand.name)
        }
    }

    @ViewBuilder
    private var expanded: some View {
        let hits = self.hits
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Theme.muted)
                TextField("Szukaj modelu", text: $query)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .submitLabel(.search)
                if !query.isEmpty {
                    Button { query = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Theme.muted)
                    }
                    .accessibilityLabel("Wyczyść")
                }
            }
            .font(.system(size: 16))
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(Capsule().fill(Theme.surfaceHigh))
            .onChange(of: query) { shown = 20 }
            Text("Stuknij model — aplikacja otworzy jego stronę W.KRUK i od razu naciśnie „Sprawdź dostępność w salonie”.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            if !query.trimmingCharacters(in: .whitespaces).isEmpty {
                Text("Znaleziono: \(hits.count) z \(models.count).")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.accentDark)
            }
            if hits.isEmpty {
                Text("Brak modeli pasujących do „\(query.trimmingCharacters(in: .whitespaces))”.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .padding(.vertical, 6)
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(hits.prefix(shown).enumerated()), id: \.element.id) { index, model in
                        if index > 0 { Divider().padding(.leading, 14) }
                        row(model)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.base))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.text.opacity(0.07)))
            }
            if hits.count > shown {
                Button { shown += 40 } label: {
                    Text("Pokaż więcej (\(hits.count - shown))")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.accentDark)
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                        .background(Capsule().fill(Theme.base))
                        .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.4)))
                }
                .buttonStyle(PressableStyle())
            }
        }
    }

    private func row(_ model: ProductModel) -> some View {
        Button {
            checking = model
        } label: {
            HStack(spacing: 10) {
                Text(model.name)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(Theme.text)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let price = model.formattedPrice {
                    Text(price)
                        .font(.system(size: 13).monospacedDigit())
                        .foregroundStyle(Theme.muted)
                }
                Image(systemName: "arrow.up.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.accent)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(brand.name) \(model.name)\(model.formattedPrice.map { ", \($0)" } ?? "")")
        .accessibilityHint("Otwiera stronę modelu W.KRUK i pokazuje dostępność w salonach")
    }
}
