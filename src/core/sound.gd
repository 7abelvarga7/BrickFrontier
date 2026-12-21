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
	for key:String in ["road","scrub","rain","avenue"]:
		var channel:=AudioStreamPlayer.new()
		channel.stream=_tone(key)
		channel.volume_db=-80
		add_child(channel)
		beds.append(channel)

func _tone(key: String) -> AudioStreamWAV:
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 22050
	var sustain := key in ["rover","jet","prop","road","scrub","rain","avenue"]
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
			"road": value = low*1.6+0.11*sin(u*81)*(1+0.4*sin(u*16))
			"scrub": value = (0.43*sin(u*727+1.6*sin(u*14))+0.23*sin(u*917)+low)*0.83
			"rain": value = (noise-low)*0.46+low*0.58
			"avenue": value = 0.33*sin(u*48)+0.24*sin(u*97)+low*0.86+0.12*sin(u*149+sin(u*2))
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
	for channel in beds:channel.stop()
	loop.stop()
	for speaker in pool:
		speaker.stop()

# Dedicated channels keep continuous sounds out of the one-shot voice pool.
var beds:Array[AudioStreamPlayer]=[]
var rpm:=0.8
var gear:=0

func pause_mix(paused:bool)->void:
	loop.stream_paused=paused
	for channel in beds:channel.stream_paused=paused

func _mix(index:int,volume:float,pitch:float,dt:float)->void:
	var channel:=beds[index]
	var level:=lerpf(channel.volume_linear,volume,1.0-exp(-9*dt))
	if level<0.0005 and volume==0:
		if channel.playing:channel.stop()
		return
	channel.volume_linear=level
	channel.pitch_scale=lerpf(channel.pitch_scale,pitch,1.0-exp(-6*dt))
	if not channel.playing:channel.play()

func mix_world(dt:float,car:RigidBody3D,weather:int,city:bool,metro:bool)->void:
	var roll:=0.0
	var skid:=0.0
	var pace:=0.0
	if car:
		var speed:=absf(car.linear_velocity.dot(car.basis.z))
		pace=smoothstep(1,43,speed)
		var load:=absf(float(car.axis(KEY_W,KEY_S)))
		# Hysteresis prevents repeated shifts when cornering near the threshold.
		if gear<4 and speed>12.0+gear*10:gear+=1
		elif gear>0 and speed<gear*10-1:gear-=1
		var revs:=0.76+clampf((speed-gear*6.8)/(13+gear*3),0,1.3)+0.13*load
		rpm=lerpf(rpm,revs,1.0-exp(-8*dt))
		loop.pitch_scale=rpm
		loop.volume_db=-21+load*5+pace*2
		roll=pace*float(car.contact_fraction)*(0.12+0.12*float(car.loose_surface)+0.10*float(weather==1))
		skid=float(car.tyre_slip)*smoothstep(2,12,speed)*0.20
	else:
		gear=0
		rpm=0.8
	_mix(0,roll,0.64+pace*0.88,dt)
	_mix(1,skid,0.83+pace*0.36,dt)
	_mix(2,0.15 if weather==1 else 0.0,1.0,dt)
	_mix(3,0.16 if metro else (0.057 if city else 0.0),1.24 if metro else 0.81,dt)
