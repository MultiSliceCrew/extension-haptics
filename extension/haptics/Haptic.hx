package extension.haptics;

#if android
import extension.haptics.android.HapticAndroid;
#elseif ios
import extension.haptics.ios.HapticIOS;
#end

enum abstract HapticImpact(Int) from Int to Int
{
	var LIGHT = 0;
	var MEDIUM = 1;
	var HEAVY = 2;
	var SOFT = 3;
	var RIGID = 4;
}

enum abstract HapticNotification(Int) from Int to Int
{
	var SUCCESS = 0;
	var WARNING = 1;
	var ERROR = 2;
}

enum abstract HapticPrimitive(Int) from Int to Int
{
	var CLICK = 1;
	var THUD = 2;
	var SPIN = 3;
	var QUICK_RISE = 4;
	var SLOW_RISE = 5;
	var QUICK_FALL = 6;
	var TICK = 7;
	var LOW_TICK = 8;
}

/**
 * Short feedback types that match what the system uses for its own buttons and gestures.
 * The values are Android's `HapticFeedbackConstants`.
 */
enum abstract HapticFeedback(Int) from Int to Int
{
	var LONG_PRESS = 0;
	var VIRTUAL_KEY = 1;
	var KEYBOARD_TAP = 3;
	var CLOCK_TICK = 4;
	var CONTEXT_CLICK = 6;
	var KEYBOARD_RELEASE = 7;
	var TEXT_HANDLE_MOVE = 9;
	var GESTURE_START = 12;
	var GESTURE_END = 13;
	var CONFIRM = 16;
	var REJECT = 17;
	var TOGGLE_ON = 21;
	var TOGGLE_OFF = 22;
	var DRAG_START = 25;
	var SEGMENT_TICK = 26;
	var SEGMENT_FREQUENT_TICK = 27;
}

typedef HapticStep =
{
	var primitive:HapticPrimitive;
	@:optional var scale:Float;
	@:optional var delay:Float;
}

/**
 * This class provides a cross-platform interface for haptic feedback functionality.
 */
class Haptic
{
	public static var enabled:Bool = true;

	public static var intensity:Float = 1;

	public static var minInterval:Float = 0;

	public static var rumbling(default, null):Bool = false;

	static var lastPlayed:Map<String, Float> = [];

	static var lastAny:Float = -1;

	/**
	 * Returns true and remembers the time when `key` has not played in the last `interval` seconds.
	 * Use it to keep fast repeated feedback, like one per note, from piling up.
	 */
	public static function throttled(key:String, interval:Float):Bool
	{
		final now = haxe.Timer.stamp();
		final last = lastPlayed.get(key);
		if (last != null && now - last < interval)
			return false;
		lastPlayed.set(key, now);
		return true;
	}

	static function gate():Bool
	{
		if (!enabled || intensity <= 0)
			return false;
		if (minInterval <= 0)
			return true;
		final now = haxe.Timer.stamp();
		if (lastAny >= 0 && now - lastAny < minInterval)
			return false;
		lastAny = now;
		return true;
	}

	/**
	 * Plays a chain of primitives. Android 12+ uses the real primitives when the device has them,
	 * everything else gets a close waveform.
	 */
	public static function compose(steps:Array<HapticStep>):Void
	{
		if (!gate() || steps == null || steps.length == 0)
			return;
		#if android
		final ids:Array<Int> = [for (step in steps) step.primitive];
		var supported = true;
		for (id in ids)
			if (!HapticAndroid.isPrimitiveSupported(id))
			{
				supported = false;
				break;
			}
		if (supported)
		{
			HapticAndroid.vibratePredefined(ids, [for (step in steps) scaled(step.scale ?? 1)], [for (step in steps) Math.floor((step.delay ?? 0) * 1000)]);
			return;
		}
		#end
		final fallback = HapticPattern.fromSteps(steps);
		patternRaw(fallback.durations, fallback.amplitudes, fallback.sharpnesses);
	}

	public static function primitive(type:HapticPrimitive, scale:Float = 1):Void
	{
		compose([{primitive: type, scale: scale}]);
	}

	public static function isPrimitiveSupported(type:HapticPrimitive):Bool
	{
		#if android
		return HapticAndroid.isPrimitiveSupported(type);
		#elseif ios
		return HapticIOS.isSupported();
		#else
		return false;
		#end
	}

	/**
	 * Starts a vibration that keeps going until `stopRumble` or `cancel`.
	 * `pulse` above zero makes it beat on and off every `pulse` seconds.
	 */
	public static function startRumble(amplitude:Float = 0.6, sharpness:Float = 0.3, pulse:Float = 0):Void
	{
		if (!enabled || intensity <= 0)
			return;
		final level = scaled(amplitude);
		if (level <= 0)
		{
			stopRumble();
			return;
		}
		rumbling = true;
		#if android
		final amp = Math.floor(Math.max(1, Math.min(255, level * 255)));
		if (pulse > 0)
		{
			final ms = Math.floor(Math.max(10, pulse * 1000));
			HapticAndroid.vibrateRepeating([0, ms, ms], [0, amp, 0], 1);
		}
		else
			HapticAndroid.vibrateRepeating([0, 1000], [0, amp], 1);
		#elseif ios
		if (pulse > 0)
		{
			final durations:Array<Float> = [];
			final amplitudes:Array<Single> = [];
			final sharpnesses:Array<Single> = [];
			var time = 0.0;
			while (time < 30)
			{
				durations.push(pulse);
				amplitudes.push(level);
				sharpnesses.push(sharpness);
				durations.push(pulse);
				amplitudes.push(0);
				sharpnesses.push(sharpness);
				time += pulse * 2;
			}
			HapticIOS.vibratePattern(durations, amplitudes, sharpnesses);
		}
		else
			HapticIOS.vibrateOneShot(30, level, Math.max(0, Math.min(1, sharpness)));
		#elseif lime_haptic
		lime.ui.Haptic.vibrate(30, level);
		#end
	}

	public static function stopRumble():Void
	{
		if (!rumbling)
			return;
		rumbling = false;
		cancel();
	}

	/**
	 * Plays an Apple AHAP pattern. iOS plays it natively, other platforms convert it to a waveform.
	 */
	public static function playAhap(json:String):Void
	{
		if (!gate() || json == null || json.length == 0)
			return;
		#if ios
		HapticIOS.vibratePatternFromData(haxe.io.Bytes.ofString(json));
		#else
		final pattern = HapticAhap.parse(json);
		patternRaw(pattern.durations, pattern.amplitudes, pattern.sharpnesses);
		#end
	}

	static inline function scaled(amplitude:Float):Float
	{
		final value = amplitude * intensity;
		return value < 0 ? 0 : (value > 1 ? 1 : value);
	}

	/**
	 * Initializes the haptic system for the current platform.
	 * 
	 * This method delegates to the platform-specific implementation:
	 * - Android: Calls `HapticAndroid.initialize()`.
	 * - iOS: Calls `HapticIOS.initialize()`.
	 */
	public static function initialize():Void
	{
		#if android
		HapticAndroid.initialize();
		#elseif ios
		HapticIOS.initialize();
		#end
	}

	/**
	 * Disposes of the haptic system for the current platform.
	 * 
	 * This method delegates to the platform-specific implementation:
	 * - Android: Calls `HapticAndroid.dispose()`.
	 * - iOS: Calls `HapticIOS.dispose()`.
	 */
	public static function dispose():Void
	{
		#if android
		HapticAndroid.dispose();
		#elseif ios
		HapticIOS.dispose();
		#end
	}

	/**
	 * Triggers a one-shot vibration with the specified duration, amplitude, and sharpness.
	 * 
	 * This method converts the platform-agnostic inputs into platform-specific formats:
	 * - Android: Converts duration to milliseconds and amplitude to a scale of 1-255.
	 * - iOS: Uses duration in seconds, amplitude and sharpness as floats between 0 and 1.
	 * 
	 * @param duration The duration of the vibration in seconds (platform-agnostic).
	 * @param amplitude The intensity of the vibration (0.0 to 1.0).
	 * @param sharpness The sharpness of the vibration (0.0 to 1.0, iOS only).
	 */
	public static function vibrateOneShot(duration:Float, amplitude:Float, sharpness:Float):Void
	{
		if (!gate())
			return;
		if (HapticGamepad.mirror)
			HapticGamepad.oneShot(duration, scaled(amplitude), sharpness);
		amplitude = scaled(amplitude);
		#if android
		HapticAndroid.vibrateOneShot(Math.floor(duration * 1000), Math.floor(Math.max(1, Math.min(255, amplitude * 255))));
		#elseif ios
		HapticIOS.vibrateOneShot(duration, Math.max(0, Math.min(1, amplitude)), Math.max(0, Math.min(1, sharpness)));
		#elseif lime_haptic
		lime.ui.Haptic.vibrate(duration, amplitude);
		#end
	}

	/**
	 * Triggers a pattern vibration defined by arrays of durations, amplitudes, and sharpness values.
	 * 
	 * This method converts the platform-agnostic inputs into platform-specific formats:
	 * - Android: Converts durations to milliseconds and amplitudes to a scale of 1-255.
	 * - iOS: Uses durations in seconds and amplitudes and sharpness values as floats between 0 and 1.
	 * 
	 * @param durations An array of vibration durations in seconds (platform-agnostic).
	 * @param amplitudes An array of vibration intensities (0.0 to 1.0).
	 * @param sharpnesses An array of vibration sharpness values (0.0 to 1.0, iOS only).
	 */
	public static function vibratePattern(durations:Array<Float>, amplitudes:Array<Float>, sharpnesses:Array<Float>):Void
	{
		if (!gate())
			return;
		patternRaw(durations, amplitudes, sharpnesses);
	}

	@:allow(extension.haptics)
	static function patternRaw(durations:Array<Float>, amplitudes:Array<Float>, sharpnesses:Array<Float>):Void
	{
		if (!enabled || intensity <= 0 || durations.length == 0)
			return;
		amplitudes = [for (a in amplitudes) scaled(a)];
		if (HapticGamepad.mirror)
			HapticGamepad.pattern(durations, amplitudes, sharpnesses);
		#if android
		final intTimings:Array<Int> = [0]; // The first element is the delay.

		for (i in 0...durations.length)
			intTimings.push(Math.floor(durations[i] * 1000));

		final intAmplitudes:Array<Int> = [0]; // Since the first element is the delay, it won't have an amplitude.

		for (i in 0...amplitudes.length)
			intAmplitudes.push(amplitudes[i] <= 0 ? 0 : Math.floor(Math.max(1, Math.min(255, amplitudes[i] * 255))));

		HapticAndroid.vibratePattern(intTimings, intAmplitudes);
		#elseif ios
		final singleAmplitudes:Array<Single> = [];

		for (i in 0...amplitudes.length)
			singleAmplitudes[i] = (amplitudes[i] : Single);

		final singleSharpnesses:Array<Single> = [];

		for (i in 0...sharpnesses.length)
			singleSharpnesses[i] = (sharpnesses[i] : Single);

		HapticIOS.vibratePattern(durations, singleAmplitudes, singleSharpnesses);
		#elseif lime_haptic
		lime.ui.Haptic.vibratePattern(durations, amplitudes);
		#end
	}

	public static function cancel():Void
	{
		rumbling = false;
		if (HapticGamepad.mirror)
			HapticGamepad.stop();
		#if android
		HapticAndroid.cancel();
		#elseif ios
		HapticIOS.cancel();
		#elseif lime_haptic
		lime.ui.Haptic.cancel();
		#end
	}

	public static function isSupported():Bool
	{
		#if android
		return HapticAndroid.hasVibrator();
		#elseif ios
		return HapticIOS.isSupported();
		#elseif lime_haptic
		return lime.ui.Haptic.supported;
		#else
		return false;
		#end
	}

	public static function hasAmplitudeControl():Bool
	{
		#if android
		return HapticAndroid.hasAmplitudeControl();
		#elseif ios
		return HapticIOS.isSupported();
		#else
		return false;
		#end
	}

	public static function impact(style:HapticImpact = MEDIUM, strength:Float = 1):Void
	{
		if (!gate())
			return;
		if (HapticGamepad.mirror)
			HapticGamepad.impact(style, scaled(strength));
		#if android
		final effect = switch (style)
		{
			case LIGHT | SOFT: HapticAndroid.EFFECT_TICK;
			case HEAVY | RIGID: HapticAndroid.EFFECT_HEAVY_CLICK;
			default: HapticAndroid.EFFECT_CLICK;
		};
		final duration = switch (style)
		{
			case LIGHT | SOFT: 10;
			case HEAVY | RIGID: 30;
			default: 18;
		};
		HapticAndroid.vibrateEffect(effect, duration, Math.floor(Math.max(1, scaled(strength) * 255)));
		#elseif ios
		HapticIOS.impact(style, scaled(strength));
		#elseif lime_haptic
		lime.ui.Haptic.effect(switch (style)
		{
			case LIGHT | SOFT: lime.ui.Haptic.HapticEffect.TICK;
			case HEAVY | RIGID: lime.ui.Haptic.HapticEffect.HEAVY_CLICK;
			default: lime.ui.Haptic.HapticEffect.CLICK;
		});
		#end
	}

	/**
	 * Plays a system style feedback, like Android's own buttons and switches. On Android it honors the
	 * user's touch feedback setting; on iOS it maps to the closest UIKit feedback.
	 */
	public static function feedback(type:HapticFeedback):Void
	{
		#if (android || ios)
		if (!gate())
			return;
		#end
		#if android
		HapticAndroid.performFeedback(type);
		#elseif ios
		switch (type)
		{
			case CONFIRM:
				HapticIOS.notification(SUCCESS);
			case REJECT:
				HapticIOS.notification(ERROR);
			case CLOCK_TICK | SEGMENT_TICK | SEGMENT_FREQUENT_TICK | TEXT_HANDLE_MOVE:
				HapticIOS.selection();
			case LONG_PRESS | DRAG_START:
				HapticIOS.impact(MEDIUM, scaled(1));
			case TOGGLE_ON:
				HapticIOS.impact(RIGID, scaled(0.8));
			case TOGGLE_OFF:
				HapticIOS.impact(SOFT, scaled(0.6));
			case GESTURE_START | GESTURE_END:
				HapticIOS.impact(SOFT, scaled(0.5));
			default:
				HapticIOS.impact(LIGHT, scaled(0.7));
		}
		#else
		switch (type)
		{
			case CONFIRM: notification(SUCCESS);
			case REJECT: notification(ERROR);
			case CLOCK_TICK | SEGMENT_TICK | SEGMENT_FREQUENT_TICK | TEXT_HANDLE_MOVE: selection();
			case LONG_PRESS | DRAG_START: impact(MEDIUM);
			default: impact(LIGHT, 0.7);
		}
		#end
	}

	public static function selection():Void
	{
		if (!gate())
			return;
		#if android
		HapticAndroid.vibrateEffect(HapticAndroid.EFFECT_TICK, 8, Math.floor(Math.max(1, scaled(0.4) * 255)));
		#elseif ios
		HapticIOS.selection();
		#elseif lime_haptic
		lime.ui.Haptic.effect(lime.ui.Haptic.HapticEffect.TICK);
		#end
	}

	public static function notification(type:HapticNotification = SUCCESS):Void
	{
		if (!gate())
			return;
		#if android
		switch (type)
		{
			case SUCCESS:
				HapticAndroid.vibrateEffect(HapticAndroid.EFFECT_DOUBLE_CLICK, 20, Math.floor(Math.max(1, scaled(0.6) * 255)));
			case WARNING:
				HapticAndroid.vibrateEffect(HapticAndroid.EFFECT_HEAVY_CLICK, 30, Math.floor(Math.max(1, scaled(0.8) * 255)));
			case ERROR:
				patternRaw([0.04, 0.06, 0.04], [1, 0, 1], [1, 1, 1]);
		}
		#elseif ios
		HapticIOS.notification(type);
		#elseif lime_haptic
		lime.ui.Haptic.effect(type == SUCCESS ? lime.ui.Haptic.HapticEffect.DOUBLE_CLICK : lime.ui.Haptic.HapticEffect.HEAVY_CLICK);
		#end
	}
}
