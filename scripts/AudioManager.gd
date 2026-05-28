extends Node

class_name AudioManager

var music_player: AudioStreamPlayer
var sound_player: AudioStreamPlayer

var current_music = ""

func _ready():
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	add_child(music_player)
	
	sound_player = AudioStreamPlayer.new()
	sound_player.bus = "Master"
	add_child(sound_player)
	
	create_sounds()

func create_sounds():
	pass

func play_background_music(music_type: String = "dungeon"):
	if current_music == music_type:
		return
	
	current_music = music_type
	music_player.stop()
	
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 44100
	var playback: AudioStreamGeneratorPlayback = music_player.stream
	music_player.stream = generator
	playback = music_player.play()
	
	if music_type == "dungeon":
		play_dungeon_music(playback)
	elif music_type == "battle":
		play_battle_music(playback)
	elif music_type == "menu":
		play_menu_music(playback)

func play_dungeon_music(playback: AudioStreamGeneratorPlayback):
	var frames = playback.get_frames_available()
	var time = 0.0
	var freq = 80.0
	
	for i in range(frames):
		var sample = sin(time * freq * PI * 2) * 0.1
		sample += sin(time * (freq * 1.5) * PI * 2) * 0.05
		sample *= 0.5 + 0.5 * sin(time * 0.5)
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func play_battle_music(playback: AudioStreamGeneratorPlayback):
	var frames = playback.get_frames_available()
	var time = 0.0
	var freq = 120.0
	
	for i in range(frames):
		var sample = sin(time * freq * PI * 2) * 0.15
		sample += sin(time * (freq * 2) * PI * 2) * 0.08
		sample *= 0.6 + 0.4 * sin(time * 2)
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func play_menu_music(playback: AudioStreamGeneratorPlayback):
	var frames = playback.get_frames_available()
	var time = 0.0
	var freq = 60.0
	
	for i in range(frames):
		var sample = sin(time * freq * PI * 2) * 0.08
		sample += sin(time * (freq * 1.25) * PI * 2) * 0.04
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func play_sound(sound_type: String):
	var generator = AudioStreamGenerator.new()
	generator.mix_rate = 44100
	sound_player.stream = generator
	var playback: AudioStreamGeneratorPlayback = sound_player.play()
	
	var frames = 22050
	var time = 0.0
	
	match sound_type:
		"attack":
			generate_attack_sound(playback, frames)
		"hit":
			generate_hit_sound(playback, frames)
		"chest":
			generate_chest_sound(playback, frames)
		"level_up":
			generate_level_up_sound(playback, frames)
		"trap":
			generate_trap_sound(playback, frames)
		"step":
			generate_step_sound(playback, frames)

func generate_attack_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var sample = sin(time * 400 * PI * 2) * envelope * 0.3
		sample += sin(time * 800 * PI * 2) * envelope * 0.15
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func generate_hit_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var sample = sin(time * 200 * PI * 2) * envelope * 0.4
		sample += noise(time) * envelope * 0.2
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func generate_chest_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var freq = 600 + 400 * envelope
		var sample = sin(time * freq * PI * 2) * envelope * 0.3
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func generate_level_up_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var note = int(float(i) / 2000.0)
		var freqs = [523, 659, 784, 1047]
		var freq = freqs[min(note, freqs.size() - 1)]
		var sample = sin(time * freq * PI * 2) * envelope * 0.25
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func generate_trap_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var sample = noise(time * 10) * envelope * 0.4
		sample -= sin(time * 150 * PI * 2) * envelope * 0.2
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func generate_step_sound(playback, frames):
	var time = 0.0
	for i in range(frames):
		var envelope = 1.0 - float(i) / float(frames)
		var sample = noise(time * 20) * envelope * 0.15
		playback.push_frame(Vector2(sample, sample))
		time += 1.0 / 44100.0

func noise(x: float) -> float:
	return sin(x * 12.9898) * 43758.5453 % 1.0 * 2.0 - 1.0

func stop_music():
	music_player.stop()
	current_music = ""

func set_music_volume(volume: float):
	music_player.volume_db = linear_to_db(volume)

func set_sound_volume(volume: float):
	sound_player.volume_db = linear_to_db(volume)
