# W.KRUK Marki — iOS

Aplikacja iOS (SwiftUI) – elegancka wyszukiwarka zewnętrznych marek zegarków i biżuterii dostępnych w W.KRUK, łącznie z markami premium i luksusowymi.

## Funkcje
- Wyszukiwanie po nazwie marki, kolekcji (np. „Submariner”, „PRX”), kraju lub kategorii
- Filtry: Wszystkie · Premium · Ulubione · Zegarki · Biżuteria · Akcesoria
- Sortowanie: alfabetycznie, wg prestiżu, wg roku założenia
- Karta marki: opis, pochodzenie, rok założenia, kolekcje, przycisk „Zobacz ofertę w W.KRUK” (otwiera wyszukiwarkę wkruk.pl), udostępnianie
- Ulubione zapisywane na urządzeniu
- Ciemny, luksusowy design (czerń + złoto, typografia szeryfowa), iPhone i iPad

## Uruchomienie
Wymagania: Mac z **Xcode 16+**, iOS 17+.

1. Otwórz `WKrukBrands.xcodeproj` w Xcode.
2. W *Signing & Capabilities* wybierz swój zespół (Team).
3. Wybierz symulator lub podłączony iPhone i naciśnij ▶︎ Run.

Publikacja w App Store: *Product → Archive* → *Distribute App* (wymaga konta Apple Developer).

## Dane marek
Lista marek znajduje się w `WKrukBrands/Data/brands.json` – można ją edytować bez zmian w kodzie.
Pole `tier`: `luxury` / `premium` (liczone jako Premium), `standard`, `fashion`.
Pole `verified: false` oznacza markę, której obecności w ofercie W.KRUK nie udało się potwierdzić w publicznych źródłach – warto ją sprawdzić z aktualną ofertą.

## Struktura
```
WKrukBrands/
  App/        punkt wejścia aplikacji
  Models/     model Brand, kategorie, poziomy marek
  Store/      BrandStore – wyszukiwanie, filtry, sortowanie, ulubione
  Views/      ekran główny, karty, szczegóły marki, motyw
  Data/       brands.json
```
