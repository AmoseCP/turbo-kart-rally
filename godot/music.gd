extends Node

# Short generated instruments keep playback independent of files and frame rate.
var lead := AudioStreamPlayer.new()
var bass := AudioStreamPlayer.new()
var notes := {}
var beat := 0
var wait := 0.0
const MELODY = [64,67,69,71,72,0,71,67,62,64,67,69,67,0,64,62,
	60,64,69,72,76,74,72,69,67,64,62,59,60,0,62,0]
const ROOT = [48,43,45,41,48,47,45,43]

func _ready():
	add_child(lead)
	add_child(bass)
	lead.volume_db = -24
	bass.volume_db = -20
	for pitch in MELODY+ROOT:
		if pitch==0 or notes.has(pitch): continue
		var wav := AudioStreamWAV.new()
		wav.mix_rate = 22050
		wav.format = AudioStreamWAV.FORMAT_8_BITS
		var samples := PackedByteArray()
		var freq = 440*pow(2,(pitch-69)/12.0)
		for i in 5100:
			var phase = TAU*freq*i/wav.mix_rate
			var wave = sin(phase)+0.32*sin(phase*2)+0.17*sin(phase*3)
			samples.append(int(wave*76*minf(i/80.0,1)*pow(1.0-i/5100.0,2))&255)
		wav.data = samples
		notes[pitch] = wav

func tick(dt, racing, final_lap):
	wait -= dt
	if wait>0: return
	wait += (0.115 if final_lap else 0.14) if racing else 0.19
	var note = MELODY[beat]
	if note:
		lead.stream = notes[note]
		lead.play()
	if beat%2==0:
		bass.stream = notes[ROOT[beat>>2]]
		bass.play()
	beat = (beat+1)%MELODY.size()
