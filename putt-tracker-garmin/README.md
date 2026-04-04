# Putt Tracker – Garmin Connect IQ

Companion watch app for the **Garmin Vivoactive 6**. Start a session from the phone app, then count makes and submit batches from your wrist. Batches sync to the phone automatically over Bluetooth via Garmin Connect Mobile.

---

## App Flow

```
[Wait Screen]  →  (phone sends start_session)  →  [Makes Screen]  →  (tap SUBMIT)  →  (loop)
                                                        ↕ side button
                                                   [Exit Screen]
```

### Wait Screen
Shown on launch. Displays "Open Putt Tracker on your phone & start a session to sync." Pressing the side button exits the app. The watch has no standalone mode — a session must be started from the phone.

### Makes Screen
- Large make counter (0 – batchSize), colour-coded: white < 50%, yellow ≥ 50%, green ≥ 70%
- **Swipe UP** → +1 make (wraps batchSize → 0)
- **Swipe DOWN** → −1 make (wraps 0 → batchSize)
- **Tap anywhere** (except the Submit bar) → +1 make
- **Tap the green SUBMIT bar** (bottom ~86px) → commits the batch and sends it to the phone
- **Side button** → opens the Exit screen
- Running batch count and overall make % shown when at least one batch is logged

### Exit Screen
- **Tap BACK** or press the side button → return to Makes screen
- **Tap EXIT APP** (red bar) → exits the watch app; the phone session keeps running

---

## Phone → Watch Messages

The phone app sends JSON messages via Garmin Connect Mobile:

| `type`            | Effect                                           |
|-------------------|--------------------------------------------------|
| `start_session`   | Resets the session model and navigates to Makes  |
| `sync_batch_size` | Updates `batchSize` mid-session; clamps makes    |

The watch sends back `{ "type": "batch", "makes": N, "throws": N }` on each SUBMIT tap.

---

## Building

The source lives in `putt-tracker-garmin/` inside the main repo.

### 1 – Install the Connect IQ SDK

1. Download the [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/)
2. Install the latest SDK + the **Vivoactive 6** device definition

### 2 – Generate a developer key (one-time)

```powershell
& "$sdk\bin\monkeyc.bat" --generate-build-key developer_key
```

The key is gitignored — don't commit it.

### 3 – Build

```powershell
$sdk = "$env:APPDATA\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-<version>"
& "$sdk\bin\monkeyc.bat" --jungle monkey.jungle `
    --output PuttTracker.prg `
    --device vivoactive6 `
    --private-key developer_key
```

### 4 – Sideload onto the watch

**USB:** Copy `PuttTracker.prg` to `GARMIN\APPS\` on the watch's mass-storage drive.

**Bluetooth:** Use the Connect IQ app on your phone with Developer Mode enabled to push the `.prg` wirelessly.

---

## VS Code

Install the [Monkey C](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c) extension, open this folder as the workspace root, and press **F5** to run in the simulator.

---

## Customising batchSize

Edit `PuttTrackerApp.mc`, line:
```java
var batchSize as Lang.Number = 10;
```
Change `10` to whatever default you want. You could also add a settings screen later using
`Toybox.Application.Properties` to persist this to the watch's settings storage.

---

## Future ideas

- Add a Settings page (batchSize, preferred distances)
- Sync batches to the phone app via BLE `Communications.transmit()`  
  (requires a matching Bluetooth plugin in the Flutter app)
- Display a session graph on the watch itself using `dc.drawArc()`
