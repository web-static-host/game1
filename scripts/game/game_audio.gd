class_name GameAudio
extends Node2D
## Короткие звуки работы и событий колонии.

const IMPACT_SOUNDS := {
	"soil": preload("res://assets/sound/dig_soil.wav"),
	"stone": preload("res://assets/sound/dig_stone.wav"),
	"ore": preload("res://assets/sound/pickaxe.wav"),
	"hammer": preload("res://assets/sound/hammer.wav"),
	"axe": preload("res://assets/sound/chop.wav"),
	"boulder": preload("res://assets/sound/boulder.wav"),
}
const DELIVERY := preload("res://assets/sound/delivery.wav")
const COMPLETE := preload("res://assets/sound/complete.wav")
const DISCOVERY := preload("res://assets/sound/discovery.wav")
const RESEARCH := preload("res://assets/sound/research.wav")
const WARNING := preload("res://assets/sound/warning.wav")
const ALERT := preload("res://assets/sound/alert.wav")
const MAX_IMPACTS := 12

var enabled := true
var _impacts: Array[AudioStreamPlayer2D] = []
var _delivery: AudioStreamPlayer2D
var _complete: AudioStreamPlayer
var _discovery: AudioStreamPlayer
var _research: AudioStreamPlayer
var _warning: AudioStreamPlayer
var _alert: AudioStreamPlayer
var _next_alert := 0
var _next_warning := 0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	for i in MAX_IMPACTS:
		_impacts.append(_world_sound(null, -17.0))
	_delivery = _world_sound(DELIVERY, -10.0)
	_complete = _sound(COMPLETE, -9.0)
	_discovery = _sound(DISCOVERY, -12.0)
	_research = _sound(RESEARCH, -12.0)
	_warning = _sound(WARNING, -14.0)
	_alert = _sound(ALERT, -12.0)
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
		for voice in _impacts:
			voice.stop()
		for player in [_delivery, _complete, _discovery, _research, _warning, _alert]:
			player.stop()


func _play_at(player: AudioStreamPlayer2D, where: Vector2, stream: AudioStream) -> void:
	if not enabled or player.playing:
		return
	var camera := get_viewport().get_camera_2d()
	if camera != null and camera.get_screen_center_position().distance_squared_to(where) > player.max_distance ** 2:
		return
	player.stream = stream
	player.global_position = where
	player.pitch_scale = _rng.randf_range(0.90, 1.10)
	player.play()


static func digging_sound(material: int) -> String:
	if material in [Mat.IRON_ORE, Mat.COPPER_ORE, Mat.SILVER_ORE, Mat.GOLD_ORE, Mat.URANIUM_ORE]:
		return "ore"
	if material in [Mat.TOPSOIL, Mat.CLAY, Mat.SAND, Mat.GRAVEL, Mat.AQUIFER]:
		return "soil"
	return "stone"


func impact_at(kind: String, where: Vector2) -> void:
	if not enabled:
		return
	for voice in _impacts:
		if not voice.playing:
			_play_at(voice, where, IMPACT_SOUNDS[kind])
			return


func deliver_at(where: Vector2) -> void:
	_play_at(_delivery, where, DELIVERY)


func complete() -> void:
	if enabled and not _complete.playing:
		_complete.play()


func discovery() -> void:
	if enabled and not _discovery.playing:
		_discovery.play()


func research() -> void:
	if enabled and not _research.playing:
		_research.play()


func warning() -> void:
	var now := Time.get_ticks_msec()
	if enabled and not _alert.playing and now >= _next_warning:
		_next_warning = now + 1800
		_warning.play()


func alert() -> void:
	var now := Time.get_ticks_msec()
	if enabled and now >= _next_alert:
		_next_alert = now + 2400
		_warning.stop()
		_alert.play()
