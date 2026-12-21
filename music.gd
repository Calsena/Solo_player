extends CanvasLayer

# Background music: M o button para i-on/off
# Maglagay ng bgm.ogg o bgm.mp3 sa project folder para sariling kanta ang tumugtog
const RATE = 22050
const BEAT = 0.5  # segundo bawat beat

@onready var hud = $"../HUB"

var player = AudioStreamPlayer.new()
var button = Button.new()

func _ready():
	player.stream = load_song()
	player.volume_db = -8.0
	add_child(player)
	player.play()

	button.text = "M"
	button.tooltip_text = "Music on/off"
	button.custom_minimum_size = Vector2(60, 34)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(toggle)
	add_child(button)

func load_song():
	for path in ["res://bgm.ogg", "res://bgm.mp3"]:
		if ResourceLoader.exists(path):
			var song = load(path)
			song.loop = true
			return song
	return make_song()

# Sariling tugtog na ginagawa sa code: 8 bar na paulit-ulit (C, G, Am, F)
func make_song():
	var bass = [48, 43, 45, 41, 48, 43, 41, 43]  # MIDI note
	var melody = [
		[72, 76, 79, 76], [74, 71, 67, 71], [72, 76, 81, 76], [77, 76, 72, 69],
		[79, 76, 72, 76], [74, 79, 83, 79], [81, 77, 72, 77], [79, 74, 71, 67],
	]
	var data = PackedByteArray()
	data.resize(int(bass.size() * 4 * BEAT * RATE) * 2)
	for bar in bass.size():
		for beat in 4:
			add_note(data, (bar * 4 + beat) * BEAT, BEAT, melody[bar][beat], 0.22)
		add_note(data, bar * 4 * BEAT, 4 * BEAT, bass[bar], 0.2)

	var song = AudioStreamWAV.new()
	song.format = AudioStreamWAV.FORMAT_16_BITS
	song.mix_rate = RATE
	song.data = data
	song.loop_mode = AudioStreamWAV.LOOP_FORWARD
	song.loop_end = data.size() / 2
	return song

func add_note(data, start, length, note, volume):
	var frequency = 440.0 * pow(2.0, (note - 69) / 12.0)
	var first = int(start * RATE)
	for i in int(length * RATE):
		var time = float(i) / RATE
		# Mabilis na pasok, dahan-dahang hina para walang lagitik
		var fade = min(time / 0.02, 1.0) * (1.0 - time / length)
		var value = sin(TAU * frequency * time) * volume * fade
		var at = (first + i) * 2
		data.encode_s16(at, clampi(data.decode_s16(at) + int(value * 32767), -32768, 32767))

func toggle():
	player.stream_paused = not player.stream_paused
	button.modulate.a = 0.5 if player.stream_paused else 1.0

func _process(_delta):
	button.position = hud.status.position + Vector2(128, -38)

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_M:
			toggle()
