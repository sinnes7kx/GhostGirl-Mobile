extends RefCounted
## Original short mechanical/glass cues. Generated once per spatial voice bank.
static func make(pressed: bool) -> AudioStreamWAV:
	var rate := 24000
	var seconds := 0.38 if pressed else 0.23
	var count := int(rate*seconds)
	var data := PackedByteArray()
	data.resize(count*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8271 if pressed else 8272
	for i in count:
		var t := float(i)/float(rate)
		var attack := smoothstep(0.0,0.004,t)
		var tail := 1.0-smoothstep(seconds*0.65,seconds,t)
		var click := (rng.randf_range(-1.0,1.0)*0.20+sin(TAU*(105.0*t+140.0*t*t))*0.36)*exp(-t*48.0)
		var root := 392.0 if pressed else 293.66
		var note := (sin(TAU*root*t)*0.24+sin(TAU*root*1.5*t)*0.12+sin(TAU*root*2.013*t)*0.07)*exp(-t*12.0)
		var delay := 0.055 if pressed else 0.038
		var t2 := maxf(0.0,t-delay)
		var second := root*1.5 if pressed else root*0.75
		var chime := sin(TAU*second*t2)*0.18*exp(-t2*13.0)*smoothstep(0.0,0.008,t2)
		data.encode_s16(i*2,roundi(clampf((click+note+chime)*attack*tail,-1.0,1.0)*32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream
