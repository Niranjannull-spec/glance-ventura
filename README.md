# Glance for macOS Ventura (unofficial)

An unofficial port of [Glance](https://github.com/jonnyoo/glance), face unlock for Mac by Jonathan Zhou, to **macOS 13 on Intel**. The official app needs macOS 15 or later. If your Mac can run that, use the official app.

Tested on one machine: a MacBook Air (MacBookAir7,2) running macOS 13.7.8 through OpenCore Legacy Patcher. Face registration and lock-screen unlock worked there.

## Security warning

Read the [original warnings](README.upstream.md) first: a webcam is not Face ID, and Glance unlocks by typing your stored password. **This port is weaker than the original:**

- A locally signed app cannot use Keychain items protected by Touch ID or password. The key to your stored password is an ordinary login-keychain item, and only the app itself asks you to authenticate.
- The face model was converted to load on macOS 13. Its accuracy has not been compared with the original, including how reliably it rejects other people.

## Build

You need the Xcode Command Line Tools (`xcode-select --install`) and `Glance.dmg` from the official [1.3 release](https://github.com/jonnyoo/glance/releases/tag/v1.3.0).

```bash
./build-ventura.sh ~/Downloads/Glance.dmg
```

```bash
ditto build/Glance.app /Applications/Glance.app
```

Open it and allow Camera and Accessibility access. After rebuilding, macOS may still show Accessibility as switched on while the app says it is not. Clear the old entry, then allow it again:

```bash
tccutil reset Accessibility com.jonathan.glance
```

## What changed

- `@Observable` replaced with `ObservableObject`, and newer SwiftUI and AVFoundation calls replaced or reimplemented (see `glance/Compat.swift`).
- Longer face-registration timing windows, for Macs that analyze about three frames a second.
- Recognition runs on the CPU.
- Automatic updates removed.
- Some visual effects simplified: no per-row scroll blur, icon animations or HDR edge light, and circular notch corners.

The Xcode project is left from upstream and is not used or tested by this port; build with the script above.

## License and credits

[MIT](LICENSE), © Jonathan Zhou. All credit for Glance goes to the original author and the projects in [its acknowledgements](README.upstream.md#acknowledgements). The face recognition model comes from [InsightFace](https://github.com/deepinsight/insightface), which sets its own terms for its pretrained models.
