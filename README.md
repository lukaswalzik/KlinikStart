# KlinikStart

> Native iPhone-App (SwiftUI, ab iOS 16.0) für einen strukturierten, praxisnahen 6-Monats-Refresher vor dem Start in die Assistenzarztzeit.

[![iPhone-App bauen](https://github.com/lukaswalzik/KlinikStart/actions/workflows/build-ios.yml/badge.svg)](https://github.com/lukaswalzik/KlinikStart/actions/workflows/build-ios.yml)

<table>
  <tr>
    <td align="center" width="33%">
      <img src="docs/screenshots/today.jpg" alt="Tages-Cockpit" width="240" /><br />
      <sub><b>Tages-Cockpit</b><br />Countdown, Tagesziel &amp; Schnellstart</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/ecg-caliper.jpg" alt="EKG-Lineal &amp; Befund-Drill" width="240" /><br />
      <sub><b>EKG-Lineal &amp; Befund-Drill</b><br />16 EKG-Muster, BGA &amp; Labor blind üben</sub>
    </td>
    <td align="center" width="33%">
      <img src="docs/screenshots/clinical-case.jpg" alt="Dienstfall &amp; Kitteltasche" width="240" /><br />
      <sub><b>Dienstfall &amp; Kitteltasche</b><br />Vitalmonitor, Fälle &amp; 9 Klinik-Rechner</sub>
    </td>
  </tr>
</table>

---

## Worum geht es?

Vor dem Start in die Assistenzarztzeit fehlt oft ein kompaktes Werkzeug, das **weder** bei Grundbiologie anfängt **noch** sich in hochspezialisierten OP-Techniken verliert – sondern genau das klinische Kernwissen täglich in kleinen, aktiven Einheiten wiederholt, das in **Notaufnahme, Station und Nachtdienst** Sicherheit gibt.

**KlinikStart** führt Schritt für Schritt von den wichtigsten klinischen Basics (EKG, Blutbild, Basislabor, BGA, ABCDE) bis zur souveränen Nachtdienst-Triage – komplett offline nutzbar und optional mit KI-Fallsimulationen über die Mistral API erweiterbar.

Die [klinischen Quellen und Leitlinien](docs/CLINICAL_SOURCES.md) sind nach den sechs Lehrplanphasen geordnet.

## Projektkontext & Rolle

Das Projekt entstand aus dem eigenen Bedarf einer strukturierten klinischen Vorbereitung auf den Berufseinstieg als Assistenzarzt. Medizinisch-didaktische Konzeption, 6-Monats-Lehrplanstruktur, Produktlogik sowie die inhaltliche Qualitätsprüfung (einschließlich automatisierter Schema-Validierung und Swift-Core-Tests) stammen von mir. Die technische Umsetzung der SwiftUI-App wurde KI-gestützt realisiert.

---

## Kernfunktionen

- **Tages-Cockpit (`Heute`)**
  - Countdown bis zum eigenen Klinikstart (in den Einstellungen anpassbar)
  - Tagesziel-Ring für Karteikarten, tägliche Lernserie (Streak) und **4-Wochen-Lern-Heatmap**
  - **90-Sek.-Tages-Challenge:** Jeden Tag 3 wechselnde Kurzaufgaben (1 blindes EKG, 1 BGA/Labor-Befund, 1 Klinik-Frage)
  - **Schwachstellen-Radar:** Erkennt automatisch verfehlte Befunde, wackelige Karteikarten und offene Quiz-Lücken mit direktem 1-Tap-Training
  - Direkte Empfehlung der nächsten Lektion sowie Schnellstart für **Nachtdienst-Pager**, **Befund-Trainer**, **Kitteltasche** und **5-Minuten-Quiz**
- **Kompletter 6-Monats-Lehrplan (`Lehrplan`)**
  - **6 Phasen · 36 vollständig ausgearbeitete Lektionen** – ohne gesperrte Platzhalter
  - Jede Lektion enthält: Klinik-Szenario, Lernziel, **Red Flags**, strukturierte High-Yield-Abschnitte, Take-Home-Merksätze, 3 klinische Quizfragen und 6–7 Karteikarten
  - Volltextsuche über alle Phasen und Themen
- **Native medizinische Visualisierungen, Live-EKG-Monitor & EKG-Lineal**
  - **EKG-Streifen auf Millimeterpapier & Live-Monitor (`ECGStripView`)**: **16 klinische Muster** direkt in SwiftUI gerendert (Sinusrhythmus, Sinusbradykardie, Vorhofflimmern, Vorhofflattern, SVT/AVNRT, STEMI, akute Perikarditis, Links- & Rechtsschenkelblock, AV-Block II° Typ Wenckebach, AV-Block III°, Kammertachykardie, Torsade de Pointes, Hyperkaliämie-Zelt-T, WPW-Syndrom mit Delta-Welle, VVI-Schrittmacher) inkl. 10-mm-Eichrechteck und umschaltbarem **animiertem Bedside-Monitor-Modus**
  - **Interaktives digitales EKG-Lineal (Caliper):** Zwei frei verschiebbare Messlinien direkt auf dem EKG-Streifen mit Live-Anzeige von `Δt` in ms und R-R-Frequenz in `/min`
  - **EKG-Atlas:** Alle 16 Muster kategorisiert im Direktvergleich
  - **Klinisches Labor-Befundblatt (`LabPanelView`)** mit Referenzbereichen und farbcodierter Abweichungsmarkierung (`↓`, `↓↓`, `OK`, `↑`, `↑↑`)
  - **Bedside-Vitalmonitor (`VitalsMonitorView`)** mit HF, RR, SpO₂, AF, Temperatur, GCS, berechnetem MAP und Grenzwert-Warnungen
- **Nachtdienst-Pager & Befund-Schnelltrainer (`Klinik`)**
  - **20 Nachtdienst-Pager-Szenarien:** 3 parallele Stations-Anrufe unter optionalem 90-Sekunden-Timer priorisieren (`1 → 2 → 3`) und sofort die richtige telefonische Erstmaßnahme an die Pflege anordnen – inkl. Oberarzt-Merksatz
  - **42 realistische Blind-Befunde** (16 EKG · 13 BGA · 13 Labor) ohne Diagnose-Spoiler mit **5-Sekunden-Erkennungsmerkmalen**, Sofortmaßnahme und Trefferquoten-Tracking
- **Smarte Karteikarten mit SM-2 Spaced Repetition (`Karten`)**
  - **233 klinische High-Yield-Karteikarten** mit 3D-Flip, Haptik, Merkliste (Stern) und exakter Intervallvorschau (`Nochmal`, `Schwer`, `Gut`, `Leicht`)
  - Falsch beantwortete Karten werden noch in derselben Runde erneut eingestreut
  - Sowohl fällige Tagesrunden als auch freies Üben einzelner Phasen-Stapel
- **Interaktive Dienstfälle & Mistral KI-Falltrainer (`Klinik`)**
  - **18 mehrstufige Offline-Fälle** (ZNA & Nachtdienst) mit Vitalmonitor, EKG/Labor-Befunden, Entscheidungs-Checkpoints und Oberarzt-Debriefing
  - **Optionaler Mistral KI-Falltrainer:** Freie, realistische Fallsimulationen per eigenem Mistral API-Key (lokal & sicher in der iOS-Keychain gespeichert, direkte Kommunikation mit `api.mistral.ai`, Modellwahl zwischen Small/Medium/Large)
- **Durchsuchbare Kitteltasche & 9 interaktive Klinik-Rechner**
  - **Nachschlagen:** **7 Kategorien · 74 Einträge** zu Blutbild, Elektrolyten/Niere/Leber, BGA, EKG-Normwerten, Gerinnung, Notfall-Algorithmen und Standard-Dienstmedikation
  - **Rechner & Scores (100 % offline):** **CHA₂DS₂-VA (ESC 2024)**, **Wells-Score LAE & TVT**, **CRB-65**, **qSOFA & GCS**, **Anionenlücke (inkl. Albumin-Korrektur) & Winter-Formel**, **korrigiertes Ca²⁺ & Na⁺**, **QTc (Bazett & Fridericia)** und **Dosisrechner (`mg/kg`)**
- **Lern-Komfort & Datensicherheit**
  - **Lokale tägliche Lern-Erinnerung** zur Wunschzeit über iOS-Mitteilungen (komplett ohne Server)
  - **Lernstand-Backup (Export & Import als JSON)** über iCloud Drive / Dateien / AirDrop – schützt Monate an SM-2-Fortschritt und Notizen
  - **Eigene Notizen / Haus-SOPs** direkt in jeder Lektion speicherbar

---

## 6-Monats-Lehrplan im Überblick

| Phase | Zeitraum | Schwerpunkt | Lektionen |
| :--- | :--- | :--- | :---: |
| **Phase 1** | Monat 1 | **Klinische Basics:** EKG-Grundlagen & Notfälle, Blutbild & Anämie, Basislabor & Gerinnung, BGA & Säure-Basen, ABCDE & ISBAR | 6 |
| **Phase 2** | Monat 2 | **Notaufnahme & Leitsymptome:** Thoraxschmerz/ACS, Dyspnoe/LAE, Fieber & Sepsis, Schock & Anaphylaxie, GI-Blutung, Bewusstseinsstörung & Delir | 6 |
| **Phase 3** | Monat 3 | **Innere Medizin Kernwissen:** Herzinsuffizienz & Hypertensive Krise, Rhythmusstörungen, Pneumonie/COPD/Asthma, ANV & Elektrolyte, Diabetes & Schilddrüse, Leber & Pankreas | 6 |
| **Phase 4** | Monat 4 | **Klinik-Pharmakologie & Verordnen:** Sicher verordnen & Dosisanpassung, Schmerztherapie, Antibiotika-Einmaleins, Antikoagulation, Infusion & Transfusion, Notfallmedikamente | 6 |
| **Phase 5** | Monat 5 | **Chirurgie-Basics, Trauma & Neuro:** Akutes Abdomen/Appendizitis/Ileus, Wunden & Post-OP, Trauma/TVT/pAVK, Schlaganfall/TIA, Krampfanfall/Status, Kopfschmerz-Red-Flags & Meningitis | 6 |
| **Phase 6** | Monat 6 | **Dienst-Reife & Spezial-Basics:** Pädiatrie-Red-Flags, Gyn/Geburtshilfe, Uro/HNO/Auge, Palliativ & Gespräche, Stationsalltag, Nachtdienst-Triage | 6 |

Detailübersicht: [Lernplan-Assistenzarzt.md](Lernplan-Assistenzarzt.md)

---

## Projektstruktur

```text
.
├── App/                        # Native SwiftUI-Oberfläche (iOS 16.0+)
│   ├── AssistenzarztLernenApp.swift  # App-Einstieg, StudyStore, Backup-API & Onboarding
│   ├── DesignSystem.swift            # Adaptives Klinik-Theme (Light/Dark), Karten & Haptik
│   ├── MedicalVisuals.swift          # 16 EKG-Muster, Live-Monitor-Animation, Lineal, Labor & Vitalmonitor
│   ├── TodayView.swift               # Tages-Cockpit (Challenge, Heatmap, Radar, Countdown & Schnellstart)
│   ├── DailyChallengeView.swift      # 90-Sek.-Tages-Challenge (EKG + BGA/Labor + Klinik-Frage)
│   ├── CurriculumView.swift          # Durchsuchbarer 6-Phasen-Lehrplan
│   ├── LessonView.swift              # High-Yield-Briefing, eigene Notizen, Quiz & Schnellcheck
│   ├── FlashcardsView.swift          # Karten-Stapel & 3D-Flip SM-2-Abfrage
│   ├── PagerChallengeView.swift      # Nachtdienst-Pager-Triage (3 parallele Anrufe + Telefon-Anordnung)
│   ├── DrillTrainerView.swift        # Blinder EKG-/BGA-/Labor-Schnelltrainer & 16-Muster-EKG-Atlas
│   ├── CasesView.swift               # Klinik-Tab (Pager, Drills, Fälle & Mistral KI-Trainer)
│   ├── ReferenceView.swift           # Kitteltasche (Nachschlagen + Rechner & Scores)
│   ├── CalculatorsView.swift         # UI für 9 interaktive Klinik-Rechner & Scores
│   ├── NotificationManager.swift     # Lokale tägliche iOS-Lern-Erinnerungen
│   ├── SettingsView.swift            # Zieltermin, Erinnerung, JSON-Backup, Mistral-Keychain & Reset
│   ├── MistralService.swift          # Keychain-Speicherung & Mistral Chat Completions API
│   └── Assets.xcassets/              # App-Icon (1024×1024)
├── Core/                       # Plattformunabhängige Swift-Kernlogik (reines Foundation)
│   ├── Models.swift                  # Datenmodelle für Lehrplan, Lektionen, Drills, Pager, Fälle & Kitteltasche
│   ├── CurriculumLoader.swift        # Laden & strenge Validierung aller JSON-Inhalte
│   ├── SpacedRepetition.swift        # SM-2, Heatmap, Schwachstellen-Radar, Tages-Challenge & Migration
│   └── ClinicalCalculators.swift     # Unit-getestete klinische Formeln & Risiko-Scores
├── Content/                    # Gebündelte Offline-Lerninhalte (JSON)
│   ├── curriculum.json               # 6 Phasen & 36 Lektionen
│   ├── lessons/*.json                # 36 Lektionen (233 Karten, 108 Quizfragen)
│   ├── pager.json                    # 20 Nachtdienst-Pager-Szenarien (60 Stationsanrufe)
│   ├── drills.json                   # 42 blinde Befund-Drills (16 EKG, 13 BGA, 13 Labor)
│   ├── cases.json                    # 18 mehrstufige klinische Fälle
│   └── reference.json                # 74 Kitteltaschen-Einträge in 7 Kategorien
├── docs/
│   ├── CLINICAL_SOURCES.md           # Klinisches Quellen- & Leitlinienverzeichnis nach 6 Phasen
│   └── screenshots/                  # App-Vorschaubilder für die Dokumentation
├── Tests/
│   └── main.swift                    # Automatisierte Swift-Core-, Formel- & Integritätstests
├── Scripts/
│   ├── validate-content.py           # JSON- & Inhalts-Validierung (Schema, Enums, IDs)
│   ├── check-core.sh                 # Kompiliert Core + Tests und prüft das Content-Paket
│   └── build-ipa.sh                  # Erstellt die unsignierte arm64-IPA (iOS 16.0+)
└── .github/workflows/
    └── build-ios.yml                 # Automatischer macOS-Xcode-Build & IPA-Artifact
```

---

## Build & Installation (iOS 16.0+)

### Lokal auf macOS mit Xcode
1. `AssistenzarztLernen.xcodeproj` in Xcode öffnen, das Scheme `AssistenzarztLernen` wählen und die App im iPhone-Simulator oder mit eigenem Entwicklerprofil auf einem Testgerät ausführen.
2. Für die vollständige lokale Validierung und ein unsigniertes Test-Build über das Terminal:
```bash
python3 Scripts/validate-content.py
bash Scripts/check-core.sh
bash Scripts/build-ipa.sh
```
Das erzeugte Test-Build liegt anschließend unter `build/AssistenzarztLernen.ipa`.

### Unsigniertes Test-Build via GitHub Actions
Der Workflow **iPhone-App bauen** läuft automatisch bei jedem Push auf `main` (oder manuell per *Run workflow*). Er führt die Inhaltsvalidierung sowie die Swift-Core-Tests aus und stellt ein unsigniertes `arm64`-Test-Build (`AssistenzarztLernen.ipa`, ab iOS 16.0) als Workflow-Artefakt (`AssistenzarztLernen-iOS`) bereit.

---

## Mistral API (optional)

Die App ist **vollständig offline nutzbar**. Für unbegrenzte freie KI-Fallsimulationen im Tab **Klinik → KI**:
1. In der App **Heute → Zahnrad (Einstellungen) → Mistral KI-Falltrainer** öffnen.
2. Eigenen Mistral API-Key einfügen, gewünschtes Modell wählen (`mistral-small-latest`, `mistral-medium-latest` oder `mistral-large-latest`) und auf **Verbindung testen** tippen.
3. Der Key verlässt das Gerät ausschließlich direkt in Richtung `https://api.mistral.ai/v1/chat/completions` und wird lokal in der iOS-Keychain gespeichert.

---

## Änderungsprotokoll (Changelog)

### Version 2.4.0 · 20 Nachtdienst-Pager, 18 Dienstfälle, Leitlinien-Audit & Kern-Härtung
- **Erweiterung des Nachtdiensttrainings (`Content/pager.json`, `Content/cases.json`):** Ausbau auf **20 Nachtdienst-Pager** (60 Stationsanrufe; u. a. Spannungspneumothorax, neutropenes Fieber, Aortendissektion, akutes Lungenödem, postoperative Blutung, Hodentorsion, Entzugsdelir, DKA, obstruktive Urosepsis, Hyperkalzämie) und **18 dreistufige Dienstfälle** (54 Entscheidungen; neu: Torsade de pointes, Perikarditis, Vorhofflattern, Fieber in Neutropenie, biliäre Pankreatitis, schwere Hyponatriämie/SIADH).
- **Klinisches Quellenverzeichnis (`docs/CLINICAL_SOURCES.md`) & Leitlinien-Audit:** Fachlicher Abgleich von 27 Inhaltsdateien (u. a. S3 Sepsis 2025, ERC/GRC 2025, DGN Meningitis & Status epilepticus, STIKO 2026 Tetanus, BÄK-Transfusionstrigger, BfArM Rote-Hand-Brief Metamizol) sowie strukturiertes Quellenverzeichnis nach allen 6 Lehrplanphasen.
- **Technik-Härtung & Regressionstests (`Core`, `MedicalVisuals`, `Tests/main.swift`):** Live-EKG-Monitor auf exakten Papier-Maßstab (`25 mm/s`, `10 mm/mV`) kalibriert, monotoner `ContinuousClock`-Timer im Pager über App-Wechsel hinweg, Heatmap-Doppelzählung behoben, `StudyProgressBackup`-Validierung für alle 2.3/2.4-Felder verschärft, Rechner-Randfälle (`0`/Negativ/`NaN`/Overflow) abgesichert und Bestandszahlen in der UI dynamisch aus dem Bundle geladen.

### Version 2.3.0 · Nachtdienst-Pager, Live-EKG-Monitor, Tages-Challenge, Heatmap & UI-Polish
- **Nachtdienst-Pager (`PagerChallengeView`, `Content/pager.json`):** 10 realistische Nachtdienst-Szenarien mit jeweils 3 parallelen Stations-Anrufen, optionalem 90-Sekunden-Timer, Tap-to-Rank-Priorisierung (`1 → 2 → 3`), telefonischer Sofort-Anordnung an die Pflege und Oberarzt-Merksatz.
- **Animierter Live-EKG-Monitor (`MedicalVisuals`):** Jeder der 16 EKG-Streifen lässt sich per 1-Tap vom Papier-EKG in einen dunklen Bedside-Monitor-Modus mit laufender grüner Phosphor-Kurve (`TimelineView` + `Canvas`) umschalten (im Blind-Modus ohne Diagnose-/BPM-Spoiler).
- **90-Sek.-Tages-Challenge, 4-Wochen-Heatmap & Schwachstellen-Radar (`DailyChallengeView`, `TodayView`, `SpacedRepetition`):** Tägliche 3-teilige Mini-Challenge (1 EKG, 1 BGA/Labor, 1 Klinik-Frage), 28-Tage-Aktivitäts-Heatmap und automatische Erkennung verfehlter Befunde, wackeliger Karten und offener Quiz-Lücken.
- **iOS-UI-Polish & App-Umbenennung:** App-Anzeigename auf dem Homescreen auf **KlinikStart** umgestellt, „Heute“-Tab-Icon auf `sun.max.fill` korrigiert, solide Tab-Bar-Hintergründe ergänzt sowie EKG-Titel und Lineal-Messleiste ohne Textabschneiden überarbeitet.

### Version 2.2.0 · Klinik-Rechner & Scores, Lern-Erinnerung, Backup & Notizen
- **9 interaktive Klinik-Rechner & Scores in der Kitteltasche (`CalculatorsView`, `ClinicalCalculators`):** Neuer Reiter **Rechner & Scores** direkt in der Kitteltasche – 100 % offline mit CHA₂DS₂-VA (ESC 2024), Wells-Score LAE & TVT, CRB-65, qSOFA & GCS, Anionenlücke (inkl. Albumin-Korrektur) & Winter-Formel, korrigiertem Ca²⁺ & Na⁺, QTc-Rechner (Bazett & Fridericia) sowie gewichtsbezogenem Dosisrechner (`mg/kg`).
- **Lokale tägliche Lern-Erinnerung (`NotificationManager`):** Frei wählbare Uhrzeit in den Einstellungen für eine lokale iOS-Benachrichtigung ohne Server.
- **Lernstand-Backup (Export & Import):** Kompletten Lernfortschritt (Lektionen, SM-2-Intervalle, Befund-Trainer, Fälle, Streak & eigene Notizen) jederzeit als JSON-Datei sichern und über Dateien / iCloud Drive / AirDrop wiederherstellen.
- **Eigene Notizen / Haus-SOPs pro Lektion:** Direkt in jeder Lektion eigene Eselsbrücken oder Klinik-Standards notieren (werden im Backup automatisch mitgesichert).
- **Automatisierte Unit-Tests** für alle 9 medizinischen Formeln & Score-Grenzwerte in `Tests/main.swift` ergänzt.

### Version 2.1.0 · EKG-, BGA- & Labor-Schnelltrainer + 16 EKG-Muster
- **Neuer blinder Befund-Schnelltrainer (`DrillTrainerView`):** 42 realistische Befunde ohne Diagnose-Spoiler (16 EKG · 13 BGA · 13 Labor) mit 5-Sekunden-Erkennungsmerkmalen, Sofortmaßnahmen, Trefferquoten-Statistik und Filter für ungelöste Befunde – direkt erreichbar über **Heute → Befund-Trainer** und **Klinik → Befund-Drill**.
- **EKG-Engine auf 16 klinische Muster ausgebaut:** Neu hinzugekommen sind **Vorhofflattern (3:1 Sägezahn)**, **Rechtsschenkelblock (rSR' in V1)**, **Akute Perikarditis (konkave ST-Hebung & PQ-Senkung)**, **Torsade de Pointes**, **WPW-Syndrom (Delta-Welle)**, **AV-Block II° Typ Wenckebach (4:3-Progression)** und **VVI-Schrittmacher mit Spikes** – plus authentisches 10-mm-Eichrechteck.
- **Interaktives digitales EKG-Lineal (Caliper):** Auf jedem EKG-Streifen in Befund-Trainer, EKG-Atlas, Lektionen und Dienstfällen lassen sich zwei verschiebbare Messlinien aktivieren, um Intervalle (`Δt` in ms) und R-R-Frequenz (`/min`) live auszumessen.
- **Visueller EKG-Atlas:** Alle 16 Muster kategorisiert zum schnellen Direktvergleich.
- **Nahtlose Lernstands-Migration:** Abwärtskompatibles `StudyProgress`-Decoding sorgt dafür, dass bestehende Lernstände aus Version 2.0.0 beim Update vollständig erhalten bleiben.

### Version 2.0.0 · Kompletter Neuaufbau
- **Komplett neues UI/UX-Design ab iOS 16.0** mit Light/Dark-Theme, Haptik, Tages-Cockpit, Countdown zum Klinikstart, Tagesziel-Ring und neuem App-Icon.
- **Neuer 6-Monats-Lehrplan** mit 6 Phasen und 36 vollständig ausgearbeiteten Lektionen (alle sofort lernbar, keine „Geplant“-Platzhalter).
- **Native medizinische Visualisierungen** ergänzt: 9 Millimeterpapier-EKG-Muster, Labor-Befundblätter und Bedside-Vitalmonitor.
- **SM-2 Spaced Repetition** mit 233 High-Yield-Karteikarten, 3D-Flip, Merkliste und exakter Intervallvorschau eingeführt.
- **108 balancierte klinische Quizfragen** + 5-Minuten-Schnellquiz auf dem Heute-Tab ergänzt.
- **12 interaktive Offline-Dienstfälle** mit Oberarzt-Debriefing sowie **optionalen Mistral KI-Falltrainer** (Keychain-gestützt) integriert.
- **Durchsuchbare Kitteltasche** mit 74 klinischen Einträgen in 7 Kategorien hinzugefügt.
- **CI/CD-Pipeline** um automatische Inhaltsvalidierung (`validate-content.py`), Swift-Core-Tests und automatische IPA-Builds bei Pushes auf `main` erweitert.

---

> **Medizinischer Hinweis:** Diese App dient ausschließlich der medizinischen Auffrischung und Lernunterstützung. Sie ersetzt im klinischen Alltag keine ärztliche Untersuchung, lokale Klinik-SOP, Fachinformation oder Rücksprache mit erfahrenen Kolleginnen und Kollegen.
