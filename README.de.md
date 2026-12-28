<div align="center">

<img src="docs/images/banner-de.png" alt="KWin Manager – intelligentes Einrasten und automatisches Anordnen für KDE Plasma 6" width="100%">

[English](README.md) · **Deutsch**

[![Lizenz: GPL-3.0-or-later](https://img.shields.io/badge/Lizenz-GPL--3.0--or--later-blue)](LICENSE)
![KDE Plasma 6](https://img.shields.io/badge/KDE%20Plasma-6-1d99f3?logo=kde&logoColor=white)
![Wayland & X11](https://img.shields.io/badge/Wayland%20%26%20X11-unterst%C3%BCtzt-2e9e5b)
![Version](https://img.shields.io/badge/Version-2.6.0-informational)

</div>

KWin Manager ist ein KWin-Skript, das Fenster unter KDE Plasma 6 anordnet. Zieh ein Fenster
an den oberen Bildschirmrand und lass es auf ein Feld fallen – oder lass jedes Fenster
seinen Platz selbst finden. `Strg`+`Alt`+`A` wechselt zwischen den beiden Modi. Es läuft
direkt in KWin: kein zusätzliches Programm, kein Hintergrunddienst, nichts zu kompilieren.

<img src="docs/images/features-de.png" alt="Die zwei Modi und sieben Funktionen von KWin Manager" width="100%">

## Funktionen

| | |
|---|---|
| **Snap-Leiste** | Zieh ein Fenster an den oberen Rand. Eine Leiste mit deinen Layouts fährt herunter – lass das Fenster auf ein Feld fallen. |
| **Bildschirmkanten** | Drück ein Fenster an eine Kante oder Ecke für eine Hälfte oder ein Viertel. Halte es dort, und es wächst bis zum nächsten Fenster. |
| **Fensterauswahl** | Nach dem Einrasten zeigt der freie Platz deine anderen Fenster. Klick eins an, um den Platz zu füllen. |
| **Anordnen** | Jedes Fenster bekommt seinen Platz: Haupt und Stapel, Spalten, Zeilen, Raster, Spirale, Dwindle – oder deine eigenen Layouts. |
| **Fenster-Magnet** | Fenster haften aneinander und am Bildschirm. Fenster, die sich berühren, ändern ihre Größe gemeinsam – ganz synchron. |
| **Fenster tauschen** | Zieh ein Fenster auf ein anderes, und sie tauschen die Plätze – mit der Maus oder mit `Strg`+`Alt`+`Umschalt`+Pfeil. |
| **Tastenkürzel** | Hälften, Viertel, Drittel, Mitte, Maximieren und jede Aktion des Anordnens auf der Tastatur. |

Jede Funktion lässt sich einzeln ein- und ausschalten. Jede Einstellungsseite hat eine Live-Vorschau.

<img src="docs/images/screens/de-light/overview.png" alt="Einstellungseditor – Übersicht" width="100%">

## Voraussetzungen

- KDE Plasma 6 (KWin 6), Wayland oder X11
- Sonst nichts

## Installation

**Aus dem KDE Store** – *Systemeinstellungen* → *Fensterverwaltung* → *KWin-Skripte* →
**Neue holen …** → nach **KWin Manager** suchen → **Installieren**. Haken setzen und
**Anwenden** klicken.

**Aus einer Datei** – `kwinmanager-2.6.0.kwinscript` von der
[Releases](https://github.com/SeaQSoft/KWin-Manager/releases)-Seite laden, dann
*KWin-Skripte* → **Aus Datei installieren …**. Haken bei **KWin Manager** setzen und
**Anwenden** klicken.

**Im Terminal**

```bash
kpackagetool6 --type KWin/Script --install kwinmanager-2.6.0.kwinscript   # erstes Mal
kpackagetool6 --type KWin/Script --upgrade kwinmanager-2.6.0.kwinscript   # Update
```

Danach in *KWin-Skripte* den Haken bei **KWin Manager** setzen und **Anwenden** klicken.

**Nach einem Update einmal ab- und wieder anmelden.** KWin behält ein geladenes Skript im Speicher.

**Du kommst von KSnapUnity?** KWin Manager ist der Nachfolger mit neuer Kennung. Installiere
es wie ein neues Skript: Beim ersten Start übernimmt es deine Einstellungen, Layouts und
Tasten und schaltet KSnapUnity aus. Danach kannst du KSnapUnity entfernen.

### Optional: KWin Manager Glide

Ein kleiner KWin-Effekt, mit dem Fenster beim Einrasten, Tauschen und Anordnen weich gleiten
und ihre Größe ändern. Ohne ihn gleiten Anordnen und Tauschen trotzdem; beim Einrasten springen
die Fenster.

**Aus dem KDE Store** – *Systemeinstellungen* → *Arbeitsflächen-Effekte* → **Neue holen …** →
nach **KWin Manager Glide** suchen → **Installieren**. Der Knopf **Glide installieren** im
Einstellungseditor (*Allgemein* → *Bewegung*) öffnet die [Store-Seite](https://store.kde.org/p/2385323).

**Im Terminal**

```bash
kpackagetool6 --type KWin/Effect --install kwinmanager-glide-2.6.0.tar.gz
```

Dann im Einstellungseditor → *Allgemein* → *Bewegung* auf **Effekt einschalten** klicken.

## Erste Schritte

1. Einstellungen öffnen: *KWin-Skripte* → Zahnrad neben *KWin Manager* →
   **Einstellungseditor öffnen** → **OK**.
2. Ein beliebiges Fenster an der Titelleiste an den oberen Rand ziehen und auf ein Feld fallen lassen.
3. `Strg`+`Alt`+`A` drücken, um zum Anordnen zu wechseln – und noch einmal, um zurückzuwechseln.

Das [Benutzerhandbuch](docs/user-guide.de.md) erklärt jede Seite und jede Einstellung.

## Tastenkürzel

| Tasten | Aktion |
|---|---|
| `Strg`+`Alt`+`A` | Modus wechseln (Einrasten ⇄ Anordnen) |
| `Strg`+`Alt`+`←` `→` `↑` `↓` | Linke, rechte, obere, untere Hälfte |
| `Strg`+`Alt`+`U` `I` `J` `K` | Viertel oben links, oben rechts, unten links, unten rechts |
| `Strg`+`Alt`+`D` `F` `G` | Linkes, mittleres, rechtes Drittel |
| `Strg`+`Alt`+`E` `Y` | Linke, rechte zwei Drittel |
| `Strg`+`Alt`+`Eingabe` | Maximieren oder wiederherstellen |
| `Strg`+`Alt`+`C` | Fenster zentrieren |
| `Strg`+`Alt`+`-` | Größe vor dem Einrasten wiederherstellen |
| `Strg`+`Alt`+`Umschalt`+Pfeil | Mit dem Nachbarfenster tauschen |
| `Strg`+`Alt`+`N` | Nächstes Layout beim Anordnen |
| `Strg`+`Alt`+`M` | Zum Hauptfenster machen |
| `Strg`+`Alt`+`O` | Fenster schweben lassen (aus dem Anordnen nehmen) |
| `Strg`+`Alt`+`.` `,` | Hauptbereich größer, kleiner |
| `Strg`+`Alt`+`]` `[` | Ein Hauptfenster mehr, weniger |

Alle Tasten lassen sich auf der Seite *Tastenkürzel* des Einstellungseditors ändern. Tasten,
die schon ein anderes Programm nutzt, werden nie ohne Nachfrage übernommen.

## Dokumentation

- [Benutzerhandbuch](docs/user-guide.de.md) – alle Funktionen und Einstellungen, Hilfe bei Problemen
- [Changelog](CHANGELOG.md) (Englisch)
- [Architektur](ARCHITECTURE.md) (Englisch) – wie der Code aufgebaut ist

## Übersetzungen

Die Oberfläche folgt der Systemsprache und ist in 62 Sprachen verfügbar. Jede Sprache ist
eine einfache Textdatei in [`i18n/`](i18n) mit einer Zeile pro Text, in der Reihenfolge von
`i18n/master.txt`. Verbesserungen sind willkommen:

```bash
python3 i18n/check.py     # Zeilenzahl und Platzhalter prüfen
python3 i18n/build.py     # Sprachdateien des Pakets neu erzeugen
```

## Aus dem Quellcode bauen

```bash
git clone https://github.com/SeaQSoft/KWin-Manager.git
cd KWin-Manager
bash build.sh             # → dist/kwinmanager-<version>.kwinscript und das Glide-Paket
bash install.sh           # auf diesem Rechner installieren oder aktualisieren
bash tests/run.sh         # Tests und Code-Prüfungen (braucht PySide6)
```

## Fehler melden

Öffne ein [Issue](https://github.com/SeaQSoft/KWin-Manager/issues) und füge das Protokoll bei:

```bash
journalctl --user -b | grep "KWin Manager" | tail -n 30
```

## Unterstützen

Wenn dir KWin Manager hilft, kannst du die Entwicklung unterstützen:
[PayPal](https://paypal.me/SeaQSoft) · [Buy me a coffee](https://buymeacoffee.com/seaq)

## Lizenz

Copyright © 2026 SeaQ. KWin Manager ist freie Software unter der
[GNU General Public License v3.0 oder später](LICENSE).
Nicht mit KDE verbunden.
