package extension.haptics;

class HapticEnvelope
{
	public static function fromLevels(levels:Array<Float>, step:Float, threshold:Float = 0.08, sharpness:Float = 0.4, quantize:Float = 0.1):HapticPattern
	{
		final pattern = new HapticPattern();
		if (levels.length == 0 || step <= 0)
			return pattern;
		var current = -1.0;
		var length = 0.0;
		for (level in levels)
		{
			var value = level < threshold ? 0.0 : (level > 1 ? 1.0 : level);
			if (quantize > 0 && value > 0)
				value = Math.max(quantize, Math.round(value / quantize) * quantize);
			if (current >= 0 && Math.abs(value - current) < 0.0001)
			{
				length += step;
				continue;
			}
			if (current >= 0)
				flush(pattern, current, length, sharpness);
			current = value;
			length = step;
		}
		if (current >= 0)
			flush(pattern, current, length, sharpness);
		return pattern;
	}

	public static function levelsFromSamples(samples:Array<Float>, sampleRate:Int, channels:Int = 2, windowMs:Float = 20, bassOnly:Bool = true,
			normalize:Bool = true):Array<Float>
	{
		final levels:Array<Float> = [];
		if (samples.length == 0 || sampleRate <= 0 || channels <= 0)
			return levels;
		final frames = Std.int(samples.length / channels);
		final window = Std.int(Math.max(1, sampleRate * windowMs / 1000));
		final cutoff = 150.0;
		final rc = 1.0 / (2 * Math.PI * cutoff);
		final dt = 1.0 / sampleRate;
		final alpha = dt / (rc + dt);
		var filtered = 0.0;
		var sum = 0.0;
		var count = 0;
		var peak = 0.0;
		for (frame in 0...frames)
		{
			var mono = 0.0;
			for (c in 0...channels)
				mono += samples[frame * channels + c];
			mono /= channels;
			if (bassOnly)
			{
				filtered += alpha * (mono - filtered);
				mono = filtered;
			}
			sum += mono * mono;
			count++;
			if (count >= window)
			{
				final rms = Math.sqrt(sum / count);
				levels.push(rms);
				if (rms > peak)
					peak = rms;
				sum = 0;
				count = 0;
			}
		}
		if (count > 0)
		{
			final rms = Math.sqrt(sum / count);
			levels.push(rms);
			if (rms > peak)
				peak = rms;
		}
		if (normalize && peak > 0)
			for (i in 0...levels.length)
				levels[i] = levels[i] / peak;
		return levels;
	}

	public static function onsets(levels:Array<Float>, sensitivity:Float = 0.15, hold:Int = 2):Array<Float>
	{
		final result:Array<Float> = [for (_ in levels) 0.0];
		var previous = 0.0;
		var i = 0;
		while (i < levels.length)
		{
			final rise = levels[i] - previous;
			previous = levels[i];
			if (rise > sensitivity)
			{
				for (k in 0...hold)
					if (i + k < result.length)
						result[i + k] = levels[i];
			}
			i++;
		}
		return result;
	}

	#if (lime && !macro)
	public static function fromAudioBuffer(buffer:lime.media.AudioBuffer, windowMs:Float = 20, bassOnly:Bool = true, hitsOnly:Bool = false,
			threshold:Float = 0.15):HapticPattern
	{
		if (buffer == null || buffer.data == null)
			return new HapticPattern();
		final samples:Array<Float> = [];
		final data = buffer.data;
		final bytes:haxe.io.Bytes = cast data.buffer;
		final start = data.byteOffset;
		final end = start + data.byteLength;
		if (buffer.bitsPerSample == 16)
		{
			var i = start;
			while (i + 1 < end)
			{
				final raw = bytes.getUInt16(i);
				samples.push((raw >= 32768 ? raw - 65536 : raw) / 32768);
				i += 2;
			}
		}
		else if (buffer.bitsPerSample == 8)
		{
			for (i in start...end)
				samples.push((bytes.get(i) - 128) / 128);
		}
		var levels = levelsFromSamples(samples, buffer.sampleRate, buffer.channels, windowMs, bassOnly);
		if (hitsOnly)
			levels = onsets(levels);
		return fromLevels(levels, windowMs / 1000, threshold);
	}
	#end

	static function flush(pattern:HapticPattern, value:Float, length:Float, sharpness:Float):Void
	{
		if (value <= 0)
			pattern.pause(length);
		else
			pattern.buzz(length, value, sharpness);
	}
}
