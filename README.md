# Assistenzarzt Lernen 2.0

Native SwiftUI-App für das iPhone (ab iOS 16.0, optimiert für iOS 16.5) – dein strukturierter 6-Monats-Refresher für einen sicheren, souveränen Start in die Assistenzarztzeit.

## Highlights

- **Kompletter 6-Monats-Lehrplan (6 Phasen · 36 Lektionen – alles sofort lernbar):**
  1. **Monat 1 · Klinische Basics:** EKG-Grundlagen & Notfälle, Blutbild & Anämie, Basislabor & Gerinnung, BGA & Säure-Basen, ABCDE & ISBAR.
  2. **Monat 2 · Notaufnahme & Leitsymptome:** Thoraxschmerz/ACS, Dyspnoe/LE, Fieber & Sepsis, Schock & Anaphylaxie, GI-Blutung, Bewusstseinsstörung & Delir.
  3. **Monat 3 · Innere Medizin Kernwissen:** Herzinsuffizienz & Hypertensive Krise, Rhythmusstörungen, Pneumonie/COPD/Asthma, ANV & Elektrolyt-Notfälle, Diabetes & Schilddrüse, Leber & Pankreas.
  4. **Monat 4 · Klinik-Pharmakologie & Verordnen:** Sicher verordnen & Dosisanpassung, Schmerztherapie, Antibiotika-Einmaleins, Antikoagulation, Infusion & Transfusion, Notfallmedikamente.
  5. **Monat 5 · Chirurgie-Basics, Trauma & Neuro:** Akutes Abdomen, Wunden & Post-OP, Trauma/TVT/pAVK, Schlaganfall/TIA, Krampfanfall/Status, Kopfschmerz-Red-Flags & Meningitis.
  6. **Monat 6 · Dienst-Reife & Spezial-Basics:** Pädiatrie-Red-Flags, Gyn/Geburtshilfe, Uro/HNO/Auge, Palliativ & Gespräche, Stationsalltag & Nachtdienst-Triage.
- **Native medizinische Visualisierungen:** Echte Millimeterpapier-EKG-Streifen (9 klinische Muster direkt in SwiftUI gerendert), farbcodierte Labor-Befundblätter und ein Bedside-Vitalmonitor mit automatischer Grenzwertwarnung.
- **Smarte Karteikarten (SM-2 Spaced Repetition):** Über 230 klinische High-Yield-Karten mit 3D-Flip, Haptik, exakter Intervallvorschau (`Nochmal`, `Schwer`, `Gut`, `Leicht`), Merkliste und Tagesziel-Ring.
- **12 interaktive Offline-Dienstfälle + optionaler Mistral KI-Falltrainer:** Realistische mehrstufige ZNA- und Nachtdienst-Fälle mit Oberarzt-Debriefing. Optional kannst du in den Einstellungen deinen eigenen Mistral API-Key (lokal in der iOS-Keychain gespeichert) hinterlegen, um unbegrenzt freie KI-Fallsimulationen zu trainieren.
- **Kitteltasche:** Durchsuchbares klinisches Nachschlagewerk für Laborwerte, BGA, EKG-Normwerte, Notfall-Algorithmen und Standard-Dienstmedikation – komplett offline.

## iPhone-App bauen (IPA)

In GitHub Actions den Workflow **iPhone-App bauen** starten – er prüft alle Inhalte und Core-Tests (`Scripts/check-core.sh`) und erzeugt die unsignierte `AssistenzarztLernen.ipa` als Build-Artefakt.

Auf einem Mac mit Xcode:

```bash
bash Scripts/check-core.sh
bash Scripts/build-ipa.sh
```

> Hinweis: Diese App dient der medizinischen Auffrischung und Prüfungsvorbereitung und ersetzt im klinischen Akutfall keine ärztliche Entscheidung, lokale SOP oder Rücksprache mit dem Oberarzt.
