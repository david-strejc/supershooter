extends Node

# Initial pitch, tail pitch, duration, noise mix, transient, sub frequency.
const VOICES = {
	"zip":[730,128,0.12,0.28,0.95,112],"buck":[230,52,0.38,0.83,1.3,61],
	"needle":[2260,302,0.30,0.17,0.82,93],"comet":[340,44,0.46,0.57,1.1,57],
	"volt":[1270,291,0.18,0.33,0.76,124],"swap":[430,840,0.09,0.27,0.6,0],
	"jump":[210,586,0.15,0.23,0.21,0],"dash":[740,104,0.22,0.82,0.4,87],
	"hurt":[315,67,0.32,0.55,0.9,69],"enemy":[651,216,0.17,0.41,0.63,0],
	"break":[187,39,0.35,0.88,1.1,74],"save":[523,784,0.42,0.02,0.21,0],
	"alarm":[265,530,0.32,0.09,0.33,0],"land":[186,62,0.19,0.62,0.74,86],
	"step":[310,103,0.09,0.84,0.58,0],"boom":[137,34,0.82,0.68,1.14,53],
	"counter":[784,1568,0.27,0.13,0.9,110],"loot":[659,988,0.33,0.07,0.53,0],
	"ice":[1960,481,0.23,0.31,1.14,97],"flame":[220,68,0.34,0.9,0.61,64],
	"rocket":[320,96,0.45,0.77,1.2,62],"clock":[780,94,0.5,0.38,0.44,53],
	"cut":[1690,92,0.25,0.79,0.59,112],"cleave":[614,61,0.43,0.65,1.27,59],"press":[180,48,0.43,0.74,1.25,52]
}
var pool = []
var sounds = {}
var cursor = 0
var music = AudioStreamPlayer.new()
var limiter = AudioEffectHardLimiter.new()
var rng = RandomNumberGenerator.new()

func synth(id):
	var v = VOICES[id]
	var clip = AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = 44100
	var count = int(clip.mix_rate*v[2])
	var bytes = PackedByteArray()
	bytes.resize(count*2)
	var phase = 0.0
	var low = 0.0
	var chime = id in ["save","loot","counter","alarm"]
	for i in count:
		var t = float(i)/clip.mix_rate
		var u = float(i)/count
		var bend = float(u>=0.24) if chime else 1-exp(-u*5)
		phase += lerpf(v[0],v[1],bend)*TAU/clip.mix_rate
		var noise = rng.randf_range(-1,1)
		low += (noise-low)*(0.04+0.49*exp(-t*24))
		var snap = (noise-low)*v[4]*exp(-t*248)
		var tone = sin(phase)+0.29*sin(phase*2.01)
		if id=="volt":
			tone *= 0.68+0.32*cos(TAU*t*67)
		var body = lerpf(tone,low*2.7,v[3])
		var thump = sin(TAU*v[5]*(t+0.012*(1-exp(-t*95))))*exp(-t*16)
		var sample = tanh(body+snap+thump)*minf(1,t*2600)*(1-u)*(1-u)
		bytes.encode_s16(i*2,roundi(sample*29300))
	clip.data = bytes
	return clip

func _exit_tree():
	for i in AudioServer.get_bus_effect_count(0):
		if AudioServer.get_bus_effect(0,i)==limiter:
			AudioServer.remove_bus_effect(0,i)
			break

func _ready():
	# Simultaneous hits, loot chimes and explosions share one output ceiling.
	limiter.ceiling_db = -3.0
	AudioServer.add_bus_effect(0,limiter)
	music.stream = preload("res://music/high-line.ogg")
	music.stream.loop = true
	music.volume_db = -7.0
	add_child(music)
	rng.seed = 413
	for id in VOICES:
		sounds[id] = synth(id)
	for i in 20:
		var channel = AudioStreamPlayer.new()
		add_child(channel)
		pool.append(channel)

func play_fx(id, db = -9.0, pitch = 1.0):
	var channel = pool[cursor]
	cursor = (cursor+1)%pool.size()
	channel.stream = sounds[id]
	channel.pitch_scale = pitch*rng.randf_range(0.965,1.035)
	channel.volume_db = db-3.0
	channel.play()

func silence():
	music.stop()
	for voice in pool:
		voice.stop()
