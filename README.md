<img src="docs/icone.png" width="96" alt="Sísifo icon: a smile-shaped track with a stone rolling in it">

# Sísifo

*"One must imagine Sisyphus happy."* (Camus)

**A one-tap workout log for iPhone.** Every set comes pre-filled with what you lifted last time. Did the same? Tap ✓ and you are done.

![Swift](https://img.shields.io/badge/Swift-5_mode-F05138?logo=swift&logoColor=white)
![iOS 17+](https://img.shields.io/badge/iOS-17%2B-000000?logo=apple&logoColor=white)
![SwiftUI](https://img.shields.io/badge/UI-SwiftUI-0A84FF)
![SwiftData](https://img.shields.io/badge/data-SwiftData-34C759)
![No dependencies](https://img.shields.io/badge/dependencies-none-lightgrey)
![License: MIT](https://img.shields.io/badge/license-MIT-blue)

[Português](README.pt-PT.md)

<p>
  <img src="docs/inicio.png" width="200" alt="Home screen suggesting today's routine">
  <img src="docs/treino.png" width="200" alt="Active workout: one set done, rest timer counting down">
  <img src="docs/rotina.png" width="200" alt="Editing a routine">
  <img src="docs/historico.png" width="200" alt="Workout history grouped by month">
</p>

## Why

I wanted a workout log that gets out of the way. The popular apps are good, but they lock routines and custom exercises behind a subscription and take several taps per set. The name is the joke: like Sisyphus, you push the same weight back up every week. Sísifo is the opposite trade-off: no account, no subscription, no cloud, and logging a set you repeated from last week is a single tap.

It is also how I am learning native iOS development, so the code favours clarity over cleverness and every file is explained in the [code guide](GUIA-DO-CODIGO.md) (Portuguese).

## Features

- **Pre-filled sets.** Weight and reps come from your last finished workout for that exercise, or from the routine's targets if there is none.
- **189 built-in exercises**, including cardio machines, searchable in Portuguese or English or by gym slang ("fly na máquina", "t-bar", "mesa flexora"), filtered by muscle group, plus your own. Each built-in one has its own vector pictogram.
- **Today at a glance.** The home screen suggests the routine you have not done for the longest, with your week, workouts and volume this month, streak and your last three workouts.
- **Routines** with ordering, target sets and reps.
- **Timed sets** for exercises such as planks, logged in seconds instead of reps.
- **Crash-proof workouts.** An active workout lives in the database from the first second, so closing the app mid-session loses nothing.
- **Rest timer** that stays correct in the background (it stores the end time, not the seconds left).
- **History** by month, with duration and total volume.
- **kg or lb**, stored internally in kg.
- **Settings** for units, rest length, auto-starting the rest timer, haptics, light/dark appearance and the opening animation.
- **CSV export** of every logged set, to keep a backup or analyse in a spreadsheet.
- **Quick opening screen.** The logo and a thin bar that fills in about half a second, drawn over the system launch screen so the handover does not show.

## Tech stack

| | |
| --- | --- |
| Language | Swift (Swift 5 language mode) |
| UI | SwiftUI (`NavigationStack`, `List`, `TabView`, `.searchable`, `.sensoryFeedback`) |
| Persistence | SwiftData, schema kept CloudKit-compatible |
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
├── Definicoes/   Settings, appearance
├── Abertura/     Opening screen
├── Tema.swift    Design system: colours, sizes, fonts, shared views
├── Pictogramas   Vector pictograms, one per exercise id
└── ContentView   Three tabs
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
- **Explicit `order` fields.** SwiftData relationships do not preserve array order, so every ordered list is sorted by an `order` property.
- **CloudKit-ready from day one.** Optional relationships and default values everywhere, enforced by a test, so turning on iCloud sync later is not a data migration.

## Tests

19 tests with Swift Testing, run against an in-memory store. They cover the rules that would silently corrupt data if they broke: pre-fill from the last finished workout, unfinished sets being dropped, editing a routine not changing history, discard cascading to sets, timed sets, the exercise catalogue updating existing data without duplicates, every exercise having a pictogram, search by synonyms, kg/lb round-trips, CSV export, and the schema staying CloudKit-compatible.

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

To install on your own iPhone with a free Apple ID, see [INSTALAR.md](INSTALAR.md) (Portuguese).

## Roadmap

- [x] Exercises, routines, active workout with pre-filled sets, history
- [ ] Per-exercise progression rule ("add 2.5 kg when all sets hit 12 reps")
- [ ] Charts and personal records (Swift Charts)
- [x] CSV export
- [ ] Rest timer Live Activity and a next-workout widget
- [ ] iCloud sync

## License

[MIT](LICENSE) © Afonso Mendes
