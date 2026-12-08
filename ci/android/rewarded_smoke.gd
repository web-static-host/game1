extends SceneTree

var _earned := 0

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	print("RSYA_SMOKE app started")
	var plugin := Engine.get_singleton("GavrikiRewardedAds")
	if plugin == null:
		push_error("RSYA_SMOKE Godot plugin missing")
		quit(1)
		return

	var ads = load("res://scripts/game/rewarded_ads.gd").new()
	root.add_child(ads)
	var until := Time.get_ticks_msec() + 55_000
	while not ads.available and Time.get_ticks_msec() < until:
		await create_timer(0.25).timeout
	if not ads.available:
		push_error("RSYA_SMOKE no demo ad available")
		quit(2)
		return

	print("RSYA_SMOKE demo ad ready")
	ads.show_ad(func() -> void:
		_earned += 1
		print("RSYA_SMOKE reward count ", _earned),
		func() -> void:
			push_error("RSYA_SMOKE show failed"))
	until = Time.get_ticks_msec() + 85_000
	while ads.showing and Time.get_ticks_msec() < until:
		await create_timer(0.25).timeout
	print("RSYA_SMOKE finished showing=", ads.showing, " rewards=", _earned)
	quit(0 if not ads.showing and _earned == 1 else 3)
