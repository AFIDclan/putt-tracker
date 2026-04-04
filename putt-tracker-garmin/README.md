# Putt Tracker – Garmin Connect IQ

A watch app for the **Garmin Vivoactive 6** (and compatible round-screen Garmin watches)
that lets you record disc golf putting batches directly from your wrist.

---

## App Flow

```
[Makes View]  →  [Distance View]  →  [Confirm View]  →  (loop back to Makes)
```

### Makes View
- Shows a large make counter (0 – batchSize, default batchSize = 10)
- **Swipe UP** or tap top-third of screen → +1 make (wraps from 0 to batchSize)
- **Swipe DOWN** or tap bottom-third → −1 make
- **Tap middle** or press SELECT button → advance to Distance screen
- Bottom shows running session summary (# batches, overall %)

### Distance View
- Cycles through preset distances: 10, 15, 20, 25, 30, 40, 50, 60 ft
- Same swipe/tap controls
- Shows the makes from the current batch at the bottom as a reminder

### Confirm View
- Shows the batch summary with colour-coded make %
- Press **SELECT** → logs the batch and returns to Makes screen
- Press **BACK** → returns to Distance screen to adjust

---

## Building & Installing (without the Connect IQ Store)

### 1 – Install the Connect IQ SDK

1. Download [Garmin Connect IQ SDK Manager](https://developer.garmin.com/connect-iq/sdk/)
2. Run SDK Manager → install the latest SDK + the **Vivoactive 6** device definition
3. Note your SDK path, e.g. `C:\Users\Sean\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-7.x.x`

### 2 – Create a developer key (one-time)

```powershell
# In the SDK's bin folder:
.\monkeyc.exe --generate-build-key "C:\Users\Sean\.garmin\developer_key"
```

Or use VS Code with the **Monkey C** extension which does this for you via the UI.

### 3 – Build the .PRG file

```powershell
$sdk = "C:\Users\Sean\AppData\Roaming\Garmin\ConnectIQ\Sdks\connectiq-sdk-win-7.x.x"
$key = "C:\Users\Sean\.garmin\developer_key.der"

& "$sdk\bin\monkeyc.exe" `
    --manifest "c:\git\putt-tracker-garmin\manifest.xml" `
    --output   "c:\git\putt-tracker-garmin\PuttTracker.prg" `
    --device   vivoactive6 `
    --sdk      "$sdk" `
    --private-key "$key" `
    --warn-unused `
    "c:\git\putt-tracker-garmin\source\*.mc"
```

This produces `PuttTracker.prg`.

### 4 – Sideload onto the watch (USB cable)

1. Connect your Vivoactive 6 to your PC via USB.
2. It mounts as a drive (e.g. `D:\`).
3. Copy `PuttTracker.prg` to `D:\GARMIN\APPS\`.
4. Safely eject the watch.
5. The app will appear in **Apps & Widgets** on the watch.

### 5 – Sideload via Bluetooth (no cable)

Garmin supports sideloading via the **Connect IQ Developer App** on your phone:

1. Install **Connect IQ** app on your phone (separate from Garmin Connect).
2. Enable developer mode: long-press the app icon → Settings → Developer Mode.
3. In the SDK, run the **Connect IQ Device Simulator** or start a `connectiq` local server.
4. Use the Connect IQ app's **Sideloading** feature to push the `.prg` directly to your
   watch over Bluetooth.
   
Alternatively, the `monkeyc` CLI has a `--do-not-optimize` + simulator option, but for real
hardware USB is the most reliable path.

---

## VS Code Setup (recommended for editing)

1. Install the [Monkey C](https://marketplace.visualstudio.com/items?itemName=garmin.monkey-c) extension.
2. Open `c:\git\putt-tracker-garmin` as the workspace root.
3. Press **F5** to run in the simulator (select Vivoactive 6 when prompted).
4. The extension handles keygen and building automatically.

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
