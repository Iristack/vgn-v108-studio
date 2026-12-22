# V108 Studio

[![简体中文](docs/zh-CN.svg)](README.md) [![English (current)](docs/en-active.svg)](README.en.md)

> [!WARNING]
> **This unofficial tool can brick your keyboard. Use it at your own risk.**
>
> V108 Studio writes key mappings directly to the keyboard. Firmware differences, interrupted writes, or invalid settings can disable keys, make the keyboard unrecognizable to your Mac, or leave it unusable. **A backup does not guarantee recovery.**
>
> **If your keyboard is bricked, settings are lost, or a restore fails, you are responsible for troubleshooting, recovery, and arranging repairs with the manufacturer. The maintainers do not provide unbricking, repair, or data recovery services.** If you cannot accept these risks, do not write to the keyboard.

V108 Studio is a macOS keymap editor for the **VGN V108**. Select a key on the keyboard layout, turn the backlight dial into a volume control, or check battery levels on your desktop and in the menu bar. Saved mappings keep working after you quit. Battery monitoring and alerts require the app to stay open.

[Compatibility](#compatibility) · [Build from source](#build-from-source) · [Your first remap](#your-first-remap) · [Backups and recovery](#backups-and-recovery) · [MIT license](LICENSE)

## Interface preview

The current app interface is in Simplified Chinese. This guide includes the Chinese labels for key controls so you can find them in the app. The screenshots below were rendered offline with sample mappings, a simulated 76% battery reading, and an example timestamp. Opening the app or editing a draft does not write to the keyboard.

![V108 Studio keyboard layout with clockwise dial rotation assigned to Volume Up](docs/v108-studio.png)

## Use the dial for volume

Select the base layer (**基础**). Below the keyboard diagram, select each dial action and assign its function under Media (**媒体**).

| Dial action | Function |
| --- | --- |
| Counterclockwise (逆时针) | Volume down (减小音量) |
| Press (按下) | Toggle mute (静音切换) |
| Clockwise (顺时针) | Volume up (增大音量) |

Review the changes before writing. In this example, pressing the dial already toggles mute, so only the two rotation directions need to change. If other keys appear in the list, return to the editor and check the draft.

<img src="docs/review.png" alt="Confirmation showing only the two dial directions changing from backlight to volume control" width="642">

## Assign a shortcut

To make the Menu key copy text, select it on the keyboard diagram. Open Shortcuts (**组合键**), check Command, choose C, then click Assign to selected key (**分配给所选键**). The change stays in your draft until you write it.

![Assigning Left Command plus C to the Menu key](docs/combo.png)

## Desktop battery card

<img src="docs/desktop-card.png" alt="Desktop card showing a sample battery level of 76% over USB" width="256">

The card shows the battery level, connection type, and last poll time. It starts in the upper-left corner of the desktop, behind ordinary windows. Drag it to move it, double-click to open the editor, or right-click to refresh, configure alerts, or hide the card.

Click the battery button at the top of the main window. Toggle **在桌面显示电量卡片** to show or hide the card, or click **重置位置** to move it back to the current screen. You can also toggle it in the menu bar. V108 Studio draws the card itself, so there is no need to add it through macOS Edit Widgets. Closing the window keeps the card running. Quitting the app removes it.

## Battery monitoring and alerts

<img src="docs/battery.png" alt="Battery settings showing the desktop card enabled, alerts disabled, and a 20% threshold" width="458">

1. Click the battery percentage in the macOS menu bar to see the connection type and last poll time. Choose **立即刷新** to refresh immediately.
2. Open the alert settings from that menu or click the battery button in the main window. Alerts are off by default. Turn on Low battery notifications (**低电量通知**) and grant notification permission when prompted. macOS manages notifications and Input Monitoring separately.
3. Set a whole-number threshold from 1% to 100% with the slider or stepper. Click Done (**完成**) to save it. Click **发送测试通知** to send a test notification. If you previously denied permission, allow notifications under **System Settings → Notifications → V108 Studio**, then enable alerts again in the app.
4. With the default 20% threshold, the first whole percentage that triggers an alert is 19%. Enabling alerts while already below the threshold also triggers one alert. The next alert can fire only after the battery recovers to 23% and drops below 20% again. For other thresholds, the reset point is three percentage points above the threshold, capped at 100%.
5. Closing the main window keeps your draft and the menu bar item. Choose **打开 V108 Studio** to return to the editor. Press ⌘Q to quit and stop monitoring. The app installs no separate background service.

The app polls about every 15 seconds. It checks USB first, then tries a matching 2.4 GHz receiver if the wired device is absent. Sleep, device activity, and configuration writes can delay a poll. Missing readings appear as a dash and never trigger a 0% alert. The percentage comes from the keyboard. The app does not infer charging status. Bluetooth battery reporting is unsupported.

## Optional SideBarKit integration

V108 Studio 1.1.2 includes [SideBarKit SDK 0.3.0](https://github.com/Iristack/SideBarKit/releases/tag/0.3.0) by default. The first build from source requires Swift 6 and network access for SwiftPM. The SDK targets macOS 14 or later. The separately installed public host 0.2.1 requires macOS 26 or later. Without a host, the battery menu stays in the menu bar.

1. Start your trusted `SideBarKitHost.app`. In V108 Studio, click the battery in the main window and open **SideBarKit → 连接设置…**. Alternatively, press **⌘,** in V108 Studio to open a floating connection panel. It stays visible when switching apps in Stage Manager. Choose **在此屏幕打开主窗口** to bring the editor to that display.
2. Click **选择宿主**, select the matching running copy (**运行中**), and verify the path and signature before choosing **信任并连接**. A previously saved path is only a discovery hint.
3. In the host’s App Access panel, verify `local.v108.studio` and its path before allowing access. Check sidebar visibility if the icon remains at the top. Use **找到图标** to locate it across displays. Input Monitoring requires separate macOS approval.
4. The menu bar icon returns when the host goes offline. Reconnection is automatic. **断开连接** pauses reconnection while keeping trust. **重连** resumes it. **忘记宿主** clears the client selection only. Review approvals again after ad hoc signature changes.

The icon shows percentage and progress, turns orange below the threshold and shows a dash for missing readings. Only battery display data and menu contents are shared locally. The host can refresh battery data, toggle the desktop card, configure alerts, open the app or quit. The integration exposes no keymap access, keyboard writes or backup imports.

To build offline without the SDK, run `SIDEBARKIT_ENABLED=0 bash build.sh "cache/standalone/V108 Studio.app"`. This build keeps the native menu bar and desktop card.

## Compatibility

| Item | Current support |
| --- | --- |
| Device | VGN V108, USB VID `391D`, PID `2006` |
| Keymap editing | Wired USB, keyboard in Mac mode, one keyboard at a time |
| Battery | Readings verified over USB and with a 2.4 GHz receiver (`391D:2A02`). Wireless polling remains experimental |
| System | Targets macOS 14.0 or later. Tested on Apple silicon running macOS 26.4 |
| Editable layers | Base and Fn, each with 107 physical keys and three dial actions |
| Assignments | Regular keys, modifiers, single key combinations, media controls, system shortcuts, and selected lighting actions |

The app cannot configure the keyboard over Bluetooth or 2.4 GHz, edit Windows layers, record macros, or update firmware. Compatibility with the V108 Pro and other firmware versions is unverified. Firmware, macOS settings, and the active app can all affect how keys behave.

> **Check the model and firmware before proceeding.** The app sends each modified layer in full. Leave keys with vendor macros or a Device function (**设备功能**) label and a hexadecimal code unchanged. The app blocks replacement of unknown assignments that differ from its built-in reference for that key.

## Download the app

Download the ZIP ending in `macOS-arm64.zip` and the matching `SHA256SUMS.txt` from [GitHub Releases](https://github.com/Iristack/vgn-v108-studio/releases/latest). The app requires macOS 14 or later on Apple silicon. It is ad hoc signed and has not been notarized by Apple. Unzip the app, move it to Applications, and follow [Connection and permissions](#connection-and-permissions).

## Build from source

Install the Xcode Command Line Tools or Xcode with the macOS SDK. The build uses Swift, Clang, and system frameworks. No third-party package manager is required. Run the following commands from the directory containing `build.sh`.

```bash
# Only if the developer tools are missing
xcode-select --install
```

```bash
# Test against a simulated device without keyboard access or permissions
bash build.sh test

# Build and launch the locally signed app
bash build.sh
open "cache/V108 Studio.app"
```

For regular use, keep a single copy of the app in a stable location. The build script uses an ad hoc signature. After rebuilding, macOS may ask you to grant access again.

The build stops if an older app bundle contains keymap files. Use `bash build.sh "cache/clean/V108 Studio.app"` to build in a fresh directory.

### Connection and permissions

1. Put the keyboard in Mac mode and connect it with a data-capable USB cable. Quit any other configuration tools using the keyboard.
2. Launch V108 Studio and click **设置输入监控**. Allow V108 Studio under **System Settings → Privacy & Security → Input Monitoring**. Quit and reopen the app if prompted.
3. Click Read keyboard (**读取键盘**). The **USB 已读取** badge means the last read succeeded. It does not track disconnection in real time.

Without permission, you can explore the built-in example and edit a draft offline. **The offline example does not represent your actual keyboard settings.** If the app reports that your draft and the keyboard started from different settings, save any draft you want to keep before reading again.

## Your first remap

> [!CAUTION]
> **Back up before writing.** Backups contain configuration data only. They do not include firmware. If your Mac can no longer detect the device, the app may be unable to restore it. If a multi-layer write fails midway, previously written layers do not roll back automatically.

1. After a successful read, select **备份与恢复 → 备份已读取的键位** to save the original keymap.
2. Select Base (**基础**) or Fn, then click a key or dial action. The large keycap label identifies the physical key. Smaller labels or icons show alternate assignments. Hover for details.
3. Select a function, or open **组合键**, choose modifiers and a regular key, then click **分配给所选键**. To change only the dial, follow the [volume example](#use-the-dial-for-volume) on the base layer.
4. Orange dots mark draft changes. Undo or redo edits, click **还原此键** to revert one key, or click **全部还原** to discard all draft changes. This last action does not factory-reset the keyboard.
5. Click Write to keyboard (**写入键盘**). Review the layer, physical key, original function, and proposed function for every change. Click **确认写入键盘** to confirm. Keep the cable connected and avoid using the keyboard or other configuration tools during the write.
6. Wait for the app to read back and verify the result. Test the changed keys and your usual shortcuts. If you changed the dial, check volume, mute, and backlighting.

**Mac modifiers**

The physical Alt and Win keys may send Command and Option respectively. Check the mapping read from the device. Changing modifiers can affect app switching and screen locking. The review screen distinguishes left and right modifiers and keys on the main keyboard and numeric keypad. Keep at least one physical Fn key on the base layer.

## Backups and recovery

- Open **备份与恢复 → 打开备份文件夹** to view `~/Library/Application Support/V108 Studio/Backups/`.
- Backups and drafts are 2,600-byte `.bin` files. Keep each matching `.bin.sha256` file. The app requires checksums in its own backup folder. For an external file without a checksum, it warns you before loading the draft and flags the missing checksum again on the review screen. A mismatched checksum blocks import. Load only files from trusted sources.
- A snapshot stores all four Mac keymap pages and the device configuration page. Importing a backup restores only visible assignments on Base and Fn. The keyboard retains its current Fn 2 and Tap layers, hidden slots, and device settings.
- To restore, read the keyboard again. Use Recent backups and drafts (**最近的备份与草稿**) or Load Mac backup (**载入 Mac 备份文件**) to choose a pre-write backup. Loading creates a draft. Review and confirm it before writing.
- Before writing, the app reads twice, compares the keymap with the original, and saves and verifies a backup. It writes only changed layers and checks the device before and after each one. If a later layer fails, earlier layers may already have changed. There is no automatic rollback.
- If the device disconnects or verification fails, stop retrying. Reconnect, read the current settings, and compare them with the pre-write backup. If the app reports an unknown target function, keep the backup and error message. Avoid forcing an import or resetting the keyboard.

## Privacy

V108 Studio uses IOKit to access matching HID devices. It does not install a global keystroke listener or require an account or network service. During wireless polling, it briefly registers a report callback on the matching receiver, parses only the designated battery response, and discards other reports. The app stores the last verification time, configuration digest, mapping counts, battery query results, desktop card position, and notification preferences locally.

**Keep personal backups and drafts out of the repository.** They may contain custom mappings, hidden slots, and device settings. Before reporting an issue, redact usernames, local paths, serial numbers, and other identifying information from screenshots, errors, and logs.

The app builds and verifies a reference keymap in memory from the public layout. It uses that map for offline editing and per-key checks. The source and app packages include no `.bin` files. To recover your own settings, keep a separate backup from your keyboard.

## Development and testing

| File | Responsibility |
| --- | --- |
| `Device.c`, `Device.h` | HID matching, permission checks, and configuration reports |
| `Desktop.swift` | Draggable desktop battery card |
| `Battery.swift`, `BatteryUI.swift` | Battery readings, alert rules, menu bar, and local notifications |
| `Board.swift` | Action codes, snapshot validation, backups, and per-layer writes |
| `Layout.swift` | Physical key coordinates, slot IDs, and dial actions |
| `MacLayout.swift` | In-memory Mac reference keymap and integrity check |
| `Model.swift` | Connection state, drafts, undo, and restore |
| `UI.swift`, `Studio.swift` | SwiftUI views, windows, and application lifecycle |
| `Tests.swift` | Simulated device tests and failure cases |
| `SideBarIntegration.swift` | Host discovery, menu binding and connection settings |
| `build.sh` | Compilation, resource packaging, and local signing |

Run `bash build.sh test` to check editable and protected keys, Fn safeguards, backup round trips, unknown functions, configuration drift, failure handling, battery report parsing, and alert thresholds. After building the app, you can also run the offline UI self-test.

```bash
"cache/V108 Studio.app/Contents/MacOS/V108Studio" \
  --preview --check "$PWD/cache/preview.png"
```

The self-test does not write to a real device. Passing simulated tests cannot guarantee that a particular firmware version supports every action. When reporting an issue, include the app version, macOS version, keyboard model, connection mode, reproduction steps, and error message. Prefer an example that can be reproduced with an offline draft.

### Automated builds and releases

For branch pushes, pull requests, and manual runs, GitHub Actions runs simulated tests, builds the app, checks the signature and bundle contents, and runs the offline UI checks on the extracted app. Build artifacts are available from [Actions](https://github.com/Iristack/vgn-v108-studio/actions/workflows/macos.yml) for seven days.

To publish, update the version in `Info.plist` and the changelog. Once the main branch passes CI, push a new tag such as `v1.1.2` on that commit. The workflow publishes the app ZIP and SHA-256 checksum only when the tag matches `CFBundleShortVersionString` and all checks pass. GitHub also provides source archives.

## License and attribution

[MIT License](LICENSE) · Copyright © 2026 V108 Studio Contributors

V108 Studio is an independent project with no affiliation with VGN. Device names identify compatible hardware.
