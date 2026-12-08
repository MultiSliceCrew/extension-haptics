package extension.haptics;

import extension.haptics.Haptic.HapticFeedback;
import extension.haptics.Haptic.HapticImpact;
import extension.haptics.Haptic.HapticNotification;
import haxe.Json;

/**
 * One named effect: a system feedback, an impact, a notification or a custom pattern.
 */
enum HapticEffect
{
	Feedback(type:HapticFeedback);
	Impact(style:HapticImpact, strength:Float);
	Notification(type:HapticNotification);
	Selection;
	Pattern(pattern:HapticPattern);
	None;
}

/**
 * Named haptic effects the game plays by name, so they can be tuned in one place or changed by mods.
 *
 * ```haxe
 * HapticPresets.set("noteHit", Impact(LIGHT, 0.6));
 * HapticPresets.loadJson('{"miss": {"type": "notification", "value": "error"}}');
 * HapticPresets.play("noteHit");
 * ```
 */
class HapticPresets
{
	static final presets:Map<String, HapticEffect> = [];
	static final scales:Map<String, Float> = [];
	static final intervals:Map<String, Float> = [];

	/**
	 * Turns single presets off without removing them.
	 */
	public static final muted:Array<String> = [];

	public static function set(name:String, effect:HapticEffect, scale:Float = 1, minInterval:Float = 0):Void
	{
		presets.set(name, effect);
		scales.set(name, scale);
		intervals.set(name, minInterval);
	}

	public static function get(name:String):Null<HapticEffect>
	{
		return presets.get(name);
	}

	public static function exists(name:String):Bool
	{
		return presets.exists(name);
	}

	public static function remove(name:String):Void
	{
		presets.remove(name);
		scales.remove(name);
		intervals.remove(name);
	}

	public static function names():Array<String>
	{
		final list:Array<String> = [for (name in presets.keys()) name];
		list.sort(Reflect.compare);
		return list;
	}

	public static function clear():Void
	{
		presets.clear();
		scales.clear();
		intervals.clear();
	}

	/**
	 * Plays a preset. `strength` multiplies its own scale. Returns false when it is missing, muted or throttled.
	 */
	public static function play(name:String, strength:Float = 1):Bool
	{
		final effect:Null<HapticEffect> = presets.get(name);
		if (effect == null || muted.contains(name))
			return false;
		final interval:Float = intervals.get(name) ?? 0;
		if (interval > 0 && !Haptic.throttled('preset:$name', interval))
			return false;
		final scale:Float = (scales.get(name) ?? 1) * strength;
		if (scale <= 0)
			return false;
		switch (effect)
		{
			case Feedback(type):
				Haptic.feedback(type);
			case Impact(style, power):
				Haptic.impact(style, Math.min(1, power * scale));
			case Notification(type):
				Haptic.notification(type);
			case Selection:
				Haptic.selection();
			case Pattern(pattern):
				(scale == 1 ? pattern : pattern.copy().scale(scale)).play();
			case None:
				return false;
		}
		return true;
	}

	/**
	 * Reads presets from JSON, an object of name to entry. Entries look like
	 * `{"type": "impact", "style": "heavy", "strength": 0.8}`, `{"type": "feedback", "value": "confirm"}`,
	 * `{"type": "notification", "value": "error"}`, `{"type": "selection"}`, `{"type": "none"}` or
	 * `{"type": "pattern", "steps": [{"duration": 0.03, "amplitude": 1, "sharpness": 0.8}]}`.
	 * Entries can also have `scale` and `interval`. Returns how many were read.
	 */
	public static function loadJson(text:String):Int
	{
		final data:Dynamic = try Json.parse(text) catch (e:Dynamic) null;
		if (data == null)
			return 0;
		var count:Int = 0;
		for (name in Reflect.fields(data))
		{
			final entry:Dynamic = Reflect.field(data, name);
			final effect:Null<HapticEffect> = parseEffect(entry);
			if (effect == null)
				continue;
			set(name, effect, entry.scale != null ? entry.scale : 1, entry.interval != null ? entry.interval : 0);
			count++;
		}
		return count;
	}

	public static function parseEffect(entry:Dynamic):Null<HapticEffect>
	{
		if (entry == null)
			return null;
		final type:String = entry.type != null ? Std.string(entry.type).toLowerCase() : '';
		final value:String = entry.value != null ? Std.string(entry.value).toLowerCase() : '';
		return switch (type)
		{
			case 'impact':
				Impact(impactOf(entry.style != null ? Std.string(entry.style).toLowerCase() : value), entry.strength != null ? entry.strength : 1);
			case 'feedback':
				final constant:Null<HapticFeedback> = feedbackOf(value);
				constant == null ? null : Feedback(constant);
			case 'notification':
				Notification(value == 'error' ? ERROR : (value == 'warning' ? WARNING : SUCCESS));
			case 'selection':
				Selection;
			case 'none' | 'off':
				None;
			case 'pattern':
				final steps:Array<Dynamic> = entry.steps != null ? entry.steps : [];
				final pattern:HapticPattern = new HapticPattern();
				for (step in steps)
				{
					final duration:Float = step.duration != null ? step.duration : 0.02;
					final amplitude:Float = step.amplitude != null ? step.amplitude : 1;
					if (amplitude <= 0)
						pattern.pause(duration);
					else
						pattern.buzz(duration, amplitude, step.sharpness != null ? step.sharpness : 0.5);
				}
				Pattern(pattern);
			default:
				null;
		}
	}

	static function impactOf(name:String):HapticImpact
	{
		return switch (name)
		{
			case 'light': LIGHT;
			case 'heavy': HEAVY;
			case 'soft': SOFT;
			case 'rigid': RIGID;
			default: MEDIUM;
		}
	}

	static function feedbackOf(name:String):Null<HapticFeedback>
	{
		return switch (StringTools.replace(StringTools.replace(name, '-', '_'), ' ', '_'))
		{
			case 'long_press': LONG_PRESS;
			case 'virtual_key': VIRTUAL_KEY;
			case 'keyboard_tap' | 'keyboard': KEYBOARD_TAP;
			case 'clock_tick' | 'tick': CLOCK_TICK;
			case 'context_click' | 'click': CONTEXT_CLICK;
			case 'keyboard_release': KEYBOARD_RELEASE;
			case 'text_handle_move': TEXT_HANDLE_MOVE;
			case 'gesture_start': GESTURE_START;
			case 'gesture_end': GESTURE_END;
			case 'confirm': CONFIRM;
			case 'reject': REJECT;
			case 'toggle_on': TOGGLE_ON;
			case 'toggle_off': TOGGLE_OFF;
			case 'drag_start': DRAG_START;
			case 'segment_tick': SEGMENT_TICK;
			case 'segment_frequent_tick': SEGMENT_FREQUENT_TICK;
			default: null;
		}
	}
}
