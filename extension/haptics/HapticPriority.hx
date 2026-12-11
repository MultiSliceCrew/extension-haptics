package extension.haptics;

class HapticPriority
{
	public static inline final LOW:Int = 0;
	public static inline final NORMAL:Int = 10;
	public static inline final HIGH:Int = 20;
	public static inline final CRITICAL:Int = 30;

	static var activePriority:Int = -1;
	static var activeUntil:Float = 0;

	public static var current(get, never):Int;

	public static function request(priority:Int, duration:Float, play:Void->Void):Bool
	{
		final now = haxe.Timer.stamp();
		if (now < activeUntil && priority < activePriority)
			return false;
		activePriority = priority;
		activeUntil = now + Math.max(0, duration);
		play();
		return true;
	}

	public static function impact(priority:Int, style:Haptic.HapticImpact = MEDIUM, strength:Float = 1, duration:Float = 0.08):Bool
	{
		return request(priority, duration, () -> Haptic.impact(style, strength));
	}

	public static function pattern(priority:Int, pattern:HapticPattern):Bool
	{
		return request(priority, pattern.length, () -> pattern.play());
	}

	public static function release():Void
	{
		activePriority = -1;
		activeUntil = 0;
	}

	static function get_current():Int
	{
		return haxe.Timer.stamp() < activeUntil ? activePriority : -1;
	}
}
