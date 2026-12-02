class_name AudioDirector
extends Node

# Owns all of Vesperglass's sound: mixer buses, ambience and music beds, a pool
# for one-shot effects, the seam hum (whose pitch tracks the player's w),
# footsteps, grinding stone for moving slices, and the positional portal hum.
# Every call is safe if a sound file is missing: the game simply stays quiet.

const AUDIO_DIR := "res://assets/audio/"
const SFX_BUS := "Vesper SFX"
const AMBIENCE_BUS := "Vesper Ambience"
const MUSIC_BUS := "Vesper Music"
const STEP_STRIDE := 2.05
const POOL_SIZE := 10
const W_LOW := 0.35
const W_HIGH := 7.65

## Emitted for every one-shot that actually plays (tests listen to this).
signal played(sound_name: String)

var _cache: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _ambience: AudioStreamPlayer
var _music: AudioStreamPlayer
var _hum: AudioStreamPlayer
var _grind: AudioStreamPlayer
var _portal: AudioStreamPlayer3D
var _step_distance := 0.0
var _last_step := -1
var _hum_db := -60.0
var _notice_cooldown := 0.0
var enabled := true


func configure(stage: String) -> void:
	_ensure_buses()
	for index in POOL_SIZE:
		var voice := AudioStreamPlayer.new()
		voice.bus = SFX_BUS
		add_child(voice)
		_pool.append(voice)

	var bed := "amb_keep"
	if stage == "level_two":
		bed = "amb_saltbreak"
	elif stage == "level_three":
		bed = "amb_index"
	_ambience = _make_loop_player(bed, AMBIENCE_BUS, -5.0)
	_music = _make_loop_player("music_vesper", MUSIC_BUS, -9.0)
	_hum = _make_loop_player("seam_hum_loop", SFX_BUS, -60.0)
	_grind = _make_loop_player("stone_grind_loop", SFX_BUS, -60.0, false)


func _process(delta: float) -> void:
	_notice_cooldown = maxf(0.0, _notice_cooldown - delta)


func _ensure_buses() -> void:
	for bus_name in [SFX_BUS, AMBIENCE_BUS, MUSIC_BUS]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			var created := AudioServer.bus_count - 1
			AudioServer.set_bus_name(created, bus_name)
			AudioServer.set_bus_send(created, "Master")
	var sfx_index := AudioServer.get_bus_index(SFX_BUS)
	if sfx_index != -1 and AudioServer.get_bus_effect_count(sfx_index) == 0:
		var reverb := AudioEffectReverb.new()
		reverb.room_size = 0.7
		reverb.damping = 0.55
		reverb.wet = 0.14
		reverb.dry = 1.0
		AudioServer.add_bus_effect(sfx_index, reverb)
	# A limiter on Master keeps rare coincident one-shots (heart, bell, seal and a
	# hard landing together) from clipping; normal play stays well below it.
	var master := AudioServer.get_bus_index("Master")
	var limited := false
	for i in AudioServer.get_bus_effect_count(master):
		limited = limited or AudioServer.get_bus_effect(master, i) is AudioEffectHardLimiter
	if not limited:
		var limiter := AudioEffectHardLimiter.new()
		limiter.ceiling_db = -1.0
		AudioServer.add_bus_effect(master, limiter)
	var music_index := AudioServer.get_bus_index(MUSIC_BUS)
	if music_index != -1:
		AudioServer.set_bus_volume_db(music_index, -3.0)


func _load_stream(sound_name: String) -> AudioStream:
	if _cache.has(sound_name):
		return _cache[sound_name]
	var path := AUDIO_DIR + sound_name + ".wav"
	var stream: AudioStream = null
	if ResourceLoader.exists(path):
		stream = load(path) as AudioStream
	_cache[sound_name] = stream
	return stream


func _make_loop_player(
	sound_name: String,
	bus_name: String,
	volume_db: float,
	autoplay: bool = true
) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = bus_name
	player.volume_db = volume_db
	var stream := _load_stream(sound_name)
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		var bytes_per_frame := 2 * (2 if wav.stereo else 1)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / bytes_per_frame)
	player.stream = stream
	add_child(player)
	if stream != null and autoplay and enabled:
		player.play()
	return player


func play(sound_name: String, volume_db: float = 0.0, pitch: float = 1.0) -> void:
	if not enabled or _pool.is_empty():
		return
	var stream := _load_stream(sound_name)
	if stream == null:
		return
	var voice: AudioStreamPlayer = null
	for candidate in _pool:
		if not candidate.playing:
			voice = candidate
			break
	if voice == null:
		voice = _pool[0]
		_pool.append(_pool.pop_front())
	voice.stream = stream
	voice.volume_db = volume_db
	voice.pitch_scale = pitch
	voice.play()
	played.emit(sound_name)


func note(index: int, volume_db: float = -3.0) -> void:
	play("note_%d" % clampi(index, 0, 3), volume_db)


func ui_notice() -> void:
	if _notice_cooldown > 0.0:
		return
	_notice_cooldown = 0.35
	play("ui_notice", -6.0)


func footsteps(delta: float, grounded: bool, horizontal_speed: float) -> void:
	if not grounded or horizontal_speed < 0.5:
		_step_distance = STEP_STRIDE * 0.7
		return
	_step_distance += horizontal_speed * delta
	if _step_distance < STEP_STRIDE:
		return
	_step_distance = 0.0
	var variant := randi() % 4
	if variant == _last_step:
		variant = (variant + 1) % 4
	_last_step = variant
	play("step_stone_%d" % (variant + 1), randf_range(-4.0, -1.0), randf_range(0.92, 1.08))


func land(impact_speed: float) -> void:
	if impact_speed < 3.0:
		return
	play("land_thud", clampf(-14.0 + impact_speed * 1.2, -12.0, 0.0), randf_range(0.95, 1.05))


func jump() -> void:
	play("jump_whoosh", -5.0, randf_range(0.95, 1.1))


func shift_started(direction: int) -> void:
	play("shift_up" if direction > 0 else "shift_down", -3.0)


# The seam hum rises in pitch with w, so players can hear which slice they are in.
func update_seam(w: float, shifting: bool, delta: float) -> void:
	if _hum == null or _hum.stream == null:
		return
	var t := clampf((w - W_LOW) / (W_HIGH - W_LOW), 0.0, 1.0)
	_hum.pitch_scale = lerpf(0.75, 1.5, t)
	var target := -17.0 if shifting else -30.0
	_hum_db = move_toward(_hum_db, target, 60.0 * delta)
	_hum.volume_db = _hum_db
	if not _hum.playing and enabled:
		_hum.play()


# Grinding stone while slices move (0 = silent, 1 = loud and close)
func set_grind(amount: float) -> void:
	if _grind == null or _grind.stream == null:
		return
	if amount < 0.02:
		if _grind.playing:
			_grind.stop()
		return
	_grind.volume_db = lerpf(-46.0, -16.0, clampf(amount, 0.0, 1.0))
	if not _grind.playing and enabled:
		_grind.play()


func place_portal(world_position: Vector3) -> void:
	if _portal != null:
		return
	var stream := _load_stream("portal_hum_loop")
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		wav.loop_end = int(wav.data.size() / 2)
	_portal = AudioStreamPlayer3D.new()
	_portal.stream = stream
	_portal.bus = SFX_BUS
	_portal.volume_db = -6.0
	_portal.unit_size = 5.0
	_portal.max_distance = 45.0
	_portal.position = world_position
	add_child(_portal)
	if enabled:
		_portal.play()


func stop_all() -> void:
	enabled = false
	for child in get_children():
		if child is AudioStreamPlayer:
			(child as AudioStreamPlayer).stop()
		elif child is AudioStreamPlayer3D:
			(child as AudioStreamPlayer3D).stop()
