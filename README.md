<p align="center">
  <img src="iMirror/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="128" alt="Ikona iMirror">
</p>

<h1 align="center">iMirror</h1>

<p align="center">Ekran iPhone'a na Macu, którym sterujesz myszą, gładzikiem i klawiaturą. Bez kabla i bez instalowania czegokolwiek na telefonie.</p>

<p align="center">
  <img src="docs/imirror.png" width="820" alt="Okno iMirror z ekranem iPhone'a, panel z górnego paska i przewodnik">
  <br>
  <em>Na obrazku jest przykładowy ekran.</em>
</p>

## Co potrafi

- **Obraz bez kabla:** pokazuje ekran iPhone'a w oknie w kształcie telefonu, do 60 klatek na sekundę. Okno obraca się razem z telefonem i płynnie zmienia wielkość.
- **Obraz po kablu:** gdy podłączysz iPhone'a do Maca, iMirror sam przełącza się na kabel, bo wtedy obraz jest najszybszy.
- **Samodzielne łączenie:** po otwarciu iMirror sam włącza Screen Mirroring na odblokowanym iPhonie. Okno Apple nie pojawia się na ekranie, widać tylko iMirror. Gdy w pobliżu jest też telewizor lub inny odbiornik AirPlay, iMirror tylko otwiera listę, a Maca wybierasz na iPhonie sam. Dzięki temu Twój ekran nie trafi na telewizor.
- **Kilka iPhone'ów:** iMirror zapamiętuje Twoje telefony i pokazuje, które są w pobliżu. Listę otworzysz skrótem <kbd>⌘</kbd> <kbd>3</kbd> albo z paska nad oknem, a kliknięcie łączy z wybranym.
- **Kształt Twojego modelu:** okno wygląda jak Twój iPhone, z Dynamic Island, notchem albo przyciskiem początkowym. iMirror rozpoznaje model po rozmiarze ekranu, a możesz go też wybrać w menu telefonu na liście.
- **Sterowanie:** kliknięcie to dotknięcie. Możesz też przytrzymać, przeciągnąć i przewijać gładzikiem albo kółkiem myszy.
- **Pisanie:** klawiatura Maca pisze na iPhonie, także po polsku.
- **Szybkie przyciski:** ekran początkowy, przełącznik aplikacji i blokada.
- **Dźwięk:** iPhone gra przez Maca, a jednym kliknięciem go wyciszysz.
- **Zrzuty i nagrania:** zapisują się w folderze Obrazy/iMirror. Miniaturę od razu przeciągniesz do innej aplikacji.
- **Górny pasek:** ikona pokazuje stan połączenia i otwiera iMirror jednym kliknięciem.
- **Aktualizacje:** gdy na GitHubie pojawi się nowa wersja, iMirror pokaże to w oknie i na górnym pasku. Jedno kliknięcie ją instaluje.
- **Przewodnik:** przy pierwszym uruchomieniu prowadzi krok po kroku. Wrócisz do niego w menu **iMirror → Przewodnik**.

## Wymagania

| | macOS 27.3 i nowszy | macOS 14.2–27.2 |
|---|---|---|
| Obraz po kablu, sterowanie, pisanie, zrzuty i nagrania | tak | tak |
| Obraz bez kabla i samodzielne łączenie | tak | nie |

iPhone musi mieć AssistiveTouch z obsługą myszy, czyli iOS 13.4 lub nowszy. Na prawdziwych urządzeniach iMirror był sprawdzany tylko na MacBooku Air z macOS 27.3 i iPhonie 16 Pro z iOS 27.2.

## Skróty

| Skrót | Co robi |
|---|---|
| <kbd>⌘</kbd> <kbd>1</kbd> | ekran początkowy |
| <kbd>⌘</kbd> <kbd>2</kbd> | przełącznik aplikacji |
| <kbd>⌘</kbd> <kbd>3</kbd> | Twoje iPhone'y |
| <kbd>⌘</kbd> <kbd>L</kbd> | zablokuj ekran |
| <kbd>⌘</kbd> <kbd>S</kbd> | zrzut ekranu |
| <kbd>⌘</kbd> <kbd>R</kbd> | zacznij i zakończ nagrywanie |
| <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>M</kbd> | wycisz dźwięk |
| <kbd>⌘</kbd> <kbd>+</kbd> / <kbd>⌘</kbd> <kbd>−</kbd> / <kbd>⌘</kbd> <kbd>0</kbd> | większe okno, mniejsze okno, rzeczywista wielkość |

Pozostałe skróty z <kbd>⌘</kbd>, na przykład kopiowanie i wklejanie, trafiają do iPhone'a.

## Pierwsze uruchomienie

Przewodnik w aplikacji pokaże te same kroki, z nazwami po polsku albo po angielsku:

1. Sparuj iPhone'a z Makiem przez Bluetooth.
2. Na iPhonie włącz **AssistiveTouch** w **Settings → Accessibility → Touch** (Ustawienia → Dostępność → Dotyk).
3. Zezwól iMirror na Bluetooth i nagrywanie ekranu na Macu.
4. Na iPhonie otwórz **Control Center** (Centrum sterowania), stuknij **Screen Mirroring** (Klonowanie ekranu) i wybierz Maca. Jeśli Mac pokaże kod, wpisz go na iPhonie.
5. Kliknij **Znajdź przycisk**, a następnym razem iMirror włączy obraz sam.
6. Zrób na iPhonie dwa skróty, żeby AssistiveTouch włączał się tylko na czas połączenia. Opis jest niżej.

Te kroki robisz tylko raz. Jeśli pominiesz piąty, Screen Mirroring włączasz na iPhonie za każdym razem. Gdy przestawisz przyciski w Control Center, wybierz w menu iMirror **Okno → Znajdź przycisk Screen Mirroring**. Bez szóstego AssistiveTouch musi być ciągle włączony.

Na liście nie ma Twojego Maca? W ustawieniach Maca, w **AirDrop & Continuity** (AirDrop i Continuity), włącz **AirPlay Receiver** (Odbiornik AirPlay) i wybierz **Anyone on the Same Network** (Każdy w tej samej sieci).

Na macOS starszym niż 27.3 zamiast kroków 4 i 5 podłącz iPhone'a kablem i stuknij na nim **Trust** (Zaufaj).

### Skróty, które włączają i wyłączają AssistiveTouch

Pierwszy skrót włącza AssistiveTouch, gdy iMirror łączy się z iPhone'em:

1. Na iPhonie otwórz **Shortcuts**, stuknij **+** na dole, a potem **Edit** w prawym górnym rogu.
2. Stuknij **Automation**, przewiń do **Connectivity** i wybierz **Bluetooth**.
3. Stuknij **Any Device**, zaznacz tylko swojego Maca i stuknij niebieski ptaszek u góry.
4. W polu **Search** na dole wpisz AssistiveTouch i wybierz **Set AssistiveTouch**. Skrót ma teraz dwie linie: „When … is Connected” i „Turn AssistiveTouch On”.
5. Stuknij strzałkę w lewym górnym rogu.

Drugi skrót wyłącza AssistiveTouch, gdy zamkniesz iMirror. Zrób go tak samo, ale zmień **Connected** na **Disconnected** oraz **On** na **Off**.

Kopia przez **Duplicate** ma wyłączoną automatyzację, dlatego drugi skrót lepiej zrobić od początku.

## Czego iOS nie pozwala zrobić

- Gestów dwoma palcami, na przykład powiększania zdjęć rozsunięciem palców.
- Ukrycia kółka wskaźnika. Rysuje je AssistiveTouch.
- Pokazania klawiatury ekranowej w czasie połączenia. iPhone chowa ją, gdy ma podłączoną klawiaturę.
- Klonowania zgaszonego ekranu. Gdy zablokujesz iPhone'a, obraz może się zatrzymać i czasem trzeba go włączyć jeszcze raz.
- Pokazania filmów z zabezpieczeniem przed kopiowaniem. Zamiast nich widać czarny obraz.

## Prywatność

Obraz i dźwięk z iPhone'a zostają na Macu. iMirror zapisuje tylko te zrzuty i nagrania, które sam zrobisz.

Z internetem łączy się wyłącznie po to, żeby sprawdzić na GitHubie, czy jest nowa wersja, i ją pobrać. Automatyczne sprawdzanie wyłączysz w menu **iMirror → Sprawdzaj aktualizacje automatycznie**.

## Instalacja ze źródeł

Potrzebujesz Xcode 27.

1. Pobierz repozytorium i otwórz `iMirror.xcodeproj`.
2. Uruchom aplikację przez **Product → Run** (<kbd>⌘</kbd> <kbd>R</kbd>).
3. Żeby zainstalować ją na stałe, zbuduj wersję Release i przenieś `iMirror.app` do folderu Aplikacje:

```bash
xcodebuild -project iMirror.xcodeproj -scheme iMirror -configuration Release -derivedDataPath /tmp/imirror-build build
ditto /tmp/imirror-build/Build/Products/Release/iMirror.app /Applications/iMirror.app
```

## Jak to działa

- **Obraz bez kabla** przychodzi przez AirPlay. Odbiera go macOS, a iMirror przechwytuje systemowe okno przez ScreenCaptureKit i rysuje je w swoim.
- **Niewidoczny ekran** sprawia, że okna Apple nie widać. Gdy iMirror jest otwarty, tworzy na Macu dodatkowy ekran, na którym to okno się otwiera, a przy zamykaniu go usuwa. Na ten czas wyłącza też pełny ekran AirPlay, a potem przywraca Twoje ustawienie. Skrót <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>3</kbd> zapisuje wtedy także zrzut tego ekranu.
- **Obraz po kablu** daje wbudowane w macOS przechwytywanie ekranu iPhone'a, to samo, z którego korzysta QuickTime Player. iPhone pokazuje wtedy godzinę 9:41.
- **Samodzielne łączenie** działa tak, jak zrobiłby to człowiek: iMirror otwiera na iPhonie Control Center i stuka Screen Mirroring. iOS nie daje aplikacjom innego sposobu.
- **Sieć lokalna** jest potrzebna tylko do sprawdzenia, jakie odbiorniki AirPlay są w pobliżu. iMirror niczego do nich nie wysyła. Bez tej zgody Maca na liście wybierasz sam.
- **Sterowanie** działa przez Bluetooth. Mac przedstawia się iPhone'owi jako mysz i klawiatura, a dotknięcia wykonuje AssistiveTouch.
- **Aktualizacja** pobiera plik DMG z najnowszego wydania na GitHubie. iMirror instaluje go tylko wtedy, gdy zgadza się suma kontrolna i gdy podpisał go ten sam autor. Kopia zbudowana ze źródeł otwiera zamiast tego stronę wydania.
- **Wyciszanie** korzysta z Core Audio process taps, czyli wbudowanej w macOS funkcji przechwytywania dźwięku wybranej aplikacji.

iMirror nie korzysta z iPhone Mirroring od Apple i nie zmienia żadnych zabezpieczeń systemu.

## Licencja

iMirror możesz za darmo pobrać i używać. Kod jest tu tylko do wglądu: bez zgody autora nie wolno go kopiować ani wykorzystywać. Szczegóły są w pliku [LICENSE](LICENSE).
