#pragma once

#include <cstddef>

void hapticInitialize(void);
void hapticDispose(void);
void hapticVibrateOneShot(double duration, float intensity, float sharpness);
void hapticVibratePattern(const double *durations, const float *intensities, const float *sharpnesses, int count);
void hapticVibratePatternFromData(const void *bytes, size_t len);
void hapticCancel(void);
int hapticIsSupported(void);
void hapticImpact(int style, float intensity);
void hapticSelection(void);
void hapticNotification(int type);
