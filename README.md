# TwinPods

A lightweight **macOS Menu Bar** app to play audio through multiple external output devices (Bluetooth headphones, TWS, speakers, or wired headsets) at the same time.

<img width="293" height="293" alt="TwinPods-icon" src="https://github.com/user-attachments/assets/821b2fe9-7a60-4d6e-8135-39ba0b1a75ce" />
<img width="386" height="293" alt="image" src="https://github.com/user-attachments/assets/2d9f0595-052d-496f-9168-651d3e156e52" />

## Features
- **Menu Bar App:** Lives in the top Menu Bar (`shareplay` when active, `shareplay.slash` when idle) and stays hidden from the Dock.
- **External Devices Only:** Automatically hides built-in Mac speakers and old aggregate devices.
- **Per-Device or Master Volume:** Toggle **Adjust volume per device** to control each device individually (with sample rate and volume %), or uncheck to use one **Master Volume** slider.

## Download & Install
1. Download the latest `TwinPods.zip` from [GitHub Releases](https://www.google.com/search?q=https%3A%2F%2Fgithub.com%2Fstnrdyha%2FTwinPods%2Freleases%2Flatest).
2. Unzip and drag **`TwinPods.app`** into **`/Applications`**.
3. If macOS blocks the first launch, right-click **`TwinPods.app` → Open**, or run:
   ```bash
   xattr -cr /Applications/TwinPods.app
   ```
4. *(Optional)* Add it under **System Settings → General → Login Items & Extensions → Open at Login**.

## Usage
1. Click the **TwinPods** icon in the Menu Bar.
2. Check at least **2 devices** (click **Refresh** if a device was just connected).
3. Click **Play Together**.
4. Adjust levels using the per-device sliders or **Master Volume**.
5. Click **Stop** to disconnect the Multi-Output device, or **Quit** to close the app.

## Build from Source
1. **Clone the repository:**
   ```bash
   git clone https://github.com/stnrdyha/TwinPods.git
   cd TwinPods
   ```
2. **Open in Xcode:** Open the `.xcodeproj` file inside the project folder.
3. **Verify target settings:**
   - **Signing & Capabilities:** Remove *App Sandbox* so the app is allowed to create an *Aggregate / Multi-Output Device*.
   - **Info:** Set `Application is agent (UIElement)` to `YES` to hide the app icon from the Dock.
4. **Build & Run:** Press `Cmd + R` to launch the app directly from Xcode.

## Notes
- Mixing two Bluetooth devices from different brands or codecs may introduce slight audio delay due to macOS Bluetooth limitations.
- Requires **macOS 13 Ventura** or later.

## License
[MIT License](https://www.google.com/search?q=LICENSE)
