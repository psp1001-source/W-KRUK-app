# W.KRUK Marki

Elegancka wyszukiwarka zewnętrznych marek zegarków i biżuterii dostępnych w W.KRUK, łącznie z markami premium i luksusowymi.

## Instalacja na iPhonie (bez Maca)
Aplikacja w folderze `docs/` to aplikacja webowa (PWA). Po dodaniu do ekranu początkowego działa jak zwykła aplikacja: ma własną ikonę, otwiera się na pełnym ekranie i działa offline.

1. Włącz GitHub Pages: **Settings → Pages → Build and deployment → Deploy from a branch**, wybierz gałąź z aplikacją i folder **`/docs`**, a potem **Save**.
   Repozytorium prywatne wymaga do tego planu GitHub Pro. Bez niego trzeba zmienić widoczność na publiczną (**Settings → General → Danger Zone**).
2. Po około minucie otwórz na iPhonie w **Safari** adres: `https://psp1001-source.github.io/W-KRUK-app/`
3. Stuknij **Udostępnij** (kwadrat ze strzałką), potem **„Do ekranu początkowego”**, potem **Dodaj**.

## Windows
Folder `windows/` zawiera aplikację na komputer z gotowym instalatorem **`windows/W.KRUK-Marki-Setup.exe`** (na GitHubie: kliknij plik, a potem **Download**). Wystarczy kliknąć go dwukrotnie: aplikacja zainstaluje się, utworzy skrót na pulpicie i w menu Start, a potem sama się uruchomi. Szczegóły: [windows/README.md](windows/README.md).

## Wersja natywna iOS (opcjonalnie)
`WKrukBrands.xcodeproj` to ta sama aplikacja w SwiftUI. Do zbudowania potrzebny jest Mac z Xcode 16+ (iOS 17+).

## Funkcje
- Wyszukiwanie po nazwie marki, kolekcji (np. „Submariner”, „PRX”), kraju lub kategorii
- Filtry: Wszystkie · Premium · Ulubione · Zegarki · Biżuteria (filtr Akcesoria pojawi się, gdy któraś marka będzie miała tę kategorię)
- Sortowanie: alfabetycznie, wg prestiżu, wg roku założenia
- Karta marki: salony z adresami, opis, pochodzenie, rok założenia, przycisk „Zobacz ofertę w W.KRUK” (otwiera stronę marki na wkruk.pl), udostępnianie
- Sekcja „Sprawdź model” na karcie marki: lista modeli marki w sklepie wkruk.pl z cenami i wyszukiwarką. Każdy model prowadzi prosto do swojej strony na wkruk.pl, gdzie przycisk W.KRUK „Sprawdź dostępność w salonie” pokazuje, w których salonach jest. Dane (`docs/models.js`, `WKrukBrands/Data/models.json`) pochodzą z publicznych list produktów na stronach marek wkruk.pl (dane strukturalne schema.org), stan na 17 grudnia 2026 — modele wycofane po tej dacie mogą już nie mieć strony. Aplikacja nie pobiera stanów magazynowych; dostępność sprawdza się na stronie W.KRUK. Marki bez sprzedaży online (Rolex, Patek Philippe) i bez modeli na wkruk.pl nie mają tej sekcji
- W aplikacji Windows i w natywnej wersji na iPhone'a (SwiftUI) kliknięcie modelu otwiera jego stronę W.KRUK w oknie aplikacji i raz naciska przycisk W.KRUK „Sprawdź dostępność w salonie”, tak jak zrobiłby to użytkownik. Dostępność pokazuje sama strona W.KRUK; aplikacja niczego z niej nie odczytuje ani nie zapisuje. Gdy przycisku nie ma (model niedostępny w salonach albo zmieniona strona), po 20 s pojawia się krótka informacja
  W wersji na iPhone'a z przeglądarki (PWA) to niemożliwe — przeglądarka nie pozwala jednej stronie sterować inną — więc link prowadzi na stronę modelu, gdzie przycisk naciska się samemu
- Widok „Salony”: lista salonów W.KRUK według miast z markami dostępnymi w każdym z nich; po wybraniu salonu albo miasta (przycisk „… marek w mieście”) widać wszystkie jego marki i można przejść do karty marki. Wyszukiwanie po mieście, galerii, nazwie salonu lub marce
- Ulubione zapisywane na urządzeniu
- Jasny design: biel z różowymi akcentami (jak w aktualnej komunikacji W.KRUK), typografia szeryfowa, iPhone i iPad

## Dane marek
Lista marek: `WKrukBrands/Data/brands.json` (wersja natywna) oraz `docs/brands.js` (wersja na iPhone'a, te same dane). Można je edytować bez zmian w kodzie. Po zmianie w `docs/` podbij `VERSION` w `docs/sw.js`, żeby telefony pobrały nową wersję.
Marki i ich kategorie odpowiadają ofercie wkruk.pl (menu i mapa strony, stan na 3 grudnia 2026): np. Cartier i marki modowe są w W.KRUK tylko jako zegarki. Biżuteria pochodzi z działu „Biżuteria luksusowa” na wkruk.pl (stan na 11 grudnia 2026): Chopard, Pomellato, Gucci, Dolce & Gabbana, Pasquale Bruni, Marco Bicego, Nanis, Cammilli Firenze, Birks, Recarlo, Ginette NY, Hulchi Belluni i Shaun Leane, a także polska marka Picky Pica. Pominięte zostały Casato i Enrico Capra, z których na wkruk.pl zostało tylko po jednym produkcie z końcówek kolekcji. Marki zegarków odpowiadają markom z działu „Zegarki” na wkruk.pl (stan na 17 grudnia 2026), w tym Junghans, Epos, Herbelin, Atlantic, Aviator, Vostok-Europe, Timex i Garmin; pominięte są Lip i Sector (brak produktów) oraz Carl von Zeyten (tylko końcówki kolekcji). Usunięte zostały Breitling i Guess, bo W.KRUK nie ma ich już w ofercie (brak strony marki i produktów na wkruk.pl).
Pole `tier`: `luxury` / `premium` (liczone jako Premium), `standard`, `fashion`.
Pole `verified: false` oznacza markę, której obecności w ofercie W.KRUK nie udało się potwierdzić w publicznych źródłach – warto ją sprawdzić z aktualną ofertą.
Pole `wkrukPage`: adres strony marki na wkruk.pl (np. `https://wkruk.pl/zegarki/boss`), używany przez przycisk oferty i do sprawdzania dostępności w salonach. Mają je wszystkie marki (adresy sprawdzone z mapą strony wkruk.pl). Marka bez niego otwiera dział zegarków, bo wyniki wyszukiwarki wkruk.pl nie mają własnego adresu.

### Salony
Lista salonów z adresami i markami: `docs/salons.js` (oraz `WKrukBrands/Data/salons.json` dla wersji natywnej). Każdy salon ma pole `brands` z identyfikatorami marek (`id` z listy marek). Karta marki pokazuje salony pogrupowane według miast z przyciskiem „Mapa”. Dla marek luksusowych (Rolex, Patek Philippe, Cartier, Chopard, Bvlgari, Jaeger-LeCoultre, IWC, Hublot, Panerai, Zenith, Franck Muller, Omega, Tudor, Grand Seiko, TAG Heuer) salony odpowiadają dokładnie oficjalnym listom W.KRUK: przypisaniu salonów do marek na stronach marek na wkruk.pl (np. `wkruk.pl/1840/zegarki-omega`), stronom „Salony z zegarkami …” (`wkruk.pl/1840/salony/zegarki-luksusowe-…`) i liście salonów Rolex (`wkruk.pl/rolex/kontakt`). Salony pozostałych marek pochodzą z wyszukiwarek salonów na stronach marek (Longines, Tissot, Certina, Rado, Seiko, Frédérique Constant, Oris, Swatch), list autoryzowanych punktów sprzedaży dystrybutorów (Citizen — citizen.pl, Orient — Poljot Euro), komunikatów importera G-Shock (Grupa Zibi) i dostępności modeli w salonach widocznej w sklepie wkruk.pl. Salony Junghansa i Herbelin pochodzą z listy sklepów dystrybutora Mor-wa (mor-wa.pl), Epos — z listy salonów na epos.info.pl, Atlantic — z listy partnerów (atlanticwatches.pl/partnerzy), Aviatora — z listy salonów dystrybutora Poljot (poljot.com.pl), a Vostok-Europe — z wyszukiwarki „Where to buy” producenta (vostok-europe.com). Z tych list wzięto tylko salony, które są w aktualnym katalogu W.KRUK (salon Atlantic w Zawierciu przy ul. Zagłębiowskiej 2 nie zgadza się z katalogiem, więc go pominięto). Timex i Garmin nie mają publicznej listy salonów. Salon przy Placu Trzech Krzyży 18 ma też biżuterię Pomellato, Marco Bicego i Pasquale Bruni (informacja o otwarciu salonu, fashionbiznes.pl, czerwiec 2026). Nazwy, adresy i kody pocztowe salonów pochodzą z katalogu salonów W.KRUK (`wkruk.pl/1840/salony`). Stan na 17 grudnia 2026, więc dostępność warto potwierdzić w salonie. Salon może mieć opcjonalne pole `note` (np. „Strefa po kontroli bezpieczeństwa”). Dla części marek (Raymond Weil, Norqain, Maurice Lacroix, Casio Edifice, Timex, Garmin, marki modowe i większość marek biżuterii) W.KRUK nie publikuje listy salonów, a lokalizatory marek nie wymieniają W.KRUK. Nie są to marki „tylko online” (W.KRUK oznacza tak wyłącznie część biżuterii), ale nie ma ich też w każdym salonie — dostępność widać na żywo przy każdym modelu na wkruk.pl. Karta takiej marki pokazuje więc, jak ją sprawdzić, z przyciskiem do kategorii marki (`wkrukPage`) i do wyszukiwarki salonów W.KRUK, a przy markach premium także kontakt do eksperta W.KRUK.

## Struktura
```
docs/         aplikacja na iPhone'a (PWA): index.html, styles.css, app.js, brands.js, sw.js
windows/      aplikacja na Windows (Electron) + instalator NSIS
WKrukBrands/
  App/        punkt wejścia aplikacji
  Models/     model Brand, kategorie, poziomy marek
  Store/      BrandStore – wyszukiwanie, filtry, sortowanie, ulubione
  Views/      ekran główny, karty, szczegóły marki, motyw
  Data/       brands.json
```
