extends GutTest
## The synthesized sounds: right lengths, in range, and the music loop.


func test_effects_are_short_and_in_range():
	for samples in [SoundBoard._thunk(150.0, 0.09, 0.35), SoundBoard._sweep(500.0, 200.0, 0.1, 0.25),
			SoundBoard._noise_burst(0.07, 0.35, 0.5), SoundBoard._pluck(880.0, 0.12, 0.22),
			SoundBoard._notes([523.3, 659.3], 0.1, 0.24)]:
		assert_gt(samples.size(), 0)
		assert_lt(samples.size(), SoundBoard.RATE)  # Under a second.
		var peak := 0.0
		for v in samples:
			peak = maxf(peak, absf(v))
		assert_between(peak, 0.01, 1.0)


func test_wav_is_16_bit_pcm():
	var wav := SoundBoard._wav(SoundBoard._pluck(440.0, 0.1, 0.2))
	assert_eq(wav.format, AudioStreamWAV.FORMAT_16_BITS)
	assert_eq(wav.data.size(), int(0.1 * SoundBoard.RATE) * 2)


func test_music_starts_and_ends_quietly_so_the_loop_does_not_click():
	var m := SoundBoard.render_music(4.0)
	assert_eq(m.size(), 4 * SoundBoard.RATE)
	assert_lt(absf(m[0]), 0.01)
	assert_lt(absf(m[m.size() - 1]), 0.02)
	var peak := 0.0
	for v in m:
		peak = maxf(peak, absf(v))
	assert_between(peak, 0.05, 1.0, "audible but not clipping")
