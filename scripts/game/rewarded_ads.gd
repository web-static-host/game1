class_name RewardedAds
extends Node

const PLUGIN := "GavrikiRewardedAds"

var available := false
var privacy_required := false
var showing := false
var _plugin: Object
var _reward: Callable
var _failed: Callable


func is_configured() -> bool:
	return _plugin != null


func _ready() -> void:
	var unit_id := str(ProjectSettings.get_setting("rewarded_ads/unit_id", ""))
	if unit_id.is_empty() or not Engine.has_singleton(PLUGIN):
		return
	_plugin = Engine.get_singleton(PLUGIN)
	_plugin.connect("availability", _on_availability)
	_plugin.connect("reward_earned", _on_reward_earned)
	_plugin.connect("ad_closed", _on_ad_closed)
	if _plugin.has_signal("privacy_required"):
		_plugin.connect("privacy_required", _on_privacy_required)
		_plugin.connect("privacy_opened", _on_privacy_opened)
		_plugin.connect("privacy_closed", _on_privacy_closed)
	_plugin.prepare(unit_id)


func show_ad(reward: Callable, failed: Callable) -> bool:
	if not available or showing or _plugin == null:
		return false
	available = false
	showing = true
	_reward = reward
	_failed = failed
	_plugin.showReward()
	return true


func show_privacy() -> void:
	if privacy_required and not showing and _plugin != null:
		showing = true
		_plugin.showPrivacy()


func _on_availability(ready: bool) -> void:
	available = ready


func _on_privacy_required(required: bool) -> void:
	privacy_required = required


func _on_reward_earned() -> void:
	if showing and _reward.is_valid():
		var grant := _reward
		_reward = Callable()
		grant.call()


func _on_ad_closed(failed: bool) -> void:
	showing = false
	_reward = Callable()
	if failed and _failed.is_valid():
		_failed.call()
	_failed = Callable()


func _on_privacy_closed() -> void:
	showing = false


func _on_privacy_opened() -> void:
	showing = true
