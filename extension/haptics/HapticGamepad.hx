package extension.haptics;

import extension.haptics.Haptic.HapticImpact;
#if (lime && !macro)
import lime.ui.Gamepad;
#end

class HapticGamepad
{
	public static var enabled:Bool = true;

	public static var intensity:Float = 1;

	public static var mirror:Bool = false;

	public static var target:Null<Int> = null;

	static var patternToken:Int = 0;

	public static function available():Bool
	{
		#if (lime && !macro)
		for (gamepad in Gamepad.devices)
			if (gamepad.connected && gamepad.hasRumble()) return true;
		#end
		return false;
	}

	public static function count():Int
	{
		var total = 0;
		#if (lime && !macro)
		for (gamepad in Gamepad.devices)
			if (gamepad.connected && gamepad.hasRumble()) total++;
		#end
		return total;
	}

	public static function rumble(low:Float, high:Float, duration:Float):Bool
	{
		if (!enabled || intensity <= 0 || duration <= 0)
			return false;
		final lo = clamp(low * intensity);
		final hi = clamp(high * intensity);
		final ms = Std.int(Math.max(1, Math.min(10000, duration * 1000)));
		var played = false;
		#if (lime && !macro)
		for (gamepad in Gamepad.devices)
		{
			if (!gamepad.connected || (target != null && gamepad.id != target) || !gamepad.hasRumble())
				continue;
			if (gamepad.rumble(lo, hi, ms))
				played = true;
		}
		#end
		return played;
	}

	public static function triggers(left:Float, right:Float, duration:Float):Bool
	{
		if (!enabled || intensity <= 0 || duration <= 0)
			return false;
		final ms = Std.int(Math.max(1, Math.min(10000, duration * 1000)));
		var played = false;
		#if (lime && !macro)
		for (gamepad in Gamepad.devices)
		{
			if (!gamepad.connected || (target != null && gamepad.id != target) || !gamepad.hasRumbleTriggers())
				continue;
			if (gamepad.rumbleTriggers(clamp(left * intensity), clamp(right * intensity), ms))
				played = true;
		}
		#end
		return played;
	}

	public static function oneShot(duration:Float, amplitude:Float, sharpness:Float = 0.5):Bool
	{
		final level = clamp(amplitude);
		final sharp = clamp(sharpness);
		return rumble(level * (1 - sharp * 0.6), level * (0.4 + sharp * 0.6), duration);
	}

	public static function impact(style:HapticImpact = MEDIUM, strength:Float = 1):Bool
	{
		return switch (style)
		{
			case LIGHT: rumble(0.1 * strength, 0.45 * strength, 0.06);
			case SOFT: rumble(0.35 * strength, 0.1 * strength, 0.08);
			case HEAVY: rumble(0.9 * strength, 0.6 * strength, 0.16);
			case RIGID: rumble(0.3 * strength, 0.9 * strength, 0.07);
			default: rumble(0.5 * strength, 0.5 * strength, 0.1);
		}
	}

	public static function pattern(durations:Array<Float>, amplitudes:Array<Float>, ?sharpnesses:Array<Float>):Void
	{
		stop();
		final token = ++patternToken;
		var time = 0.0;
		for (i in 0...durations.length)
		{
			final duration = durations[i];
			final amplitude = i < amplitudes.length ? amplitudes[i] : 0;
			final sharpness = sharpnesses != null && i < sharpnesses.length ? sharpnesses[i] : 0.5;
			if (amplitude > 0)
			{
				if (time <= 0)
					oneShot(duration, amplitude, sharpness);
				else
					haxe.Timer.delay(() -> if (token == patternToken) oneShot(duration, amplitude, sharpness), Std.int(time * 1000));
			}
			time += duration;
		}
	}

	public static function play(pattern:HapticPattern):Void
	{
		HapticGamepad.pattern(pattern.durations, pattern.amplitudes, pattern.sharpnesses);
	}

	public static function stop():Void
	{
		patternToken++;
		#if (lime && !macro)
		for (gamepad in Gamepad.devices)
			if (gamepad.connected && gamepad.hasRumble())
				gamepad.rumble(0, 0, 1);
		#end
	}

	static inline function clamp(value:Float):Float
	{
		return value < 0 ? 0 : (value > 1 ? 1 : value);
	}
}
