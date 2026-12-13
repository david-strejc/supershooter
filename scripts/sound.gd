extends Node

const VOICES = {
	"zip":[475,92,0.09,0.35],"buck":[122,34,0.25,0.78],"needle":[1660,192,0.24,0.12],
	"comet":[212,38,0.4,0.41],"volt":[990,366,0.13,0.35],"swap":[560,970,0.052,0.13],
	"jump":[215,641,0.12,0.04],"dash":[640,56,0.17,0.65],"hurt":[321,85,0.345,0.42],
	"enemy":[696,334,0.145,0.17],"break":[154,28,0.32,0.77],"save":[472,1416,0.28,0.0],
	"kick":[148,36,0.22,0.04],"snare":[258,72,0.13,0.82],"hat":[2390,3840,0.054,0.95],
	"bass":[110,109,0.208,0.01],"lead":[330,328,0.36,0.0],"alarm":[240,640,0.28,0.05],
	"land":[157,52,0.151,0.52],"step":[293,130,0.087,0.72],"boom":[105,32,0.81,0.42]
}
var pool = []
var sounds = {}
var cursor = 0
var step = -1

func _ready():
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
	channel.volume_db = db
	channel.play()

func beat(clock,level):
	var tick = int(clock*(9.6+level*0.5))
	if step == tick:
		return
	step = tick
	if tick%8 in [0,3]:
		play_fx("kick",-10)
	if tick%8==4:
		play_fx("snare",-15)
	if tick%2==0:
		play_fx("hat",-20)
	if tick%8 in [0,2,3,6,7]:
		var note = [0,0,3,0,-2,5,-5,-2][(tick/8)%8]+(12 if tick%8==6 else 0)
		play_fx("bass",-16,0.667*pow(2,note/12.0))
	if tick%16 in [0,6,9,12]:
		var lead = [0,7,10,7,3,7,12,10,0,3,-2,7,-5,0,3,-2][(tick/16*4+tick%16/4)%16]
		play_fx("lead",-23,pow(2.0,(lead+level*2-5)/12.0))
