extends Node

const VOICES = {
	"zip":[475,92,0.09,0.35],"buck":[122,34,0.25,0.78],"needle":[1660,192,0.24,0.12],
	"comet":[212,38,0.4,0.41],"volt":[990,366,0.13,0.35],"swap":[560,970,0.052,0.13],
	"jump":[215,641,0.12,0.04],"dash":[640,56,0.17,0.65],"hurt":[321,85,0.345,0.42],
	"enemy":[696,334,0.145,0.17],"break":[154,28,0.32,0.77],"save":[472,1416,0.28,0.0],
	"alarm":[240,640,0.28,0.05],
	"land":[157,52,0.151,0.52],"step":[293,130,0.087,0.72],"boom":[105,32,0.81,0.42]
}
var pool = []
var sounds = {}
var cursor = 0
var music = AudioStreamPlayer.new()

func _ready():
	music.stream = preload("res://music/high-line.ogg")
	music.stream.loop = true
	music.volume_db = -6.0
	add_child(music)
	for id in VOICES:
		var v = VOICES[id]
		var clip = AudioStreamWAV.new()
		clip.format = AudioStreamWAV.FORMAT_16_BITS
		clip.mix_rate = 22050
		var count = int(clip.mix_rate*v[2])
		var bytes = PackedByteArray()
		bytes.resize(count*2)
		var phase = 0.0
		var rumble = 0.0
		for i in count:
			var u = float(i)/count
			phase += lerpf(v[0],v[1],sqrt(u))*TAU/clip.mix_rate
			var wave = sin(phase)+sin(phase*2)*0.33+sin(phase*3)*0.15
			var sample = lerpf(wave,randf_range(-1,1),v[3])
			if id=="boom":
				rumble = lerpf(rumble,randf_range(-1,1),0.38*(1-u)+0.029)
				sample = tanh(wave*0.52+rumble*3.2)
			bytes.encode_s16(i*2,int(sample*18000*(1-u)*(1-u)*minf(1,u*80)))
		clip.data = bytes
		sounds[id] = clip
	for i in 16:
		var channel = AudioStreamPlayer.new()
		add_child(channel)
		pool.append(channel)

func play_fx(id, db = -9.0, pitch = 1.0):
	var channel = pool[cursor]
	cursor = (cursor+1)%pool.size()
	channel.stream = sounds[id]
	channel.pitch_scale = pitch
	channel.volume_db = db-4.0
	channel.play()

func silence():
	music.stop()
	for voice in pool:
		voice.stop()
