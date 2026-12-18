# TwinPods

A lightweight **macOS Menu Bar** app for playing audio through multiple output devices (including Bluetooth headphones and speakers) simultaneously—with a clean, simple interface.

TwinPods uses macOS's built-in **Core Audio** framework to automatically create and manage a *Multi-Output Device*, so you don't have to set it up manually in *Audio MIDI Setup*.

## Key Features
- **Menu Bar App:** Runs as a lightweight icon in the top macOS Menu Bar and stays hidden from the Dock.
- **Automatic Device Detection:** Lists all connected audio output devices (speakers, wired headphones, Bluetooth earphones).
- **Instant Multi-Output:** Combines 2 or more audio devices in one click with *drift compensation* enabled for better sync.
- **Master Volume Control:** Adjusts the volume of all selected devices directly from an in-app slider (handy since macOS keyboard volume keys are disabled in *Multi-Output* mode).
- **Clean Teardown:** Automatically removes the temporary *Multi-Output Device* when stopped or when you quit the app.

## Requirements
- **macOS** with SwiftUI `MenuBarExtra` support (macOS 13 Ventura or later)
- **Xcode** (to build from source)
- At least 2 audio output devices (Bluetooth or wired)

## Getting Started & Build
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

### Installing to Applications
1. In Xcode, press `Cmd + B` to build the project.
2. Go to **Product → Show Build Folder in Finder**.
3. Open **`Products → Debug`** (or `Release`).
4. Drag `TwinPods.app` into your **`/Applications`** folder.
5. *(Optional)* Add `TwinPods.app` under **System Settings → General → Login Items & Extensions → Open at Login** to launch it automatically at startup.

## Usage
1. Click the **TwinPods** icon in the top-right Menu Bar.
2. Toggle on at least **2 audio devices** (click **Muat Ulang** / Refresh if a device was just connected).
3. Click **Putar Bersama** (Play Together).
4. Use the **Volume** slider inside the popover to control output level.
5. Click **Hentikan** (Stop) when finished to clean up the Multi-Output device, or **Keluar** (Quit) to close the app.

## Technical Notes
- **Bluetooth Latency:** Pairing two Bluetooth devices with different brands or codecs may introduce slight audio delay between them due to macOS Bluetooth protocol limitations.
- **Main Sub-Device:** The first selected device in the list acts as the *main sub-device*, while all additional devices run with *drift compensation* enabled.

## Roadmap
- [ ] Individual volume sliders per connected device
- [ ] Automatic live listener for device connect/disconnect events
- [ ] Saved favorite device presets

## License
Free to use and modify for personal projects and learning.