# KWin Manager – Benutzerhandbuch

[English](user-guide.md) · **Deutsch**

Version 2.6.0. Dieses Handbuch erklärt jede Funktion und jede Einstellung von KWin Manager.
Zur Installation siehe die [README](../README.de.md#installation).

- [Einstellungen öffnen](#einstellungen-öffnen)
- [Modi](#modi)
- [Snap-Leiste](#snap-leiste)
- [Bildschirmkanten](#bildschirmkanten)
- [Fensterauswahl](#fensterauswahl)
- [Anordnen](#anordnen)
- [Fenster-Magnet](#fenster-magnet)
- [Fenster tauschen](#fenster-tauschen)
- [Tastenkürzel](#tastenkürzel)
- [Layouts](#layouts)
- [Allgemein](#allgemein)
- [Hilfe bei Problemen](#hilfe-bei-problemen)
- [Deinstallieren](#deinstallieren)

## Einstellungen öffnen

*Systemeinstellungen* → *Fensterverwaltung* → *KWin-Skripte* → Zahnrad neben
*KWin Manager*. Es öffnen sich die Schnelleinstellungen: Dort schaltest du den Modus und jede
Funktion ein oder aus. Setz den Haken bei **Einstellungseditor öffnen** und klick auf **OK**,
um den vollständigen Einstellungseditor zu öffnen.

Der Editor hat eine Seitenleiste mit allen Seiten und ein Feld **Suchen**: Tipp einen Teil
des Namens einer Einstellung oder eine Taste wie `Strg+Alt+N` ein und wähl ein Ergebnis,
um direkt dorthin zu springen.

Auf jeder Funktionsseite gilt:

- der Schalter oben schaltet die Funktion ein oder aus;
- eine geänderte Einstellung bekommt einen kleinen Zurücksetzen-Knopf für ihren Standardwert;
- **Standardwerte** setzt die ganze Seite zurück, **Rückgängig** holt deine Werte zurück;
- **Erweitert** öffnet die Einstellungen, die du selten brauchst.

Änderungen gelten sofort. Einen Knopf *Anwenden* gibt es nicht.

## Modi

<img src="images/screens/de-light/overview.png" alt="Seite Übersicht" width="100%">

Einrasten von Hand und automatisches Anordnen kämen sich in die Quere. Deshalb laufen sie
bei KWin Manager als zwei Modi.

| Modus | Idee | Funktionen |
|---|---|---|
| **Einrasten** | Du platzierst die Fenster. Sie rasten an ihrem Platz ein. | Snap-Leiste, Bildschirmkanten, Fensterauswahl |
| **Anordnen** | Fenster ordnen sich selbst an. | Anordnen |
| Beide Modi | | Fenster-Magnet, Fenster tauschen, Tastenkürzel |

Wechseln kannst du mit `Strg`+`Alt`+`A`, mit den Modus-Karten auf der Seite *Übersicht*
oder mit dem Schalter unten in der Seitenleiste. Eine Funktion des anderen Modus zeigt in
der Seitenleiste **Pausiert**.

Beide Modi gibt es nur, wenn *Anordnen* und mindestens eine Funktion zum Einrasten
eingeschaltet sind. Sonst läuft nur der eingeschaltete Modus, und die Modus-Taste tut nichts.

## Snap-Leiste

<img src="images/screens/de-light/snapbar.png" alt="Seite Snap-Leiste" width="100%">

Zieh ein Fenster an der Titelleiste an den oberen Rand. Eine Leiste mit deinen Layouts fährt
herunter. Lass das Fenster auf ein Feld fallen, und es füllt genau diesen Bereich – mit den
Abständen von *Allgemein*. Ziehst du es wieder weg, bekommt es seine alte Größe zurück.
**Auf dem Bildschirm testen** zeigt die Leiste ohne Ziehen.

| Einstellung | Wirkung |
|---|---|
| Stil | System-, helle oder dunkle Farben |
| Akzentfarbe des Systems nutzen | Feldfarbe von Plasma; ausschalten, um selbst eine Akzentfarbe zu wählen |
| Größe | Größe der Leiste |
| Namen zeigen | Namen von Layouts und Feldern in der Leiste |
| Layouts | Welche Layouts die Leiste zeigt und in welcher Reihenfolge – siehe [Layouts](#layouts) |
| Zeigen, wo das Fenster landet | Vorschau des Feldes unter dem Zeiger |
| Zuerst ein kleiner Griff | Erst erscheint ein kleiner Griff; die Leiste öffnet sich, wenn du näher kommst |
| Abstand für den Griff | Wo der Griff erscheint |

**Erweitert:** Form (Layout-Breite, Layouts pro Reihe, Eckenradius, Deckkraft), Öffnen
(Abstand von oben, aktive Breite des oberen Rands, Verzögerung), Schließen (Abstand,
Verzögerung) und Animation (Bewegungskurve, Überblenden, Gleitweg, Dauer beim Öffnen und
Schließen).

## Bildschirmkanten

<img src="images/screens/de-light/edges.png" alt="Seite Bildschirmkanten" width="100%">

Drück ein Fenster an eine Kante oder Ecke: oben zum Maximieren, links und rechts für
Hälften, unten für die untere Hälfte, Ecken für Viertel.

| Einstellung | Wirkung |
|---|---|
| Um Fenster herum einpassen | Liegt unten ein Fenster, gibt die obere Kante die obere Hälfte statt zu maximieren. Hälften und Viertel lassen eingerastete Fenster frei. |
| Halten zum Vergrößern | Bleibt das Fenster einen Moment länger an der Kante, wächst es bis zum nächsten Fenster. Die Vorschau zeigt es. |
| Haltezeit | Wie lange du halten musst |
| Zeigen, wo das Fenster landet | Vorschau des Zielbereichs |
| KDE-Bildschirmkanten pausieren | Pausiert Plasmas eigenes Kanten-Einrasten, solange KWin Manager läuft – gegen doppelte Reaktionen. Deine KDE-Einstellungen bleiben unverändert. |

**Erweitert:** Kantenabstand, Kantenverzögerung und Eckengröße.

## Fensterauswahl

<img src="images/screens/de-light/picker.png" alt="Seite Fensterauswahl" width="100%">

Nach dem Einrasten zeigt der freie Platz deine anderen Fenster vom selben Bildschirm und
derselben Arbeitsfläche.

- **Klick** auf ein Fenster: Es füllt den freien Platz.
- **Zieh** es in den oberen oder unteren Teil (bei breitem Platz links oder rechts): Es füllt
  diese Hälfte, bis hinunter zu einem Achtel des Bildschirms.
- Ein letztes Fenster füllt den Rest von selbst; bei mehreren erscheint die Auswahl erneut.
- Pfeiltasten wählen, `Eingabe` setzt ein, `Esc` schließt. Das **X** auf einer Karte schließt
  das Fenster ganz normal. Ein Klick auf eine freie Stelle schließt die Auswahl.

| Einstellung | Wirkung |
|---|---|
| Auch nach Tastenkürzeln zeigen | Auch wenn ein Fenster mit einem Tastenkürzel einrastet |
| Auch nach dem Maximieren zeigen | Die Auswahl nimmt eine Hälfte ein. Wählst du dort ein Fenster, kommt das maximierte in die andere Hälfte. |
| Seite | Welche Hälfte die Auswahl nach dem Maximieren nimmt: rechts, links oder unten |

## Anordnen

<img src="images/screens/de-light/tiling.png" alt="Seite Anordnen" width="100%">

Jedes Fenster bekommt automatisch seinen Platz. Neue Fenster reihen sich ein, geschlossene
oder minimierte machen Platz. Dialoge schweben immer.

| Einstellung | Wirkung |
|---|---|
| Layout | Haupt und Stapel, Haupt in der Mitte, Spalten, Zeilen, Raster, Spirale, Dwindle, Eins nach dem anderen |
| Deine Layouts | Layouts aus dem Layout-Editor. Fenster 1 bekommt Feld 1 und so weiter; weitere Fenster teilen sich das letzte Feld. |
| Hauptgröße | Breite des Hauptbereichs; ändert sich auch, wenn du das Hauptfenster von Hand größer ziehst |
| Hauptfenster-Anzahl | Anzahl der Hauptfenster (bei *Haupt und Stapel*) |
| Hauptseite | Hauptbereich links oder rechts |
| Neue Fenster | Hinten anstellen, den Hauptplatz nehmen oder neben das aktive Fenster |
| Immer schwebend | Programme, die nie angeordnet werden. **Geöffnetes Programm hinzufügen** wählt eins aus. |

Ziehst du ein Fenster von Hand aus dem Anordnen heraus, fragt KWin Manager: nur dieses Mal
oder immer für dieses Programm. Maximierst du ein angeordnetes Fenster, pausiert das
Anordnen für dieses Fenster; wiederhergestellt kehrt es an seinen Platz zurück.

**Erweitert:**

- **Layout nach Anzahl der Fenster** – wechselt das Layout selbst, z. B. zwei Fenster
  nebeneinander, ab drei Haupt und Stapel, ab fünf ein Raster.
- **Einzelnes Fenster** – eine Breite unter 100 % hält ein einzelnes Fenster mittig (gut auf
  breiten Bildschirmen); *Kein Außenabstand* lässt es den ganzen Bildschirm nutzen.
- **KWins eigene Kacheln verwenden (experimentell)** – standardmäßig aus.

## Fenster-Magnet

<img src="images/screens/de-light/magnet.png" alt="Seite Fenster-Magnet" width="100%">

Fenster haften aneinander und an den Bildschirmkanten, auch bei schnellen Bewegungen.

| Einstellung | Wirkung |
|---|---|
| Anderen Fenstern | An anderen Fenstern haften |
| Fensterabstand halten | Den Abstand von *Allgemein* zwischen ihnen halten |
| Bildschirmkanten | An den Bildschirmkanten haften |
| Ecken | Aus: Ein Fenster haftet immer nur an einer Kante und wird nie in eine Ecke gezogen |
| Auch beim Ändern der Größe | Kanten haften auch beim Größerziehen |
| Einrastabstand | Wie nah eine Kante kommen muss, um zu haften |
| Widerstand gegen Überdecken | Hält ein Fenster an, bevor es ein anderes überdeckt |

**Gemeinsame Größenänderung** funktioniert auch bei ausgeschaltetem Magnet:

| Einstellung | Wirkung |
|---|---|
| Berührende Fenster gemeinsam in der Größe ändern | Fenster, die das gezogene berühren, verschieben ihre gemeinsame Kante mit – nichts überlappt, keine Lücke entsteht |
| Vollständig synchron | KWin bewegt die berührenden Fenster selbst, im selben Bild. Gilt für eingerastete Fenster, wenn der Außenabstand halb so groß wie der Fensterabstand ist; sonst folgen die Nachbarn wie bisher. |
| Kanten bündig halten | Übereinanderliegende Fenster halten ihre linken und rechten Kanten zusammen, nebeneinanderliegende ihre oberen und unteren |
| Schütteln zum Lösen | Maus schütteln, um nur ein Fenster in der Größe zu ändern |
| Andere Fenster ausblenden | Fenster, die nicht mitgehen, werden beim Größerziehen durchsichtig |
| KDE-Fenstereinrasten pausieren | Pausiert Plasmas eigene Einrastzonen, solange der Magnet an ist. Deine KDE-Einstellungen bleiben unverändert. |

## Fenster tauschen

<img src="images/screens/de-light/swap.png" alt="Seite Fenster tauschen" width="100%">

Zieh ein Fenster auf ein anderes, und sie tauschen die Plätze – in beiden Modi gleich. Oder
drück `Strg`+`Alt`+`Umschalt`+Pfeil, um mit dem Nachbarn in dieser Richtung zu tauschen.

| Einstellung | Wirkung |
|---|---|
| Zum Tauschen ziehen | Tauschen, indem du ein Fenster auf ein anderes ziehst |
| Das andere Fenster hervorheben | Vorschau des Tauschziels beim Ziehen |
| Animation | Für alle Funktionen gemeinsam – siehe [Allgemein](#allgemein) |
| Eigene Überdeckung | Nur im Modus Einrasten: eigener Wert, wie viel vom anderen Fenster bedeckt sein muss |
| Nötige Überdeckung | Dieser Wert |
| Halten zum Drüberlegen | Modus Einrasten: Hältst du ein Fenster einen Moment über einem anderen, wird es darübergelegt statt getauscht |
| Haltezeit | Wie lange du halten musst; lässt du schneller los, tauschen die Fenster |

## Tastenkürzel

<img src="images/screens/de-light/shortcuts.png" alt="Seite Tastenkürzel" width="100%">

Alle Aktionen sind normale globale KDE-Kürzel, in Reitern gruppiert: *Einrasten*, *Fenster*,
*Anordnen* und *Funktionen*. Klick auf eine Taste, um sie zu ändern.

- **Tastenschema** setzt die Tasten aller Aktionen auf einmal: `Strg`+`Alt` (Standard),
  `Meta`+`Strg`+`Alt`, `Meta`+`Umschalt` oder `Strg`+`Alt` mit dem Ziffernblock.
- **Alle Tasten zurücksetzen** gibt jeder Aktion wieder die Taste des gewählten Schemas.
- **Bereits belegte Tasten:** Eine Taste, die ein anderes Programm nutzt, wird nicht
  genommen. Die Liste zeigt die Konflikte; **Übernehmen** nimmt eine einzelne Taste,
  **Alle übernehmen** alle, **Behalten** lässt alles, wie es ist.

Die Standardtasten stehen in der [README](../README.de.md#tastenkürzel). Aktionen ohne
Standardtaste (Funktionen ein/aus, Fenster einen Platz weiter oder zurück) können hier eine
bekommen.

## Layouts

<img src="images/screens/de-light/layouts.png" alt="Seite Layouts" width="100%">

Die Layouts der Snap-Leiste – auch zum Anordnen nutzbar.

- Zieh die Karten, um ihre Reihenfolge zu ändern. **In Leiste** zeigt oder versteckt ein
  Layout in der Snap-Leiste.
- **Neues Layout** oder ein Doppelklick auf eine Karte öffnet den Layout-Editor: Klick auf
  ein Feld wählt es aus, Doppelklick teilt es, die Teiler lassen sich ziehen. *Teiler
  einrasten* hält sie bei ¼, ⅓, ½ und so weiter; *Vorlage laden …* startet mit einem
  vorhandenen Layout.
- Eine Karte lässt sich auch bearbeiten, duplizieren oder löschen.
- **Standard-Layouts wiederherstellen** holt die sechs ursprünglichen Layouts zurück.

## Allgemein

<img src="images/screens/de-light/general.png" alt="Seite Allgemein" width="100%">

Einstellungen, die alle Funktionen teilen.

| Einstellung | Wirkung |
|---|---|
| Zwischen Fenstern | Abstand zwischen eingerasteten und angeordneten Fenstern |
| Zum Bildschirmrand | Abstand zum Bildschirmrand |
| Größe beim Wegziehen wiederherstellen | Ein eingerastetes Fenster bekommt beim Wegziehen seine alte Größe zurück |
| Vorschauen in Akzentfarbe | Aus: neutraler Vorschaurahmen |
| Fenster animieren | Fenster gleiten und ändern ihre Größe weich, wenn sie einrasten, tauschen oder angeordnet werden |
| Dauer | Länge der Animation |
| Kurve | Wie sich Fenster bewegen: gleitend, zügig, federnd, dynamisch (schneller Start, langes Auslaufen), weich oder linear |

**Erweitert – Ausgenommene Programme:** Fensterklassen, die KWin Manager Glide nie animiert,
durch Kommas getrennt. Standard: `krunner,yakuake`.

**KWin Manager Glide** ist ein eigenes Effekt-Paket (siehe die
[README](../README.de.md#optional-kwin-manager-glide)). Diese Seite zeigt, ob es installiert
und eingeschaltet ist. Solange es fehlt, öffnet **Glide installieren** seine Seite im KDE Store.
**Effekt einschalten** schaltet es ein. Springt Plasmas eigener
Maximieren-Effekt, übergibt **Maximieren mit Glide animieren** das Maximieren an Glide.
Es ändert sich nichts, bevor du einen dieser Knöpfe klickst.

## Hilfe bei Problemen

**Die Snap-Leiste erscheint nicht.**
Prüf, ob KWin Manager in *KWin-Skripte* angehakt ist, ob du im Modus Einrasten bist und ob
die *Snap-Leiste* an ist. Zieh ein normales, in der Größe veränderbares Fenster an der
Titelleiste.

**Die Modus-Taste tut nichts.**
Beide Modi brauchen *Anordnen* und mindestens eine eingeschaltete Funktion zum Einrasten.

**Das Anordnen verschiebt ein Fenster, das bleiben soll, wo es ist.**
Drück `Strg`+`Alt`+`O`, oder füg das Programm unter *Anordnen* → *Immer schwebend* hinzu.

**Beim Ziehen an eine Kante passieren zwei Dinge.**
Plasmas eigenes Kanten-Einrasten oder seine Einrastzonen reagieren mit. Lass
*KDE-Bildschirmkanten pausieren* und *KDE-Fenstereinrasten pausieren* eingeschaltet – beide
sind standardmäßig an.

**Ein Tastenkürzel funktioniert nicht.**
Vielleicht nutzt ein anderes Programm die Taste. Öffne *Tastenkürzel* und sieh unter
*Bereits belegte Tasten* nach.

**Fenster gleiten beim Einrasten nicht.**
Installiere KWin Manager Glide und schalte es unter *Allgemein* → *Bewegung* ein.

**Ich habe aktualisiert, aber die alte Version läuft noch.**
Einmal ab- und wieder anmelden. Die Version steht auf der Seite *Über*.

**Wie melde ich einen Fehler?**
Öffne ein Issue und füge das Protokoll bei:

```bash
journalctl --user -b | grep "KWin Manager" | tail -n 30
```

Für mehr Details trag mit einem Texteditor `debugLog=true` unter `[%General]` in
`~/.config/kwinmanager.ini` ein, melde dich ab und wieder an und wiederhole, was schiefging.

## Deinstallieren

```bash
kpackagetool6 --type KWin/Script --remove kwinmanager
kpackagetool6 --type KWin/Effect --remove kwinmanager_glide   # falls installiert
rm ~/.config/kwinmanager.ini                                # optional: Einstellungen und Layouts
```

Oder das Skript in *KWin-Skripte* abhaken und entfernen. Danach einmal ab- und wieder anmelden.
