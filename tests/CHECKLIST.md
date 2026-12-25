# F1 – Gesamttest (echtes KWin)

Version: ______  Datum: ______  Wayland / X11: ______  Monitore: ______

Bei Fehlern die Nummer notieren und mitschicken:
`journalctl --user -b --no-pager | grep 'KWin Manager' | tail -60`
(mehr Details: `debugLog=true` in `~/.config/kwinmanager.ini`, dann ab- und anmelden)

## A  Start
- [ ] A1  Nach dem Anmelden läuft das Skript (Strg+Alt+A zeigt die Modus-Anzeige)
- [ ] A2  Journal ohne rote Fehler nach dem Start

## U  Umzug von KSnapUnity 2.4.5
- [ ] U1  Vorher notieren: ein eigenes Layout, eine geänderte Einstellung, zwei Tasten auf einer Aktion, eine gelöschte Taste
- [ ] U2  Nach der Installation ist KSnapUnity aus, nur KWin Manager läuft
- [ ] U3  Layout, Einstellung, beide Tasten sind da, die gelöschte Taste bleibt gelöscht
- [ ] U4  Schnellmenü (Zahnrad) zeigt die alten Werte
- [ ] U5  Der Hinweis im Menü steht auf „Allgemein“ und ist beim zweiten Öffnen weg
- [ ] U6  Meta+Pfeil und andere KDE-Tasten gehören weiter KDE
- [ ] U7  `install.sh` hat das alte Paket entfernt

## B  Snap-Leiste (Modus 1)
- [ ] B1  Fenster nach oben ziehen → Griff erscheint, weiter oben öffnet die Leiste
- [ ] B2  Zone unter der Maus leuchtet genau dort, wo die Maus ist → loslassen rastet ein
- [ ] B3  Zweistufig aus: Leiste fährt ein, erst danach leuchten Zonen; Maus still auf einer Zone → leuchtet nach dem Einfahren von selbst
- [ ] B4  Leistengröße und „Layouts pro Reihe“ ändern → Zonen werden weiter richtig getroffen
- [ ] B5  Maus weg von der Leiste → Leiste fährt nach der Verzögerung weg
- [ ] B6  Eingerastetes Fenster wieder herausziehen → alte Größe kommt zurück
- [ ] B7  Abstand zwischen Fenstern / Rand eingestellt → wird beim Einrasten eingehalten
- [ ] B8  Editor: „Ausprobieren“ spielt die Leiste vor

## C  Bildschirmkanten
- [ ] C1  Links / rechts → Hälften, Ecken → Viertel, oben → maximiert, unten → untere Hälfte
- [ ] C2  Vorschau erscheint (wenn an) und passt zum Ergebnis
- [ ] C3  Vorschau für Kanten aus → keine Vorschau, Einrasten klappt trotzdem
- [ ] C4  An der Kante halten → Fenster füllt den freien Platz (wenn eingeschaltet)
- [ ] C5  Über der Leiste hat die Leiste Vorrang vor der Kante

## D  Magnet und klebende Kanten
- [ ] D1  Fenster rastet an anderen Fenstern und am Rand ein
- [ ] D2  Kurz dagegen drücken / schütteln → löst sich wieder
- [ ] D3  Zwei Fenster nebeneinander, gemeinsame Kante ziehen → beide folgen

## E  Fenster tauschen
- [ ] E1  A auf B ziehen und loslassen → beide tauschen
- [ ] E2  A nur kurz über B → kein Tausch
- [ ] E3  An einer Kante oder über einer Leistenzone → kein Tausch
- [ ] E4  Vorschau zeigt nur den Platz des Zielfensters
- [ ] E5  Tausch per Taste in Modus 1, nach Wechsel Modus 2 → 1 noch einmal
- [ ] E6  Fenster direkt nach dem Tausch greifen (während es gleitet) → bleibt an der Maus
- [ ] E7  Zwei Monitore → kein Tausch über den Monitor hinweg
- [ ] E8  „Fenstertausch animieren“ an: Tausch gleitet in Modus 1 und Modus 2 gleich (Ziehen und Taste)
- [ ] E9  „Fenstertausch animieren“ aus: Tausch springt in beiden Modi, das Anordnen in Modus 2 animiert weiter (wenn dort an)
- [ ] E10 Fenster in einer KDE-Kachel (KDEs eigenes Einrasten) tauschen → gleitet sauber, kein Zucken, landet richtig

## F  Tastenkürzel
- [ ] F1  Meta+Pfeile: Hälften / Viertel, Maximieren, Zentrieren
- [ ] F2  Nur Tasten an (Leiste, Kanten, Magnet, Tauschen aus): Meta+Pfeil, Fenster sofort greifen → bleibt an der Maus
- [ ] F3  Kürzel im Editor ändern → wirkt sofort, steht auch in den Systemeinstellungen

## G  Automatisch anordnen (Modus 2)
- [ ] G1  Strg+Alt+A wechselt den Modus, Anzeige erscheint
- [ ] G2  Neues Fenster öffnen / schließen → keine Lücke
- [ ] G3  Kante eines angeordneten Fensters ziehen → die anderen folgen
- [ ] G4  Fenster herausziehen → Frage „… schwebt jetzt“ erscheint, beide Antworten wirken
- [ ] G5  Minimieren / wiederherstellen → kein Flackern
- [ ] G6  Nur Tiling an: KDEs eigenes Einrasten pausiert, nach dem Ausschalten wieder wie vorher
- [ ] G7  Karte „Immer schwebend“: „Geöffnetes Programm hinzufügen“ klappt auf und übernimmt das Programm
- [ ] G8  „KWins eigene Kacheln verwenden“ steht nach dem Update auf aus

## H  Zwei Monitore (falls vorhanden)
- [ ] H1  Ziehen auf den zweiten Monitor → Leiste und Vorschau wandern mit
- [ ] H2  Vorschau gleitet beim Wechsel nicht quer über den Bildschirm
- [ ] H3  Kanten zwischen den Monitoren lassen das Fenster hinüber

## I  Editor
- [ ] I1  Öffnet schnell, alle Seiten laden, markierter Eintrag stimmt
- [ ] I2  Bei kleiner Höhe scrollt die Seitenleiste mit
- [ ] I3  Knöpfe zu anderen Seiten („Tastenkürzel“ in der Moduskarte, „Layouts“ auf der Kachel-Seite)
- [ ] I4  Live-Vorschauen laufen, „Zurücksetzen“ einer Seite wirkt
- [ ] I5  Quick-Einstellungen ↔ Editor bleiben gleich

## J  Sonderfälle
- [ ] J1  Maximiertes Fenster ziehen
- [ ] J2  Rahmenloses / transparentes Fenster (z. B. Mini-Player)
- [ ] J3  Fenster während des Ziehens schließen → nichts hängt
- [ ] J4  Modus während des Ziehens wechseln → nichts hängt
- [ ] J5  Ziehen abbrechen → keine hängende Vorschau
