extends RefCounted
## Short unpitched Foley for the instant of contact. Keep each transient
## independent of engine time dilation. Local seeds never change AI rolls.
const RATE:=24000
# Tail, start of noise decay, body frequency, skin snap, chest, fabric.
const BANK:={
	"glance":[.102,97.,133.,.61,.32,.11],
	"knuckle":[.137,77.,91.,.68,.50,.08],
	"palm":[.166,108.,69.,.83,.54,.046],
	"elbow":[.148,96.,82.,.72,.64,.15],
	"cloth":[.164,28.,172.,.24,.09,.68],
	"grip":[.122,63.,159.,.47,.22,.33],
	"boot":[.226,60.,62.,.54,.72,.2],
	"body":[.182,54.,73.,.34,.63,.23],
	"floor":[.346,41.,52.,.67,.8,.33],
	"edge":[.098,76.,225.,.43,.16,.28],
}
var waves:={}
var voices: Array[AudioStreamPlayer]=[]
var turn:=0

func prepare(owner: Node) -> void:
	for i in 5:
		var voice:=AudioStreamPlayer.new()
		voice.bus=&"World"
		owner.add_child(voice)
		voices.append(voice)
	for key in BANK:
		waves[key]=make(BANK[key],key.hash())

func make(row:Array, seed_value:int) -> AudioStreamWAV:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_value
	var pcm:=PackedByteArray()
	var count:=ceili(float(row[0])*RATE)
	pcm.resize(count*2)
	var previous:=.0
	var mid:=.0
	var ring:=.0
	for i in count:
		var t:=float(i)/RATE
		var n:=rng.randf_range(-1.,1.)
		var snap:float=(n-.68*previous)*row[3]*exp(-row[1]*t)
		previous=n
		mid=lerpf(mid,n,.365)
		ring=lerpf(ring,mid,.116)
		var cloth:float=(mid-ring)*row[5]*2.26*exp(-t*3.8/row[0])
		var phase:float=TAU*(row[2]*t+.78*(1.-exp(-124.*t)))
		var thud:float=(sin(phase)+.276*sin(phase*2.63)+ring*.54)*row[4]*exp(-4.86*t/row[0])
		var env:float=smoothstep(.0,.00086,t)*(1.-smoothstep(.691*row[0],row[0],t))
		pcm.encode_s16(i*2,roundi(28400.*env*tanh(snap+cloth+thud)))
	var sample:=AudioStreamWAV.new()
	sample.mix_rate=RATE
	sample.data=pcm
	sample.format=AudioStreamWAV.FORMAT_16_BITS
	return sample

func play(kind:String,db:float) -> void:
	if voices.is_empty():return
	var p:=voices[turn%voices.size()]
	p.stream=waves[kind]
	p.volume_db=clampf(db,-28.,-5.)
	p.pitch_scale=[1.03,.967,.99,1.052,.952,1.0][turn%6]
	turn+=1
	p.play()

func strike_kind(form:String) -> String:
	match form:
		"jab","backfist","folding_arm","centre_left","parry","high_guard":return "glance"
		"rib","shaft","knee","shoulder","low_cross","centre_right","catch_knee","switch_knee":return "body"
		"flying_side","tornado","kick","stamp","side_kick","axe_kick","spin","sickle","flying","sweep_low":return "boot"
		"palm","guard_palm","double_palm","long_palm","wrist_palm","pole_check","lift_palm","thread_palm":return "palm"
		"turning_elbow","elbow","reverse_elbow","catch_elbow","hammer","smash","hilt_turn","pole_elbow":return "elbow"
	return "knuckle"
