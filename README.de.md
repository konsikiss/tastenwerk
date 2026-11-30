# Tastenwerk

[English](README.md) · Deutsch

Tastenwerk ist eine macOS-Menüleisten-App für globale Tastenkürzel. Damit kannst du die Lautstärke der Spotify-Desktop-App verändern oder ein anderes Kürzel an die aktive App senden.

## Download

Lade die App-ZIP unter [GitHub Releases](https://github.com/konsikiss/tastenwerk/releases/latest) herunter. Entpacke sie, verschiebe `Tastenwerk.app` in **Programme** und starte die App dort. Beende eine ältere laufende Version, bevor du sie ersetzt.

Die Universal-ZIP enthält Builds für Apple Silicon und Intel und benötigt macOS 13 oder neuer.

Die ZIP enthält eine Ad-hoc-signierte App ohne Apple-Notarisierung. Wenn macOS den Erststart blockiert, findest du bei Apple Hinweise zur Freigabe einer einzelnen App unter **Datenschutz & Sicherheit**. [Apple Support](https://support.apple.com/de-de/102445)

Tastenwerk zeigt Deutsch oder Englisch an. In **Systemeinstellungen → Allgemein → Sprache & Region → Programme** kannst du die Sprache für Tastenwerk einstellen.

## Lokal bauen

Du brauchst macOS 13 oder neuer und die Xcode Command Line Tools. Falls die Werkzeuge fehlen, installiere sie mit `xcode-select --install`.

```sh
git clone https://github.com/konsikiss/tastenwerk.git
cd tastenwerk
build_dir="$(mktemp -d /private/tmp/tastenwerk-build.XXXXXXXX)"
bash build.sh "$build_dir"
open "$build_dir"
```

Verschiebe `Tastenwerk.app` aus dem geöffneten Ordner in **Programme** und starte sie dort. Der Build verwendet eine lokale Ad-hoc-Signatur und funktioniert ohne Apple Developer-Konto. Der lokale Build wurde auf Apple Silicon geprüft.

## Tastenkürzel einrichten

1. Klicke auf das Tastatur-Symbol in der Menüleiste und wähle **Belegungen öffnen**.
2. Klicke auf **Neue Belegung**, nimm ein Kürzel auf und wähle die Aktion. Als Auslöser eignen sich Funktionstasten oder Kombinationen mit Control, Option oder Command.
3. Wähle bei Spotify-Aktionen die gewünschte Schrittweite. Öffne die Spotify-Desktop-App, bevor du das Kürzel verwendest.

Bei einer leeren Liste legt **Spotify-Beispiel hinzufügen** zwei bearbeitbare Belegungen an. Unter **Einstellungen … → Beim Anmelden starten** kannst du den Start nach der macOS-Anmeldung einschalten.

## Berechtigungen und Daten

Für Spotify-Aktionen fragt macOS beim ersten Einsatz nach der Freigabe unter **Automation**. Die Aktion **Tastenkürzel senden** benötigt Zugriff unter **Bedienungshilfen**. Deine Belegungen werden lokal gespeichert. Die App verwendet kein Konto und sendet keine Telemetrie.

## Lizenz

Tastenwerk ist ein unabhängiges Projekt und steht unter der [MIT-Lizenz](LICENSE). Die Software wird ohne Gewährleistung bereitgestellt, soweit das anwendbare Recht dies zulässt. Zwingende gesetzliche Haftungsregeln gelten.
