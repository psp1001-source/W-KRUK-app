# W.KRUK Marki — Windows

Aplikacja na komputer z Windows 10/11 (64-bit). To ta sama wyszukiwarka co na iPhonie, otwierana we własnym oknie.

## Instalacja
1. Pobierz plik **`W.KRUK-Marki-Setup.exe`** z tego folderu: na GitHubie kliknij plik, a potem przycisk **Download** („Pobierz plik”, ikona strzałki w dół).
2. Kliknij plik dwukrotnie. Instalacja trwa kilka sekund i nie wymaga uprawnień administratora. Aplikacja uruchomi się sama.
3. Na pulpicie i w menu Start pojawi się skrót **W.KRUK Marki**.

> Instalator nie jest podpisany certyfikatem firmowym, więc Windows może pokazać okno „System Windows ochronił ten komputer”.
> Kliknij **Więcej informacji**, a potem **Uruchom mimo to**.

Aplikacja działa bez internetu. Tylko przycisk „Zobacz ofertę w W.KRUK” otwiera stronę wkruk.pl w przeglądarce.

**Aktualizacje:** od wersji 1.10.0 aplikacja przy każdym uruchomieniu sprawdza w tle na GitHubie (`windows/update.json`), czy jest nowsza wersja. Jeśli jest, pobiera instalator, sprawdza jego rozmiar i sumę SHA-256 i pokazuje krótką informację. Nowa wersja instaluje się sama po cichu po zamknięciu aplikacji, a przy następnym uruchomieniu działa już nowa. Bez internetu aplikacja działa normalnie, tylko bez sprawdzania aktualizacji. Wersje starsze niż 1.10.0 trzeba raz zaktualizować ręcznie, instalując nowy instalator.

**Odinstalowanie:** Ustawienia → Aplikacje → Zainstalowane aplikacje → W.KRUK Marki → Odinstaluj.

## Budowanie instalatora
Wymagania: Node.js 20+ i NSIS (`makensis`). Na Linuksie: `apt install nsis`, na Windows: nsis.sourceforge.io.

```bash
cd windows
npm install
npm run dist        # -> W.KRUK-Marki-Setup.exe
```

Aplikacja wczytuje pliki z folderu `../docs` (wspólne z wersją na iPhone'a), więc zmiany w wyszukiwarce wystarczy zrobić w jednym miejscu, a potem przebudować instalator.

- `main.js`: okno aplikacji (Electron)
- `updater.js`: samoaktualizacja (sprawdza `update.json`, pobiera i weryfikuje instalator, instaluje go z `/S /NORUN` przy zamknięciu)
- `update.json`: najnowsza wersja, SHA-256 i rozmiar instalatora; tworzy go `build.sh`
- `installer/installer.nsi`: instalator (skróty, wpis w „Aplikacjach”, deinstalator)
- `build/icon.ico`: ikona
