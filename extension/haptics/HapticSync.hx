package extension.haptics;

import extension.haptics.Haptic.HapticImpact;

/**
 * Pulses on the beat of a song. Feed it the song position every frame and it taps on each beat,
 * stronger on the first beat of a bar, skipping beats missed during a lag spike.
 *
 * ```haxe
 * var sync = new HapticSync(150);
 * // every frame
 * sync.update(FlxG.sound.music.time);
 * ```
 */
class HapticSync
{
	public var bpm(default, set):Float = 0;

	public var beatsPerBar:Int = 4;

	/**
	 * Taps every `1 / subdivision` beats, 2 for eighth notes.
	 */
	public var subdivision(default, set):Int = 1;

	/**
	 * Milliseconds added to the position, to line up with audio latency.
	 */
	public var offset:Float = 0;

	public var strength:Float = 0.5;

	public var accentStrength:Float = 1;

	public var style:HapticImpact = LIGHT;

	public var accentStyle:HapticImpact = MEDIUM;

	public var enabled:Bool = true;

	/**
	 * Called with the beat number on every tap, even when haptics are off.
	 */
	public var onBeat:Null<Int->Void>;

	public var lastBeat(default, null):Int = -1;

	var stepMs:Float = 0;

	public function new(bpm:Float = 100, beatsPerBar:Int = 4)
	{
		this.beatsPerBar = beatsPerBar;
		this.bpm = bpm;
	}

	/**
	 * Call every frame with the song position in milliseconds.
	 */
	public function update(positionMs:Float):Void
	{
		if (stepMs <= 0)
			return;
		final time:Float = positionMs + offset;
		if (time < 0)
			return;
		final beat:Int = Math.floor(time / stepMs);
		if (beat < lastBeat)
		{
			lastBeat = beat;
			return;
		}
		if (beat == lastBeat)
			return;
		lastBeat = beat;
		final subdivisions:Int = subdivision < 1 ? 1 : subdivision;
		final onWholeBeat:Bool = beat % subdivisions == 0;
		final accent:Bool = onWholeBeat && beatsPerBar > 0 && Std.int(beat / subdivisions) % beatsPerBar == 0;
		if (onBeat != null)
			onBeat(beat);
		if (!enabled)
			return;
		if (accent)
			Haptic.impact(accentStyle, accentStrength);
		else
			Haptic.impact(style, onWholeBeat ? strength : strength * 0.6);
	}

	/**
	 * Forgets the last beat, for seeking or restarting the song.
	 */
	public function reset():Void
	{
		lastBeat = -1;
	}

	function set_bpm(value:Float):Float
	{
		bpm = value;
		refreshStep();
		return value;
	}

	function set_subdivision(value:Int):Int
	{
		subdivision = value < 1 ? 1 : value;
		refreshStep();
		return subdivision;
	}

	function refreshStep():Void
	{
		stepMs = bpm > 0 ? 60000 / bpm / subdivision : 0;
	}
}
