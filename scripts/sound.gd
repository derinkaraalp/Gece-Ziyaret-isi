extends Node

var active := false
var elapsed := 0.0
var index := 0
var next := 0.0
var clips := {}

func tone(hz: float, secs := 0.28, gain := -18.0) -> void:
	if not active: return
	var key := Vector2(hz,secs)
	if not clips.has(key):
		var sample := AudioStreamWAV.new()
		sample.mix_rate = 22050
		sample.format = AudioStreamWAV.FORMAT_16_BITS
		var count := int(secs*sample.mix_rate)
		var bytes := PackedByteArray()
		bytes.resize(count*2)
		for i in count:
			var t := float(i)/sample.mix_rate
			var wave := sin(TAU*t*hz)+0.14*sin(TAU*t*hz*2.01)
			var envelope := minf(t*105,1.0)*exp(-4.6*t/secs)*(1.0-t/secs)
			bytes.encode_s16(i*2,int(wave*envelope*26000))
		sample.data=bytes
		clips[key]=sample
	var ch := AudioStreamPlayer.new()
	ch.stream=clips[key]
	ch.volume_db=gain
	add_child(ch)
	ch.finished.connect(ch.queue_free)
	ch.play()

func toggle() -> void:
	active=not active
	if not active:
		for ch in get_children(): ch.queue_free()
	else:
		tone(660.0)

func _process(dt: float) -> void:
	if not active:return
	elapsed+=dt
	if elapsed>=next:
		var chord: float = [110.0,164.81,196.0,246.94,146.83,130.8,98.0,164.81][index%8]
		tone(chord,4.1,-25)
		tone(chord*4,2.8,-34)
		index+=1
		next=elapsed+2.35
