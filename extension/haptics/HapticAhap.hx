package extension.haptics;

import haxe.Json;

private typedef AhapEvent =
{
	var time:Float;
	var duration:Float;
	var intensity:Float;
	var sharpness:Float;
}

/**
 * Reads Apple AHAP files into a `HapticPattern`, so the same file works on Android.
 */
class HapticAhap
{
	public static inline final TRANSIENT_DURATION:Float = 0.02;

	public static function parse(json:String):HapticPattern
	{
		final data:Dynamic = try Json.parse(json) catch (_:Dynamic) null;
		return data == null ? new HapticPattern() : fromData(data);
	}

	public static function fromData(data:Dynamic):HapticPattern
	{
		final events:Array<AhapEvent> = [];
		final entries:Array<Dynamic> = Std.isOfType(Reflect.field(data, "Pattern"), Array) ? Reflect.field(data, "Pattern") : [];

		for (entry in entries)
		{
			final event:Dynamic = Reflect.field(entry, "Event");
			if (event == null)
				continue;
			final type:String = Std.string(Reflect.field(event, "EventType"));
			if (type != "HapticTransient" && type != "HapticContinuous")
				continue;

			var intensity = 1.0;
			var sharpness = 0.5;
			final params:Array<Dynamic> = Std.isOfType(Reflect.field(event, "EventParameters"), Array) ? Reflect.field(event, "EventParameters") : [];
			for (param in params)
			{
				final value = number(Reflect.field(param, "ParameterValue"), 0);
				switch (Std.string(Reflect.field(param, "ParameterID")))
				{
					case "HapticIntensity": intensity = value;
					case "HapticSharpness": sharpness = value;
				}
			}

			events.push({
				time: number(Reflect.field(event, "Time"), 0),
				duration: type == "HapticTransient" ? TRANSIENT_DURATION : number(Reflect.field(event, "EventDuration"), TRANSIENT_DURATION),
				intensity: intensity,
				sharpness: sharpness
			});
		}

		events.sort((a, b) -> a.time < b.time ? -1 : (a.time > b.time ? 1 : 0));

		final pattern = new HapticPattern();
		var cursor = 0.0;
		for (event in events)
		{
			if (event.time > cursor)
			{
				pattern.pause(event.time - cursor);
				cursor = event.time;
			}
			final end = event.time + event.duration;
			if (end <= cursor)
				continue;
			pattern.buzz(end - cursor, event.intensity, event.sharpness);
			cursor = end;
		}
		return pattern;
	}

	static function number(value:Dynamic, fallback:Float):Float
	{
		if (value == null)
			return fallback;
		final parsed = Std.parseFloat(Std.string(value));
		return Math.isNaN(parsed) ? fallback : parsed;
	}
}
