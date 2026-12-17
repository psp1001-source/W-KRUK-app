import SwiftUI

/// "Sprawdź model": links to each model's page on wkruk.pl, where W.KRUK's
/// "Sprawdź dostępność w salonie" button shows which salons have it.
struct ModelsSection: View {
    let brand: Brand
    let models: [ProductModel]
    @Environment(\.openURL) private var openURL
    @State private var query = ""
    @State private var shown = 20

    private var hits: [ProductModel] {
        let words = query.split(separator: " ").map(String.init)
        guard !words.isEmpty else { return models }
        return models.filter { m in words.allSatisfy { m.name.localizedStandardContains($0) } }
    }

    var body: some View {
        let hits = self.hits
        VStack(alignment: .leading, spacing: 10) {
            Text("Wybierz model — otworzy się jego strona na wkruk.pl, gdzie przycisk „Sprawdź dostępność w salonie” pokaże, w których salonach jest.")
                .font(.system(size: 13))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
            if models.count > 8 {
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
            }
            if hits.isEmpty {
                Text("Brak modeli pasujących do „\(query.trimmingCharacters(in: .whitespaces))”.")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.muted)
                    .padding(.vertical, 6)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(hits.prefix(shown).enumerated()), id: \.element.id) { index, model in
                        if index > 0 { Divider().padding(.leading, 14) }
                        row(model)
                    }
                }
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Theme.base))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.text.opacity(0.07)))
                .shadow(color: Theme.cardShadow, radius: 12, y: 6)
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
            if let url = model.url { openURL(url) }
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
        .accessibilityHint("Otwiera stronę modelu na wkruk.pl, gdzie można sprawdzić dostępność w salonie")
    }
}
