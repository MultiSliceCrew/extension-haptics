## extension-haptics

![](https://img.shields.io/github/repo-size/LimeExtensions/extension-haptics) ![](https://badgen.net/github/open-issues/LimeExtensions/extension-haptics) ![](https://badgen.net/badge/license/MIT/green)

A Haxe/[Lime](https://lime.openfl.org) extension that implements Haptic Feedback effects on Android and iOS Devices.

### Installation

You can install it through `Haxelib`
```bash
haxelib install extension-haptics
```
Or through `Git`, if you want the latest updates
```bash
haxelib git extension-haptics https://github.com/MultiSliceCrew/extension-haptics.git
```

## Usage

```haxe
import extension.haptics.Haptic;

// Initialize the haptic system
Haptic.initialize();

// Trigger a oneshot vibration
Haptic.vibrateOneShot(0.5, 0.75); // 0.5 seconds duration, 75% intensity

// Trigger a pattern vibration
Haptic.vibratePattern([0.2, 0.4, 0.2], [1.0, 0.5, 0.8]); // Durations and amplitudes

// Dispose of the haptic system
Haptic.dispose();
```

### Feedback presets

```haxe
Haptic.impact(LIGHT);
Haptic.impact(HEAVY, 0.7);
Haptic.selection();
Haptic.notification(SUCCESS);
Haptic.notification(ERROR);
```

- `impact` styles are `LIGHT`, `MEDIUM`, `HEAVY`, `SOFT` and `RIGID`.
- On iOS these use the system feedback generators.
- On Android they use the predefined click, tick and heavy click effects (Android 10 and newer), with a short vibration on older versions.

### More controls

- `Haptic.cancel()` stops the current vibration.
- `Haptic.isSupported()` tells if the device can vibrate.
- `Haptic.hasAmplitudeControl()` tells if the strength can be changed.
- `Haptic.enabled` turns every effect off, and `Haptic.intensity` scales every effect from `0` to `1`.

On other platforms the effects use `lime.ui.Haptic` when the Lime in use has it (the `lime_haptic` define), for example `navigator.vibrate` on HTML5.

## Licensing

**extension-haptics** is made available under the **MIT License**. Check [LICENSE](./LICENSE) for more information.
