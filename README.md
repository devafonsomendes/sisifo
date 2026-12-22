<img src="docs/icone.png" width="96" alt="Sísifo icon: a smile-shaped track with a stone rolling in it">

# Sísifo

*"One must imagine Sisyphus happy."* (Camus)

**A one-tap workout log for iPhone.** Every set comes pre-filled with what you lifted last time. Did the same? Tap ✓ and you are done.

[![Tests](https://github.com/devafonsomendes/sisifo/actions/workflows/testes.yml/badge.svg?branch=main)](https://github.com/devafonsomendes/sisifo/actions/workflows/testes.yml)
![Swift](https://img.shields.io/badge/Swift-5_mode-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![SwiftData](https://img.shields.io/badge/data-SwiftData-34C759)
![No dependencies](https://img.shields.io/badge/dependencies-none-lightgrey)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

[Português](README.pt-PT.md)

<p>
  <img src="docs/inicio.png" width="200" alt="Home screen: today's workout card and a grid with the last 7 days, streak, month and last workout">
  <img src="docs/treino.png" width="200" alt="Active workout: a warm-up and one set done, rep range 6–10, rest timer counting down">
  <img src="docs/rotina.png" width="200" alt="Routine editor: sets, rep range, warm-up and rest for each exercise">
  <img src="docs/exercicio.png" width="200" alt="Exercise screen: records and estimated 1RM over time">
</p>
<p>
  <img src="docs/historico.png" width="200" alt="Workout history grouped by month">
  <img src="docs/definicoes.png" width="200" alt="Settings: rest timer, progression and appearance">
  <img src="docs/abertura.png" width="200" alt="Opening screen with the Sísifo logo">
</p>
<p>
  <img src="docs/live-activity.jpg" width="420" alt="Live Activity on the lock screen: rest countdown and the next set">
</p>

## Why

I wanted a workout log that gets out of the way. The popular apps are good, but they lock routines and custom exercises behind a subscription and take several taps per set. The name is the joke: like Sisyphus, you push the same weight back up every week. Sísifo is the opposite trade-off: no account, no subscription, no cloud, and logging a set you repeated from last week is a single tap.

It is also how I am learning native iOS development, so the code favours clarity over cleverness and every file is explained in the [code guide](GUIA-DO-CODIGO.md) (Portuguese).

## Features

- **Pre-filled sets.** Weight and reps come from your last finished workout for that exercise, or from the routine's targets if there is none.
- **Change a weight once.** The new weight carries over to the remaining sets.
- **Double progression with rep ranges.** Each routine exercise has a rep range (e.g. 8–12). When you reach the top of the range on every planned set of that routine, the weight comes pre-filled one step higher (2.5 kg by default, configurable or off) and the reps drop back to the bottom of the range.
- **Routine editor.** Number boxes for sets and for the rep range (min and max, validated), warm-up sets, per-exercise rest and notes, and a summary of sets and estimated time.
- **Pick any routine.** The home screen suggests the routine you did longest ago, but the title is a picker and the other routines sit right under the Start button.
- **Warm-up sets** (long-press the set number). They don't count towards volume, records or the next pre-fill.
- **Rest that works with the phone locked.** A local notification fires when the rest ends, and a Live Activity shows the countdown and the next set on the Lock Screen and in the Dynamic Island. Each exercise can have its own rest length.
- **Per-exercise screen** with personal records, an estimated 1RM (Epley), a Swift Charts progress chart, recent history and your own notes ("bench on 4"), which also show during the workout.
- **Change the workout on the fly**: move, swap or remove a whole exercise. A plate calculator for barbell exercises.
- **189 built-in exercises**, including cardio machines, searchable in Portuguese or English or by gym slang ("fly na máquina", "t-bar", "mesa flexora"), filtered by muscle group with your recent ones first, plus your own. Each built-in one has its own vector pictogram.
- **Today at a glance.** The home screen suggests the routine you have not done for the longest, with your week, workouts and volume this month, streak and your last three workouts.
- **Routines** with ordering, target sets and reps.
- **Timed sets** for exercises such as planks, logged in seconds instead of reps.
- **Crash-proof workouts.** An active workout lives in the database from the first second, so closing the app mid-session loses nothing.
- **Rest timer** that stays correct in the background (it stores the end time, not the seconds left).
- **History** by month, with duration and total volume. Finished workouts can be edited (weights, reps, date) and deleting one asks first.
- **kg or lb**, stored internally in kg.
- **Settings** for units, rest length, auto-starting the rest timer, haptics, light/dark appearance and the opening animation.
- **JSON backup and restore.** One file with workouts, routines, your exercises and notes. Restoring merges without duplicates (everything has a UUID), so it is safe to import twice. Plus a **CSV export** for spreadsheets.
- **"Start workout" shortcut** for Siri, Spotlight and the Action button (App Intents).
- **Your own exercises** can be renamed, recategorised or deleted; history keeps a copy of the name.
- **Quick opening screen.** The logo and a thin bar that fills in about half a second, drawn over the system launch screen so the handover does not show.

## Tech stack

| | |
| --- | --- |
| Language | Swift (Swift 5 language mode) |
| UI | SwiftUI (`NavigationStack`, `List`, `TabView`, `.searchable`, `.sensoryFeedback`) |
| Persistence | SwiftData, schema kept CloudKit-compatible |
| System | ActivityKit + WidgetKit (Live Activity), UserNotifications, App Intents, Swift Charts |
| Tests | Swift Testing, in-memory `ModelContainer` |
| Dependencies | None |
| Target | iPhone, iOS 17+ |

## Architecture

```
Sisifo/
├── Dados/        SwiftData models, store setup, seed data (exercicios.json), kg/lb conversion, CSV export
├── Treinar/      Start screen, active workout, exercise picker, GestorTreino (rules)
├── Rotinas/      Routine list and editor
├── Historico/    History and workout detail
├── Exercicio/    Per-exercise screen, records and 1RM, plate calculator
├── Definicoes/   Settings, appearance
├── Abertura/     Opening screen
├── Tema.swift    Design system: colours, sizes, fonts, shared views
├── Pictogramas   Vector pictograms, one per exercise id
└── ContentView   Three tabs
Partilhado/       Live Activity data, shared by the app and the extension
SisifoWidgets/    Widget extension that draws the Live Activity
SisifoTests/      Rules, seed data and schema tests
ferramentas/      Python generator for the pictograms
```

```mermaid
erDiagram
    Routine ||--o{ RoutineItem : "plans"
    RoutineItem }o--|| Exercise : "uses"
    Exercise ||--o{ WorkoutSet : "logged as"
    Workout ||--o{ WorkoutSet : "contains"
```

Key decisions:

- **The plan is separate from what happened.** `Routine` and `Workout` are not linked: a workout copies what it needs from the routine. Editing or deleting a routine never rewrites history.
- **Rules live outside the views.** `GestorTreino` owns start, pre-fill, mark and finish. It knows nothing about SwiftUI, which is what makes it testable.
- **"Last time" is a query, not a stored field.** There is never a second copy of the data that can disagree with the first.
- **Old data is fixed on launch, idempotently.** New fields (routine and workout UUIDs, the exercise name copied into each set) are filled in by `Manutencao` every launch, touching only what is still empty. Workouts from before v0.4 are linked to their routine by name, once.
- **Explicit `order` fields.** SwiftData relationships do not preserve array order, so every ordered list is sorted by an `order` property.
- **CloudKit-ready from day one.** Optional relationships and default values everywhere, enforced by a test, so turning on iCloud sync later is not a data migration.

## Tests

56 tests with Swift Testing, run against an in-memory store. They cover the rules that would silently corrupt data if they broke: pre-fill from the last finished workout, double progression by rep range, warm-up sets from the routine, warm-ups staying out of volume and pre-fill, moving, swapping and removing exercises mid-workout, the migration of old data, backup round-trips without duplicates, 1RM and plate maths, unfinished sets being dropped, editing a routine not changing history, discard cascading to sets, timed sets, the exercise catalogue updating existing data without duplicates, every exercise having a pictogram, search by synonyms, kg/lb round-trips, CSV export, and the schema staying CloudKit-compatible.

## Getting started

Requires Xcode 26 or later (the app uses Liquid Glass where available and still runs on iOS 17).

```bash
git clone https://github.com/devafonsomendes/sisifo.git
cd sisifo
open Sisifo.xcodeproj
```

Press ⌘R to run in the simulator and ⌘U to run the tests. From the command line:

```bash
xcodebuild test -project Sisifo.xcodeproj -scheme Sisifo \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

GitHub Actions runs the same tests on every push ([testes.yml](.github/workflows/testes.yml)).

To install on your own iPhone with a free Apple ID, see [INSTALAR.md](INSTALAR.md) (Portuguese).

## Roadmap

- [x] Exercises, routines, active workout with pre-filled sets, history
- [x] Double progression (optional)
- [x] Charts and personal records (Swift Charts)
- [x] CSV export and JSON backup with restore
- [x] Rest timer Live Activity and a "Start workout" shortcut
- [x] Mark a set and add 30 s of rest from the Live Activity
- [ ] English localisation
- [ ] iCloud sync

## License

[MIT](LICENSE) © Afonso Mendes
