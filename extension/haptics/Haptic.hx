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

/**
 * This class provides a cross-platform interface for haptic feedback functionality.
 */
class Haptic
{
	public static var enabled:Bool = true;

	public static var intensity:Float = 1;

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
		if (!enabled || intensity <= 0)
			return;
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
		if (!enabled || intensity <= 0)
			return;
		amplitudes = [for (a in amplitudes) scaled(a)];
		#if android
		final intTimings:Array<Int> = [0]; // The first element is the delay.

		for (i in 0...durations.length)
			intTimings.push(Math.floor(durations[i] * 1000));

		final intAmplitudes:Array<Int> = [0]; // Since the first element is the delay, it won't have an amplitude.

		for (i in 0...amplitudes.length)
			intAmplitudes.push(Math.floor(Math.max(1, Math.min(255, amplitudes[i] * 255))));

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
		if (!enabled || intensity <= 0)
			return;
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

	public static function selection():Void
	{
		if (!enabled || intensity <= 0)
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
		if (!enabled || intensity <= 0)
			return;
		#if android
		switch (type)
		{
			case SUCCESS:
				HapticAndroid.vibrateEffect(HapticAndroid.EFFECT_DOUBLE_CLICK, 20, Math.floor(Math.max(1, scaled(0.6) * 255)));
			case WARNING:
				HapticAndroid.vibrateEffect(HapticAndroid.EFFECT_HEAVY_CLICK, 30, Math.floor(Math.max(1, scaled(0.8) * 255)));
			case ERROR:
				vibratePattern([0.04, 0.06, 0.04], [1, 0, 1], [1, 1, 1]);
		}
		#elseif ios
		HapticIOS.notification(type);
		#elseif lime_haptic
		lime.ui.Haptic.effect(type == SUCCESS ? lime.ui.Haptic.HapticEffect.DOUBLE_CLICK : lime.ui.Haptic.HapticEffect.HEAVY_CLICK);
		#end
	}
}
