<p align="center">
  <img src="iMirror/Assets.xcassets/AppIcon.appiconset/icon_256.png" width="128" alt="Ikona iMirror">
</p>

<h1 align="center">iMirror</h1>

<p align="center">Ekran iPhone'a na Macu, którym sterujesz myszą, gładzikiem i klawiaturą. Bez kabla i bez instalowania czegokolwiek na telefonie.</p>

<p align="center"><a href="README.md">English</a> · <strong>Polski</strong></p>

<p align="center">
  <img src="docs/imirror.png" width="820" alt="Okno iMirror z ekranem iPhone'a, panel z górnego paska i lista iPhone'ów">
  <br>
  <em>Na obrazku jest przykładowy ekran.</em>
</p>

<p align="center">
  <a href="https://github.com/mikiniemikolaj/iMirror/releases/latest/download/iMirror.dmg"><strong>Pobierz iMirror</strong></a>
  <br>
  Za darmo, na macOS 14.2 i nowszy.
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
- **Zawsze na wierzchu:** pinezka w pasku nad oknem sprawia, że iMirror zostaje nad innymi aplikacjami, także tymi na pełnym ekranie.
- **Górny pasek:** ikona pokazuje stan połączenia i otwiera iMirror jednym kliknięciem.
- **Aktualizacje:** gdy na GitHubie pojawi się nowa wersja, iMirror sam pokaże to w oknie i kropką na ikonie w górnym pasku. Jedno kliknięcie ją instaluje.
- **Zgłaszanie problemów:** gdy coś nie działa, wybierz **iMirror → Zgłoś problem…** i napisz, co się stało. Jeśli iMirror nagle się zamknie, przy następnym otwarciu sam zaproponuje wysłanie raportu.
- **Przewodnik:** przy pierwszym uruchomieniu prowadzi krok po kroku. Wrócisz do niego w menu **iMirror → Przewodnik**.
- **Po polsku i po angielsku:** iMirror sam wybiera język, a zmienisz go w menu **iMirror → Język**.

## Wymagania

| | macOS 27.3 i nowszy | macOS 14.2–27.2 |
|---|---|---|
| Obraz po kablu, sterowanie, pisanie, zrzuty i nagrania | tak | tak |
| Obraz bez kabla i samodzielne łączenie | tak | nie |

iPhone musi mieć AssistiveTouch z obsługą myszy, czyli iOS 13.4 lub nowszy. Mac może mieć procesor Apple albo Intel, ale macOS 27 działa tylko na procesorach Apple, więc na Macu z Intelem obraz jest tylko po kablu.

Na prawdziwych urządzeniach iMirror był sprawdzany tylko na MacBooku Air z macOS 27.3 i iPhonie 16 Pro z iOS 27.2. Inne modele i starsze systemy powinny działać tak samo, ale nikt tego jeszcze nie potwierdził.

## Instalacja

**[Pobierz iMirror.dmg](https://github.com/mikiniemikolaj/iMirror/releases/latest/download/iMirror.dmg)**, otwórz go i przeciągnij iMirror do folderu Aplikacje.

Aplikacja nie ma płatnego certyfikatu Apple, więc macOS zablokuje pierwsze uruchomienie. Zrób to raz:

1. Otwórz iMirror z folderu Aplikacje i zamknij komunikat, że nie został otwarty. Nie przenoś go do Kosza.
2. Wejdź w **System Settings → Privacy & Security** (Ustawienia systemowe → Prywatność i ochrona) i przewiń na sam dół.
3. Przy iMirror kliknij **Open Anyway** (Otwórz mimo to) i potwierdź.

Nowsze wersje iMirror instaluje potem sam, już bez tych kroków.

Jeśli iMirror w ogóle się nie otwiera, opisz to w [formularzu zgłoszeń](https://docs.google.com/forms/d/e/1FAIpQLSeMpExHRF-gbm-YInRFCDkGMUng2Mb6WXTYOBHf1WoCVi3D0g/viewform).

Żeby usunąć iMirror, zakończ go i przenieś z folderu Aplikacje do Kosza. Na iPhonie wyłącz AssistiveTouch i usuń dwa skróty, jeśli je zrobiłeś.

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
| <kbd>⌥</kbd> <kbd>⌘</kbd> <kbd>T</kbd> | okno zawsze na wierzchu |
| <kbd>⌘</kbd> <kbd>+</kbd> / <kbd>⌘</kbd> <kbd>−</kbd> / <kbd>⌘</kbd> <kbd>0</kbd> | większe okno, mniejsze okno, rzeczywista wielkość |

Pozostałe skróty z <kbd>⌘</kbd>, na przykład kopiowanie i wklejanie, trafiają do iPhone'a.

## Pierwsze uruchomienie

Przewodnik w aplikacji pokaże te same kroki, z nazwami po polsku albo po angielsku:

1. Sparuj iPhone'a z Makiem przez Bluetooth.
2. Na iPhonie włącz **AssistiveTouch** w **Settings → Accessibility → Touch** (Ustawienia → Dostępność → Dotyk).
3. Zezwól iMirror na Bluetooth i nagrywanie ekranu na Macu.
4. Na iPhonie otwórz **Control Center** (Centrum sterowania), stuknij **Screen Mirroring** (Klonowanie ekranu) i wybierz Maca. Jeśli Mac pokaże kod, wpisz go na iPhonie.
5. Kliknij **Znajdź przycisk** i zezwól iMirror na dostęp do sieci lokalnej. Następnym razem włączy obraz sam.
6. Zrób na iPhonie dwa skróty, żeby AssistiveTouch włączał się tylko na czas połączenia. Opis jest niżej.

Te kroki robisz tylko raz. Jeśli pominiesz piąty, Screen Mirroring włączasz na iPhonie za każdym razem. Gdy przestawisz przyciski w Control Center, wybierz w menu **iMirror → Znajdź przycisk Screen Mirroring**. Bez szóstego AssistiveTouch musi być ciągle włączony.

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

Z internetem łączy się tylko w dwóch sprawach:

- **Aktualizacje:** sprawdza na GitHubie, czy jest nowa wersja, i ją pobiera. Robi to przy otwarciu i mniej więcej co 15 minut, gdy działa. Automatyczne sprawdzanie wyłączysz w menu **iMirror → Sprawdzaj aktualizacje automatycznie**.
- **Zgłoszenia:** wysyła zgłoszenie przez Formularze Google, ale dopiero gdy klikniesz **Wyślij**. Trafia ono tylko do autora iMirror.

W zgłoszeniu jest Twój opis, e-mail, jeśli go podasz, i dane techniczne: wersje iMirror i macOS, model Maca, stan połączenia, ostatnie zdarzenia i raport o nagłym zamknięciu. Nie ma w nich obrazu, nazwy ani adresu iPhone'a. Zobaczysz je przed wysłaniem i możesz ich nie dołączać. Ostatnie zdarzenia iMirror zapisuje na Macu w pliku `~/Library/Caches/pl.michal.iMirror/journal.txt`.

## Jak to działa

- **Obraz bez kabla** przychodzi przez AirPlay. Odbiera go macOS, a iMirror przechwytuje systemowe okno przez ScreenCaptureKit i rysuje je w swoim.
- **Niewidoczny ekran** sprawia, że okna Apple nie widać. Gdy iMirror jest otwarty, tworzy na Macu dodatkowy ekran, na którym to okno się otwiera, a przy zamykaniu go usuwa. Na ten czas wyłącza też pełny ekran AirPlay, a potem przywraca Twoje ustawienie. Skrót <kbd>⇧</kbd> <kbd>⌘</kbd> <kbd>3</kbd> zapisuje wtedy także zrzut tego ekranu.
- **Obraz po kablu** daje wbudowane w macOS przechwytywanie ekranu iPhone'a, to samo, z którego korzysta QuickTime Player. iPhone pokazuje wtedy godzinę 9:41.
- **Samodzielne łączenie** działa tak, jak zrobiłby to człowiek: iMirror otwiera na iPhonie Control Center i stuka Screen Mirroring. iOS nie daje aplikacjom innego sposobu.
- **Sieć lokalna** jest potrzebna tylko do sprawdzenia, jakie odbiorniki AirPlay są w pobliżu. iMirror niczego do nich nie wysyła. Bez tej zgody Maca na liście wybierasz sam.
- **Sterowanie** działa przez Bluetooth. Mac przedstawia się iPhone'owi jako mysz i klawiatura, a dotknięcia wykonuje AssistiveTouch.
- **Aktualizacja** pobiera plik DMG z najnowszego wydania na GitHubie. iMirror instaluje go tylko wtedy, gdy plik jest cały i podpisał go ten sam autor. iMirror uruchomiony prosto z pliku DMG otwiera zamiast tego stronę wydania, dlatego najpierw przenieś go do folderu Aplikacje.
- **Wyciszanie** korzysta z Core Audio process taps, czyli wbudowanej w macOS funkcji przechwytywania dźwięku wybranej aplikacji.

iMirror nie korzysta z iPhone Mirroring od Apple i nie zmienia żadnych zabezpieczeń systemu.

## Licencja

iMirror możesz za darmo pobrać i używać. Kod jest tu tylko do wglądu: bez zgody autora nie wolno go kopiować ani wykorzystywać. Szczegóły są w pliku [LICENSE](LICENSE).
