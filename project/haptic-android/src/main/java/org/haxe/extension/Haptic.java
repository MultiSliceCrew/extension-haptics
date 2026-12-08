package org.haxe.extension;

import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.CombinedVibration;
import android.os.VibrationEffect;
import android.os.VibratorManager;
import android.os.Vibrator;
import android.Manifest;
import org.haxe.extension.Extension;
import java.util.ArrayList;

public class Haptic
{
	private static VibratorManager vibratorManager;
	private static Vibrator vibrator;

	@SuppressWarnings("deprecation")
	public static void initialize()
	{
		if (Extension.mainActivity.checkSelfPermission(Manifest.permission.VIBRATE) != PackageManager.PERMISSION_GRANTED)
			return;

		if (Build.VERSION.SDK_INT >= 31)
			vibratorManager = (VibratorManager) Extension.mainContext.getSystemService(Context.VIBRATOR_MANAGER_SERVICE);
		else
			vibrator = (Vibrator) Extension.mainContext.getSystemService(Context.VIBRATOR_SERVICE);
	}

	public static void dispose()
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager != null)
			{
				vibratorManager.cancel();
				vibratorManager = null;
			}
		}
		else
		{
			if (vibrator != null)
			{
				vibrator.cancel();
				vibrator = null;
			}
		}
	}

	public static void vibrateOneShot(final int duration, final int amplitude)
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager != null)
				vibratorManager.vibrate(CombinedVibration.createParallel(VibrationEffect.createOneShot(duration, amplitude)));
		}
		else
		{
			if (vibrator != null && vibrator.hasVibrator())
				vibrator.vibrate(VibrationEffect.createOneShot(duration, amplitude));
		}
	}

	public static void vibratePattern(final int[] timings, final int[] amplitudes)
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager == null)
				return;

			long[] longTimings = new long[timings.length];

			for (int i = 0; i < timings.length; i++)
				longTimings[i] = (long) timings[i];

			vibratorManager.vibrate(CombinedVibration.createParallel(VibrationEffect.createWaveform(longTimings, amplitudes, -1)));
		}
		else
		{
			if (vibrator == null || !vibrator.hasVibrator())
				return;

			long[] longTimings = new long[timings.length];

			for (int i = 0; i < timings.length; i++)
				longTimings[i] = (long) timings[i];

			vibrator.vibrate(VibrationEffect.createWaveform(longTimings, amplitudes, -1));
		}
	}

	public static void vibrateRepeating(final int[] timings, final int[] amplitudes, final int repeatIndex)
	{
		Vibrator current = defaultVibrator();

		if (current == null || !current.hasVibrator())
			return;

		long[] longTimings = new long[timings.length];

		for (int i = 0; i < timings.length; i++)
			longTimings[i] = (long) timings[i];

		VibrationEffect effect;

		if (current.hasAmplitudeControl())
			effect = VibrationEffect.createWaveform(longTimings, amplitudes, repeatIndex);
		else
			effect = VibrationEffect.createWaveform(longTimings, repeatIndex);

		if (Build.VERSION.SDK_INT >= 31)
			vibratorManager.vibrate(CombinedVibration.createParallel(effect));
		else
			current.vibrate(effect);
	}

	public static boolean isEffectSupported(int effectId)
	{
		Vibrator current = defaultVibrator();

		if (current == null || Build.VERSION.SDK_INT < 30)
			return false;

		return current.areAllEffectsSupported(effectId) == Vibrator.VIBRATION_EFFECT_SUPPORT_YES;
	}

	public static boolean isPrimitiveSupported(int primitiveId)
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager != null)
			{
				Vibrator vibrator = vibratorManager.getDefaultVibrator();

				if (vibrator != null)
					return vibrator.areAllPrimitivesSupported(primitiveId);
			}
		}

		return false;
	}

	public static void vibratePredefined(int[] primitiveIds, double[] scales, int[] delays)
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager != null)
			{
				Vibrator vibrator = vibratorManager.getDefaultVibrator();

				if (vibrator != null && vibrator.areAllPrimitivesSupported(primitiveIds))
				{
					VibrationEffect.Composition effect = VibrationEffect.startComposition();

					for (int i = 0; i < primitiveIds.length; i++)
						effect.addPrimitive(primitiveIds[i], (float) scales[i], delays[i]);

					vibratorManager.vibrate(CombinedVibration.createParallel(effect.compose()));
				}
			}
		}
	}

	private static Vibrator defaultVibrator()
	{
		if (Build.VERSION.SDK_INT >= 31)
			return vibratorManager != null ? vibratorManager.getDefaultVibrator() : null;

		return vibrator;
	}

	public static boolean hasVibrator()
	{
		Vibrator current = defaultVibrator();
		return current != null && current.hasVibrator();
	}

	public static boolean hasAmplitudeControl()
	{
		Vibrator current = defaultVibrator();
		return current != null && current.hasVibrator() && current.hasAmplitudeControl();
	}

	public static void cancel()
	{
		if (Build.VERSION.SDK_INT >= 31)
		{
			if (vibratorManager != null)
				vibratorManager.cancel();
		}
		else if (vibrator != null)
		{
			vibrator.cancel();
		}
	}

	public static void vibrateEffect(final int effectId, final int fallbackDuration, final int fallbackAmplitude)
	{
		Vibrator current = defaultVibrator();

		if (current == null || !current.hasVibrator())
			return;

		VibrationEffect effect;

		if (Build.VERSION.SDK_INT >= 29)
			effect = VibrationEffect.createPredefined(effectId);
		else
			effect = VibrationEffect.createOneShot(Math.max(1, fallbackDuration), Math.max(1, Math.min(255, fallbackAmplitude)));

		if (Build.VERSION.SDK_INT >= 31)
			vibratorManager.vibrate(CombinedVibration.createParallel(effect));
		else
			current.vibrate(effect);
	}

	public static boolean performFeedback(final int constant)
	{
		if (Extension.mainActivity == null)
			return false;

		int feedback = constant;

		if (Build.VERSION.SDK_INT < 34 && (constant == 21 || constant == 22 || constant == 25 || constant == 26 || constant == 27))
			feedback = constant == 22 ? 7 : (constant == 25 ? 0 : 4);

		if (Build.VERSION.SDK_INT < 30 && (constant == 12 || constant == 13 || constant == 16 || constant == 17))
			feedback = constant == 17 ? 0 : (constant == 16 ? 6 : 4);

		if (Build.VERSION.SDK_INT < 27 && (constant == 7 || constant == 9))
			feedback = 3;

		if (Build.VERSION.SDK_INT < 23 && feedback == 6)
			feedback = 1;

		final int chosen = feedback;

		Extension.mainActivity.runOnUiThread(new Runnable()
		{
			@Override
			public void run()
			{
				try
				{
					android.view.View view = Extension.mainActivity.getWindow().getDecorView();
					view.performHapticFeedback(chosen);
				}
				catch (Exception ignored)
				{
				}
			}
		});

		return true;
	}
}
