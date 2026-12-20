# Flura

**Schreiben ohne Word. Kostenlos, offen, für alle.**

Flura ist ein kostenloses Schreibprogramm für den Mac. Links schreibst du reinen Text, rechts siehst du sofort das fertige PDF. Gespeichert wird eine einfache Textdatei (`.typ`), die jeder Mensch, jede Versionsverwaltung und jede KI lesen kann. Das Aussehen steckt in der Vorlage, nicht in hundert Formatierungs-Klicks.

Unter der Haube arbeitet [Typst](https://github.com/typst/typst), ein freies Satzprogramm. Flura bringt Typst mit, du musst nichts extra installieren.

Flura ist ein Projekt von [Flurakio](https://flurakio.de): Programme, mit KI entwickelt, kostenlos für alle, Code offen.

## Herunterladen

Die neueste Version gibt es unter **Releases** auf dieser Seite: Datei `Flura.dmg`.

1. `Flura.dmg` öffnen und Flura in den Ordner „Programme“ ziehen.
2. **Erster Start:** Flura ist nicht bei Apple beglaubigt (das kostet eine Jahresgebühr, Flura soll kostenlos bleiben). macOS fragt deshalb beim ersten Öffnen nach. So geht es:
   - Flura einmal öffnen, die Meldung mit „Fertig“ schließen.
   - Systemeinstellungen → Datenschutz & Sicherheit → ganz unten bei Flura „Dennoch öffnen“ klicken.
   - Danach startet Flura ganz normal.

Voraussetzung: macOS 13 (Ventura) oder neuer, Apple Silicon oder Intel.

## Was Flura kann (Version 0.1)

- Typst-Text schreiben, PDF-Vorschau aktualisiert sich beim Tippen
- Vorlagen: Willkommen, Brief, Bericht, Handout, Leeres Blatt
- Fehler von Typst erscheinen unten in der Vorschau, mit Zeilennummer
- Speichern, Öffnen, Zuletzt benutzt, automatisches Sichern (macOS-Standard)
- Fertiges PDF speichern

## Selbst bauen (für Entwickler)

Benötigt: Xcode (kostenlos im Mac App Store).

```bash
./scripts/fetch_typst.sh   # lädt Typst von github.com/typst/typst und prüft die Prüfsummen
./scripts/build_app.sh     # baut build/Flura.app
./scripts/build_dmg.sh     # packt build/Flura.dmg für den Download
```

Wie der Code aufgebaut ist: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Mitmachen

Fehler gefunden oder eine Idee? Bitte unter **Issues** melden. Verbesserungen am Code gerne als Pull Request.

## Lizenz

Flura steht unter der [MIT-Lizenz](LICENSE): Du darfst es kostenlos nutzen, ändern und weitergeben. Typst steht unter der Apache-2.0-Lizenz, siehe [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

---

## English

Flura is a free, open source writing app for macOS. Write plain text on the left, see the finished PDF on the right. Documents are plain Typst files (`.typ`) that humans, Git and AI can read. Flura bundles the [Typst](https://github.com/typst/typst) compiler. Download `Flura.dmg` from **Releases**. The app is ad-hoc signed, not notarized: on first launch open System Settings → Privacy & Security → "Open Anyway". Build from source with the three scripts above. MIT licensed.
