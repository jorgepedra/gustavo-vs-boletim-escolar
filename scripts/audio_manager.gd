extends Node
## Autoload AudioManager.
## Toca músicas e efeitos sonoros (WAV gerados em assets/audio) e controla
## os volumes dos barramentos Master, Music e SFX.

const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"
const SFX_VOICES := 10
const AUDIO_DIR := "res://assets/audio/"

var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cache: Dictionary = {}
var _music_cache: Dictionary = {}
var current_music: String = ""
var _next_voice: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_buses()
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)
	for i in range(SFX_VOICES):
		var player := AudioStreamPlayer.new()
		player.name = "SfxPlayer%d" % i
		player.bus = BUS_SFX
		add_child(player)
		_sfx_players.append(player)
	apply_volumes(SaveManager.master_volume, SaveManager.music_volume, SaveManager.sfx_volume)


func _setup_buses() -> void:
	for bus_name in [BUS_MUSIC, BUS_SFX]:
		if AudioServer.get_bus_index(bus_name) != -1:
			continue
		AudioServer.add_bus()
		var idx := AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, bus_name)
		AudioServer.set_bus_send(idx, "Master")


func _bus_index(bus_name: String) -> int:
	if bus_name == "Master":
		return 0
	return AudioServer.get_bus_index(bus_name)


func _set_bus_linear(bus_name: String, linear: float) -> void:
	var idx := _bus_index(bus_name)
	if idx < 0:
		return
	var value := clampf(linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, value <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.001, value)))


func apply_volumes(master: float, music: float, sfx: float) -> void:
	_set_bus_linear("Master", master)
	_set_bus_linear(BUS_MUSIC, music)
	_set_bus_linear(BUS_SFX, sfx)


func _load_stream(path: String) -> AudioStream:
	if not ResourceLoader.exists(path):
		return null
	var res := load(path)
	if res is AudioStream:
		return res as AudioStream
	return null


## Toca uma música em loop (menu, batalha, chefe final). Ignora se já estiver tocando.
func play_music(track: String) -> void:
	if track == current_music and _music_player != null and _music_player.playing:
		return
	current_music = track
	if track == "":
		if _music_player != null:
			_music_player.stop()
		return
	if not _music_cache.has(track):
		var stream := _load_stream(AUDIO_DIR + "music_%s.wav" % track)
		if stream != null and stream is AudioStreamWAV:
			var wav := (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			wav.loop_end = int(wav.get_length() * float(wav.mix_rate))
			stream = wav
		_music_cache[track] = stream
	var music: AudioStream = _music_cache[track]
	if music == null or _music_player == null:
		return
	_music_player.stream = music
	_music_player.volume_db = -5.0
	_music_player.play()


func stop_music() -> void:
	current_music = ""
	if _music_player != null:
		_music_player.stop()


## Toca um efeito sonoro curto. Se o arquivo não existir, não faz nada.
func play_sfx(sfx_name: String, volume_db: float = -2.0, pitch_variation: float = 0.05) -> void:
	if sfx_name == "" or _sfx_players.is_empty():
		return
	if not _sfx_cache.has(sfx_name):
		_sfx_cache[sfx_name] = _load_stream(AUDIO_DIR + "sfx_%s.wav" % sfx_name)
	var stream: AudioStream = _sfx_cache[sfx_name]
	if stream == null:
		return
	var player := _pick_voice()
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = 1.0 + randf_range(-pitch_variation, pitch_variation)
	player.play()


func _pick_voice() -> AudioStreamPlayer:
	for player in _sfx_players:
		if not player.playing:
			return player
	var chosen := _sfx_players[_next_voice % _sfx_players.size()]
	_next_voice += 1
	return chosen
