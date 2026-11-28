# Assistenzarzt Lernen

Native SwiftUI-App für das iPhone ab iOS 16.0. Der 24-Wochen-Plan enthält 118 Unterthemen. Die ersten fünf Wochen sind vollständig lernbar. Hinzu kommen Medikationsabgleich, Paracetamol und Ibuprofen. Insgesamt enthält das Kurspaket 27 Lektionen. Die übrigen Themen sind als geplant gekennzeichnet. Jede Woche hat ein Lernziel und eine Aufgabe für den Anwendungstag. [Wochenplan und Themenübersicht](Lernplan-Assistenzarzt.md)

## App ausprobieren

`AssistenzarztLernen.xcodeproj` in Xcode öffnen, das Scheme `AssistenzarztLernen` und einen iPhone-Simulator wählen. Für einen Build als IPA auf einem Mac mit Xcode aus dem Projektordner starten:

```bash
bash Scripts/check-core.sh
bash Scripts/build-ipa.sh
```

Die unsignierte IPA für die persönliche Installation liegt unter `build/AssistenzarztLernen.ipa`. Der Build prüft das Mindestbetriebssystem, die Architektur und die mitgelieferten Lerninhalte. Im Wurzelverzeichnis eines GitHub-Repositories kann der Workflow **iPhone-App bauen** manuell gestartet werden. Er veröffentlicht die IPA als Build-Artefakt des Workflows.

Auf dem iPhone zuerst die Lektion öffnen und abschließen. Die Karten erscheinen danach in der Lektion und unter „Karten“. Nach dem Bewerten einer Karte die App neu öffnen und prüfen, ob der Abschluss und der Wiederholungstermin erhalten bleiben. „Im Chat vertiefen“ kopiert die bearbeiteten Fragen und öffnet bei hinterlegter Adresse den Projektchat. Den Link kannst du unter „Heute“ über das Zahnrad eintragen.

Die Wiederholungen verwenden feste Regeln. „Nochmal“ plant die Karte nach zehn Minuten ein. „Unsicher“ behält das bisherige Intervall bei, mindestens einen Tag. „Gewusst“ startet bei drei Tagen und verdoppelt anschließend das Intervall bis maximal 90 Tage. Lektionen, Karten und Lernstand sind offline verfügbar.

## Inhalte am iPhone importieren

Öffne **Heute → Zahnrad → Inhalte importieren** und wähle eine JSON-Datei aus „Dateien“. `Lerninhalte-Assistenzarzt.json` enthält den mitgelieferten Plan und alle verfügbaren Lektionen. Der Lernplan aus `Lernplan-Assistenzarzt.md` ist zum Lesen gedacht und in der JSON-Datei als strukturierte Daten enthalten.

Der Import aktualisiert die enthaltenen Lektionen anhand ihrer IDs. Er speichert die Inhalte lokal, sodass du anschließend offline lernen kannst. Nach einem App-Update kannst du in denselben Einstellungen „Wochenplan und Kurspaket laden“ auswählen. Vorhandene Lernstände und zusätzliche importierte Lektionen bleiben erhalten.

## Lerninhalte vorbereiten

`Content/curriculum.json` enthält die Reihenfolge und die dauerhaften IDs. Eine Lektion wird verfügbar, sobald ihre geprüfte JSON-Datei unter `Content/lessons/` liegt. Die Datei trägt den Namen der Lektion-ID. Karten-IDs bleiben bei Textkorrekturen stabil, damit vorhandene Wiederholungstermine erhalten bleiben.

In 0.6.0 führt eine Lektion abschnittsweise durch Erklärung, Übung und Rückmeldung. Über das Buchsymbol bleibt der vollständige Text mit Quellen zugänglich. Beim Verlassen einer laufenden Lektion bleibt der erreichte Abschnitt gespeichert.

Eine Frage kann mit `afterSection` einem Abschnitt zugewiesen werden (Index ab 0). Ohne Zuordnung erscheint sie im letzten Abschnitt. Das optionale `worksheet` definiert entweder eine Befundauswahl (`correctRow`), eine Zahleneingabe (`number` und `unit`) oder eine Reihenfolge (`order`). Alle drei enthalten `prompt`, `rows`, `hint` und `explanation`. Ein Abschnitt kann mit `recallCardID` eine eigene Karte als kurze mündliche Übung verwenden. Die reguläre Kartenwiederholung beginnt nach dem Lektionsabschluss. Ein Fallbefund kann mit `checkpoint` eine Zwischenentscheidung als Multiple-Choice-Frage enthalten.

Ein optionales Feld `clinicalCase` enthält Titel, Einstieg, einzeln abrufbare Befunde und eine begründete Entscheidung (siehe `cbc-basic.json`). `topic: "pharmacology"` macht eine Lektion im Pharmakologiebereich auffindbar.

Für die Wiederholung unterstützen `cards` kurze Frage-Antwort-Paare. Bei `questions` beginnt `correctIndex` bei null. Die Quellen stehen als Titel und URL in `sources`. Der Core-Check prüft beim Build unter anderem doppelte IDs, die Zuordnung der Dateien zum Lernplan und gültige Antwortindizes.

Eine Importdatei enthält `formatVersion: 1` und das Array `lessons` mit den vollständigen JSON-Objekten der hinzugefügten oder geänderten Lektionen. Wenn sich der Lernplan ändert, enthält sie zusätzlich `levels` aus `Content/curriculum.json`. Ein reines Plan-Update verwendet ein leeres `lessons`-Array.

Lektionsabschnitte können zusätzlich zum `body` ein Array `blocks` mit Absatz, Unterüberschrift, Tabelle, Hinweis, aufklappbarer Einordnung oder Bild enthalten. In `cbc-basic.json` stehen Beispiele. Ein Bildblock enthält ein `image`-Objekt mit `data` als Base64-kodiertem Bild, `alt` und optional `caption`. Ältere Imports mit identischem Abschnittstext verwenden das mitgelieferte Layout. Der `body` dient außerdem als lesbare Darstellung für ältere App-Versionen.
