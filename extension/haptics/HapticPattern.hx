package extension.haptics;

import extension.haptics.Haptic.HapticPrimitive;
import extension.haptics.Haptic.HapticStep;

/**
 * Builds vibration patterns step by step, then plays them on any platform.
 */
class HapticPattern
{
	public var durations(default, null):Array<Float> = [];
	public var amplitudes(default, null):Array<Float> = [];
	public var sharpnesses(default, null):Array<Float> = [];

	public var length(get, never):Float;

	public function new() {}

	public function tap(amplitude:Float = 1, sharpness:Float = 0.8, duration:Float = 0.02):HapticPattern
	{
		return add(duration, amplitude, sharpness);
	}

	public function buzz(duration:Float, amplitude:Float = 0.7, sharpness:Float = 0.3):HapticPattern
	{
		return add(duration, amplitude, sharpness);
	}

	public function pause(duration:Float):HapticPattern
	{
		return add(duration, 0, 0);
	}

	public function ramp(duration:Float, from:Float, to:Float, sharpness:Float = 0.4, steps:Int = 6):HapticPattern
	{
		final count = steps < 1 ? 1 : steps;
		for (i in 0...count)
		{
			final t = count == 1 ? 1 : i / (count - 1);
			add(duration / count, from + (to - from) * t, sharpness);
		}
		return this;
	}

	public function beats(bpm:Float, count:Int, amplitude:Float = 0.8, sharpness:Float = 0.7, accentEvery:Int = 4):HapticPattern
	{
		if (bpm <= 0 || count <= 0)
			return this;
		final beat = 60 / bpm;
		final hit = Math.min(0.05, beat * 0.4);
		for (i in 0...count)
		{
			final accent = accentEvery > 0 && i % accentEvery == 0;
			add(hit, accent ? Math.min(1, amplitude * 1.25) : amplitude, sharpness);
			add(beat - hit, 0, 0);
		}
		return this;
	}

	public function then(other:HapticPattern):HapticPattern
	{
		for (i in 0...other.durations.length)
			add(other.durations[i], other.amplitudes[i], other.sharpnesses[i]);
		return this;
	}

	public function repeat(times:Int, gap:Float = 0):HapticPattern
	{
		final base = copy();
		for (_ in 1...times)
		{
			if (gap > 0)
				pause(gap);
			then(base);
		}
		return this;
	}

	public function scale(amount:Float):HapticPattern
	{
		for (i in 0...amplitudes.length)
			amplitudes[i] = clamp(amplitudes[i] * amount);
		return this;
	}

	public function stretch(amount:Float):HapticPattern
	{
		if (amount > 0)
			for (i in 0...durations.length)
				durations[i] *= amount;
		return this;
	}

	public function copy():HapticPattern
	{
		final result = new HapticPattern();
		result.durations = durations.copy();
		result.amplitudes = amplitudes.copy();
		result.sharpnesses = sharpnesses.copy();
		return result;
	}

	public function play():Void
	{
		if (durations.length > 0)
			Haptic.vibratePattern(durations.copy(), amplitudes.copy(), sharpnesses.copy());
	}

	function add(duration:Float, amplitude:Float, sharpness:Float):HapticPattern
	{
		if (duration <= 0)
			return this;
		final last = durations.length - 1;
		if (last >= 0 && amplitude <= 0 && amplitudes[last] <= 0)
		{
			durations[last] += duration;
			return this;
		}
		durations.push(duration);
		amplitudes.push(clamp(amplitude));
		sharpnesses.push(clamp(sharpness));
		return this;
	}

	function get_length():Float
	{
		var total = 0.0;
		for (duration in durations)
			total += duration;
		return total;
	}

	static inline function clamp(value:Float):Float
	{
		return value < 0 ? 0 : (value > 1 ? 1 : value);
	}

	public static function fromSteps(steps:Array<HapticStep>):HapticPattern
	{
		final pattern = new HapticPattern();
		for (step in steps)
		{
			final scale = step.scale ?? 1;
			if (step.delay != null && step.delay > 0)
				pattern.pause(step.delay);
			switch (step.primitive)
			{
				case CLICK: pattern.tap(scale, 0.8, 0.02);
				case THUD: pattern.buzz(0.06, scale, 0.1);
				case SPIN: pattern.ramp(0.12, scale * 0.4, scale, 0.5, 4).ramp(0.08, scale, scale * 0.3, 0.5, 3);
				case QUICK_RISE: pattern.ramp(0.08, scale * 0.2, scale, 0.6, 4);
				case SLOW_RISE: pattern.ramp(0.3, scale * 0.1, scale, 0.4, 8);
				case QUICK_FALL: pattern.ramp(0.08, scale, scale * 0.2, 0.6, 4);
				case TICK: pattern.tap(scale * 0.6, 1, 0.01);
				case LOW_TICK: pattern.tap(scale * 0.5, 0.2, 0.015);
				default: pattern.tap(scale);
			}
		}
		return pattern;
	}

	public static function heartbeat(beats:Int = 2, bpm:Float = 70):HapticPattern
	{
		final pattern = new HapticPattern();
		final beat = 60 / Math.max(1, bpm);
		for (_ in 0...beats)
			pattern.tap(0.9, 0.3, 0.05).pause(0.1).tap(0.6, 0.3, 0.04).pause(Math.max(0, beat - 0.19));
		return pattern;
	}

	public static function explosion():HapticPattern
	{
		return new HapticPattern().tap(1, 1, 0.04).ramp(0.5, 0.9, 0.05, 0.15, 10);
	}

	public static function countdown(count:Int = 3, interval:Float = 1):HapticPattern
	{
		final pattern = new HapticPattern();
		for (i in 0...count)
			pattern.tap(0.5, 0.8, 0.03).pause(Math.max(0, interval - 0.03));
		return pattern.tap(1, 0.6, 0.15);
	}

	public static function success():HapticPattern
	{
		return new HapticPattern().tap(0.6, 0.6, 0.03).pause(0.07).tap(1, 0.8, 0.04);
	}

	public static function failure():HapticPattern
	{
		return new HapticPattern().buzz(0.12, 0.9, 0.2).pause(0.08).buzz(0.12, 0.9, 0.2);
	}
}
