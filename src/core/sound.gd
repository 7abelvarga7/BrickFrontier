extends Node
# Short PCM clips, synthesized once. Loops cross zero at both ends.
var bank: Dictionary = {}
var pool: Array[AudioStreamPlayer] = []
var loop := AudioStreamPlayer.new()
var voice := 0
var cadence := 0.0
var current := ""

func _ready() -> void:
	add_child(loop)
	for i in 8:
		var s := AudioStreamPlayer.new()
		s.volume_db = -9
		add_child(s)
		pool.append(s)
	for name_text: String in ["snap","pop","step","chime","ui","whistle","chug","rover","jet","prop"]:
		bank[name_text] = _tone(name_text)

func _tone(key: String) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var sustain := key in ["rover","jet","prop"]
	var duration := 1.0 if sustain else (0.61 if key in ["whistle","chime"] else 0.16)
	var samples := int(duration*clip.mix_rate)
	var buf := PackedByteArray()
	buf.resize(samples*2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 79
	var low := 0.0
	for i in samples:
		var t := float(i)/clip.mix_rate
		var u := TAU*t
		var noise := rng.randf_range(-1,1)
		low = lerpf(low,noise,0.12)
		var value := 0.0
		match key:
			"snap": value = (sin(u*1850)+sin(u*3094)*0.53+noise)*exp(-72*t)
			"pop": value = (sin(u*(640-1960*t))+noise*0.44)*exp(-27*t)
			"step": value = (0.38*sin(u*117)+low)*exp(-24*t)
			"chime": value = (sin(u*880)+sin(u*1318)*0.66+sin(u*1760)*0.3)*exp(-6*t)
			"ui": value = sin(u*1120)*exp(-37*t)
			"whistle": value = (sin(u*536)+sin(u*794))*sin(PI*t/duration)*0.42
			"chug": value = (low*2+sin(u*92))*exp(-18*t)
			"rover": value = sin(u*54)+0.36*sin(u*108)+0.14*sin(u*223)
			"jet": value = noise*0.28+low*2+0.34*sin(u*384)
			"prop": value = (sin(u*89)+low)*(0.67+0.33*sin(u*19))
		var fade := minf(1,minf(t*500,(duration-t)*80))
		buf.encode_s16(i*2,clampi(roundi(value*fade*14200),-32767,32767))
	clip.data = buf
	if sustain:
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = samples
	return clip

func play(key: String) -> void:
	var speaker := pool[voice]
	voice = (voice+1)%pool.size()
	speaker.stream = bank[key]
	speaker.play()

func step(dt: float, engine: String, speed: float, walking: bool, train: bool) -> void:
	if engine!=current:
		loop.stop()
		current = engine
		if current:
			loop.volume_db = -17
			loop.stream = bank[current]
			loop.play()
	loop.pitch_scale = 0.77+minf(1.8,speed*0.029)
	cadence -= dt
	if cadence<=0 and speed>0.5 and (walking or train):
		play("chug" if train else "step")
		cadence = clampf(2.3/speed,0.14,0.53)

func _exit_tree() -> void:
	loop.stop()
	for speaker in pool:
		speaker.stop()
