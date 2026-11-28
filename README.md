<img src="Resources/AppIcon.png" alt="Vignette Nag app icon" width="120" align="right">

# Vignette Nag

An iOS app that nags you when you drive out of your home city without a valid
Bulgarian road vignette. While your vignette is valid it stays quiet and only reminds
you before it expires.

> **Please read first: this is a learning demo, not a showcase.**
>
> I built this project almost entirely with an AI coding assistant (Claude Code), to
> explore mobile and iOS development from zero. I come from JavaScript, React and
> NestJS and had never written Swift before. I made the design decisions and tested on
> my own phone, but most of the code was written by the AI, and I don't claim to fully
> understand all of it yet.
>
> It is a personal experiment. It is not a portfolio piece, it is not production
> software, and it is not something I'm presenting as my own engineering work.

---

## Table of contents

1. [The idea](#the-idea)
2. [How it works](#how-it-works)
3. [Features](#features)
4. [Project structure](#project-structure)
5. [Architecture](#architecture)
6. [Design decisions](#design-decisions)
7. [Building and running](#building-and-running)
8. [Testing](#testing)
9. [Limitations](#limitations)
10. [Project status](#project-status)
11. [Disclaimer](#disclaimer)

---

## The idea

In Bulgaria, driving on the national road network outside cities requires an
electronic vignette (sold through BG TOLL). Inside a city you usually don't need one,
so it's easy to forget that yours has expired until you're already on the highway.

Vignette Nag fixes that with one simple rule:

| Situation | What the app does |
| --- | --- |
| You leave your home city **without** a valid vignette | A loud, repeating alarm on the iPhone and Apple Watch until you tap **Got it** |
| You leave your home city **with** a valid vignette | One silent notification (can be muted until the vignette expires) |
| Your vignette is about to expire | Reminders 7 days and 1 day before, and when it has expired |

The app runs in the background. You don't need to open it before a drive: iOS wakes
it up when you cross the edge of your city.

---

## How it works

```
 You save your vignette            You set your home city
 (plate, type, start, expiry)      (center from GPS + radius)
            │                                 │
            ▼                                 ▼
   expiry reminders scheduled      iOS watches the circle (CLMonitor)
                                              │
                         you drive out of the circle
                                              │
                         iOS wakes the app in the background
                                              │
                                              ▼
                              ExitHandler asks one rule:
                         "is the vignette valid right now?"
                          │                │                 │
                     no / expired      valid           valid + muted
                          │                │                 │
                  40 alarms, 15 s    1 silent notice      log only
                  apart (≈10 min)
                          │
          "Got it" on phone or Watch, or driving back into the city
                     → the remaining alarms are cancelled
```

1. **The vignette.** You enter the plate, type (weekend, weekly, monthly, quarterly,
   annual), start and expiry. The app suggests an expiry from the type and start, but
   the expiry you save is the source of truth; check it against your BG TOLL
   confirmation.
2. **The home city.** You stand at home, tap "Use my location as city center" and
   choose a radius (0.3–30 km).
3. **Watching.** The circle is registered with iOS region monitoring. iOS does the
   watching with very little battery, even when the app isn't running.
4. **Leaving.** When you cross the edge, iOS relaunches the app in the background and
   hands it the "exit" event. The app checks your vignette at that moment, so it works
   even if the vignette expired while the app was closed.
5. **The alarm.** There is no "real" alarm API for a free sideloaded app, so the alarm
   is a burst of 40 local notifications, 15 seconds apart. They show on the lock screen
   and on the Apple Watch. **Got it** cancels the rest.

---

## Features

- **Vignette screen:** a status card ("Valid, 12 days left" in green, or "Expired" /
  "No vignette" in red), the saved vignette, and an edit sheet.
- **Expiry suggestion** for all five vignette types, in Europe/Sofia time, handling
  month ends, leap years and daylight saving changes.
- **Location permission banner** that explains in plain words what the current
  permission means for the alarm, and opens Settings when "Always" is needed.
- **"Where am I?"** for a one-off GPS fix with coordinates and accuracy.
- **Home city** with center, radius, "Inside / Outside, N km from center", and the
  live state of the background watch.
- **City exit alarm:** a 40-notification burst with a **Got it** button that also
  works on the Apple Watch, and a 30-minute cooldown so GPS jitter at the city edge
  doesn't alarm twice.
- **Valid-exit notice:** one silent notification with a **Mute until expiry** button,
  plus a matching toggle.
- **Expiry reminders:** 7 days and 1 day before (18:00 Sofia time) and at expiry
  (moved to 09:00 if it falls at night).
- **Debug tab:** test notification, start/stop burst, list pending notifications,
  simulate leaving the city, reset the alarm cooldown, and a persistent **event log**
  that shows what happened in the background.

---

## Project structure

```
Package.swift            SwiftPM manifest: the app target + a local package dependency
xtool.yml                Bundle ID, Info.plist path and icon path for xtool
Resources/Info.plist     App name and location permission texts
Resources/AppIcon.svg    App icon source (vector), rendered to AppIcon.png
Sources/VignetteNag/     The iOS app (SwiftUI, Core Location, UserNotifications)
VignetteCore/            Local Swift package, Foundation only, with unit tests
  Sources/VignetteCore/  Pure logic: vignette dates, exit rule, reminders, geometry
  Tests/                 Swift Testing unit tests (run on Linux)
```

There is no Xcode project. The app is built with [xtool](https://github.com/xtool-org/xtool),
which builds and installs iOS apps from Linux (here: Ubuntu in WSL on Windows).

### Why two modules?

| | `VignetteCore` | `VignetteNag` (the app) |
| --- | --- | --- |
| Depends on | Foundation only | SwiftUI, UIKit, Core Location, UserNotifications |
| Runs on | Linux, macOS, iOS | iOS only |
| Contains | Rules and math | Screens, services, Apple frameworks |
| Tested by | `swift test` on Linux | Hand testing on the iPhone |

Everything that can be decided without iOS (dates, the exit rule, reminder times,
distances) lives in `VignetteCore`, so it can be unit-tested without a Mac or a phone.

---

## Architecture

### VignetteCore (pure logic)

| File | Purpose |
| --- | --- |
| `Vignette.swift` | The vignette model and `status(at:)`: not started, valid with days left, or expired |
| `VignetteType.swift` | The five types and `suggestedExpiry(type:start:)` |
| `VignetteTimeZone.swift` | Europe/Sofia time zone and calendar used for all vignette dates |
| `ExitDecision.swift` | `exitDecision(...)`: alarm, cooldown, notify or quiet |
| `Reminders.swift` | `reminders(for:now:)`: which expiry reminders to schedule and when |
| `CityCircle.swift` | The home city circle, haversine distance and `contains(...)` |
| `LogEntry.swift` | Event log entries and the 200-entry limit |

### The app

| File | Purpose |
| --- | --- |
| `VignetteNagApp.swift`, `AppDelegate.swift` | Entry point. The AppDelegate sets up every service at each launch, including background launches |
| `VignetteStore.swift`, `CityStore.swift` | Save the vignette and the city as JSON in UserDefaults |
| `AlarmService.swift` | Notifications: permission, the burst, the valid-exit notice, reminders, and the notification delegate (Got it / Mute) |
| `LocationService.swift` | Location permission, Precise Location, and one-off GPS fixes |
| `CityMonitor.swift` | Wraps `CLMonitor`: watches the city circle and reports exits and entries |
| `ExitHandler.swift` | Reacts to a city exit (real or simulated) using `exitDecision` |
| `EventLog.swift` | Persistent event log (JSON file) plus `Logger` output |
| `VignetteTab.swift`, `HomeCitySection.swift`, `DebugTab.swift`, ... | SwiftUI screens and rows |

### Patterns used

- **Services are `@MainActor` singletons**, created at launch from the AppDelegate,
  because a background relaunch shows no screen and runs no SwiftUI views.
- **UI state uses `@Observable`**, so views redraw by themselves when a service changes.
- **Delegate callbacks from Apple frameworks are `nonisolated`.** They copy plain values
  and hop to the main actor, which keeps Swift 6 strict concurrency happy.
- **No `print()`.** A sideloaded app has no visible console, so diagnostics go to
  `Logger` (readable with `idevicesyslog`) and to the in-app event log.

---

## Design decisions

- **One car, one home city.** Several cars and cities are left for a possible
  version 2.
- **The expiry date is the source of truth.** Only the weekend rule (Friday 12:00 to
  Sunday 23:59) is treated as confirmed; the other types are simple durations, and the
  user is asked to check the expiry against the official confirmation.
- **The circle is always watched, and the decision is made at the moment of leaving.**
  This catches a vignette that expired while the app was closed.
- **The alarm is a notification burst.** Time-Sensitive notifications and Critical
  Alerts need a paid developer account, and this project uses free signing only.
- **Region monitoring uses `CLMonitor`** (iOS 17). At launch, an existing circle is
  kept rather than re-added, so a pending "exit" event isn't lost. Exits in the first
  60 seconds after the circle changes are ignored.
- **Coming back into the city stops a running alarm**, and the 30-minute cooldown
  prevents a second alarm from edge jitter.
- **Haversine distance** treats Earth as a sphere (about 0.5% error), which is
  plenty for a city-sized circle.

---

## Building and running

### Requirements

- Linux (or WSL) with [xtool](https://github.com/xtool-org/xtool) set up, including an
  iOS SDK.
- Swift 6 toolchain (the package uses Swift 6 language mode with strict concurrency).
- An iPhone on iOS 17 or later, connected by USB, plus a free Apple ID for signing.

### Commands

| What | Command |
| --- | --- |
| Compile check (no phone needed) | `xtool dev build` |
| Build and install on the iPhone | `xtool dev` |
| Logic tests (no phone needed) | `cd VignetteCore && swift test` |
| Live device logs | `idevicesyslog -m VignetteNag` |
| Is the phone visible? | `xtool devices` |
| Re-render the app icon after editing the SVG | `rsvg-convert Resources/AppIcon.svg -o Resources/AppIcon.png` (needs `librsvg2-bin`) |

Run `swift test` inside `VignetteCore`, not in the project root. The root package is
the iOS app, which can't be built for Linux.

### First run on the phone

1. Trust the developer certificate: **Settings → General → VPN & Device Management**.
2. Allow notifications when asked.
3. On the Vignette tab, add your vignette.
4. Tap the location banner and allow location; then set it to **Always** in Settings.
5. At home, tap **Use my location as city center** and choose a radius.

### Free signing limits

- The app stops opening **7 days** after each install; reinstall with `xtool dev`.
- At most 3 sideloaded apps and 10 new app IDs per week.
- No paid-only capabilities (Push, Time-Sensitive, Critical Alerts, App Groups, iCloud).

---

## Testing

**Unit tests** (`VignetteCore/Tests`, Swift Testing) cover:

- expiry suggestions: weekend rule, month ends, leap years, daylight saving weeks
- vignette status at the exact start and expiry moments
- the exit rule: no vignette, expired, not started, valid, muted, cooldown edges
- reminder times: 18:00 across the clock change, the night rule, skipped reminders
- distances: known geometry, real Bulgarian city distances, the date line, the circle edge
- the event log limit and JSON round trips

**On the phone**, background behavior can't be checked with a debugger, so:

- the **Debug tab** can simulate a city exit using the real rule and the saved vignette;
- the **event log** records launches (including background launches), exits, entries,
  alarms, permission changes and reminders;
- `idevicesyslog -m VignetteNag` shows `Logger` output while the phone is plugged in.

---

## Limitations

- **Region monitoring is not instant.** iOS may report an exit a few hundred meters
  and a few minutes after you actually cross the edge.
- **Notifications reach the Apple Watch only while the iPhone is locked.**
- **"Always" location permission is required** for the background alarm. With "While
  Using", it only works while the app is open.
- **Precise Location must be on**, otherwise the city edge can't be detected reliably.
- **At most 64 pending notifications** per app. The burst (40) plus reminders stays
  under that.
- **No connection to BG TOLL.** The app doesn't check your vignette online; it only
  knows what you entered.

---

## Project status

| Area | Status |
| --- | --- |
| Vignette screen, storage, status card | Done, tested on the phone |
| Notifications, alarm burst, Got it (phone + Watch) | Done, tested on the phone |
| Event log and Debug tab | Done, tested on the phone |
| Location permission and "Where am I?" | Done, tested on the phone |
| Home city circle, exit handler, background monitoring | Done, unit-tested and walk-tested (300 m circle) |
| Expiry reminders | Done, unit-tested; phone testing in progress |
| App icon | Done |
| Real drive test and tuning | Not done yet |

Ideas for a possible version 2: a spoken warning through the car speakers, several
cars and cities, a "Buy vignette" link to the official site, a Bulgarian translation,
and a home screen widget.

---

## Disclaimer

This is an unofficial personal project. It is not affiliated with BG TOLL, the
Bulgarian government or Apple. It is not legal advice and may be wrong or miss an
exit. Always make sure you have a valid vignette through the official channels; you
are responsible for your own vignette.
