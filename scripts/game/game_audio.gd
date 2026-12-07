class_name GameAudio
extends Node2D
## Короткие звуки событий и фоновый ветер, слышимый возле поверхности.

const PICKAXE := preload("res://assets/sound/pickaxe.wav")
const DELIVERY := preload("res://assets/sound/delivery.wav")
const COMPLETE := preload("res://assets/sound/complete.wav")
const ALERT := preload("res://assets/sound/alert.wav")
const WIND := preload("res://assets/sound/wind.wav")

var enabled := true
var _pickaxe: AudioStreamPlayer2D
var _delivery: AudioStreamPlayer2D
var _complete: AudioStreamPlayer
var _alert: AudioStreamPlayer
var _wind: AudioStreamPlayer
var _next_alert := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_pickaxe = _world_sound(PICKAXE, -9.0)
	_delivery = _world_sound(DELIVERY, -10.0)
	_complete = _sound(COMPLETE, -9.0)
	_alert = _sound(ALERT, -12.0)
	var loop := WIND.duplicate() as AudioStreamWAV
	loop.loop_mode = AudioStreamWAV.LOOP_FORWARD
	loop.loop_end = roundi(loop.get_length() * loop.mix_rate)
	_wind = _sound(loop, -65.0)
	enabled = bool(Settings.get_value("sound"))


func _world_sound(stream: AudioStream, volume: float) -> AudioStreamPlayer2D:
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.volume_db = volume
	player.max_distance = 660.0
	player.panning_strength = 0.45
	add_child(player)
	return player


func _sound(stream: AudioStream, volume: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume
	add_child(player)
	return player


func set_enabled(on: bool) -> void:
	enabled = on
	if not enabled:
		for player in [_pickaxe, _delivery, _complete, _alert, _wind]:
			player.stop()


func _play_at(player: AudioStreamPlayer2D, where: Vector2) -> void:
	if not enabled or player.playing:
		return
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.get_screen_center_position().distance_squared_to(where) > player.max_distance ** 2:
		return
	player.global_position = where
	player.pitch_scale = _rng.randf_range(0.90, 1.10)
	player.play()


func dig_at(where: Vector2) -> void:
	_play_at(_pickaxe, where)


func deliver_at(where: Vector2) -> void:
	_play_at(_delivery, where)


func complete() -> void:
	if enabled and not _complete.playing:
		_complete.play()


func alert() -> void:
	var now := Time.get_ticks_msec()
	if enabled and now >= _next_alert:
		_next_alert = now + 2400
		_alert.play()


func update_wind(delta: float, sky_fraction: float) -> void:
	if not enabled:
		return
	if sky_fraction > 0.0 and not _wind.playing:
		_wind.play()
	if _wind.playing:
		var target := lerpf(-65.0, -23.0, sqrt(sky_fraction))
		_wind.volume_db = move_toward(_wind.volume_db, target, delta * 55.0)
		if sky_fraction <= 0.0 and _wind.volume_db <= -64.0:
			_wind.stop()
