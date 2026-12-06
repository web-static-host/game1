extends SceneTree
## Запуск с графикой:
## godot --path . -s res://art_src/menu/bake_actors.gd

class Actors extends Node2D:
	const CRATE := preload("res://assets/furniture/storage/crate_wood.png")
	const STEP_COUNT := 8
	const CELL := 128.0
	const FEET := Vector2(64.0, 110.0)
	const BODY := 60.0

	func _draw() -> void:
		var hauler := {"color": Color("eea74e"), "shape": CreatureArt.Shape.ROUND, "eyes": 1}
		for i in STEP_COUNT:
			var phase := float(i) / STEP_COUNT
			var foot := FEET + Vector2(i * CELL, 0)
			hauler["pose"] = {
				"arms": [Vector2(-0.31, -0.83), Vector2(-0.31, -0.83)],
				"feet": [ModelSprites.walk_foot(phase + 0.5) * Vector2(0.14, -0.09),
					ModelSprites.walk_foot(phase) * Vector2(0.14, -0.09)],
			}
			CreatureArt.draw(self, foot, BODY, hauler, 1.0)
			var hand := CreatureArt.hand_pos(BODY, hauler, 1.0)
			var box := CRATE.get_size() * (42.0 / CRATE.get_width())
			draw_texture_rect(CRATE, Rect2(foot + Vector2(-box.x * 0.5, hand.y - box.y + 4.0), box), false)
		var rider := {"color": Color("30c4b8"), "shape": CreatureArt.Shape.TRIANGLE, "eyes": 1}
		for i in 2:
			rider["pose"] = {"closed": i == 1}
			CreatureArt.draw(self, FEET + Vector2(i * CELL, CELL), BODY, rider, 1.0)


func _initialize() -> void:
	_bake.call_deferred()


func _bake() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1024, 256)
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	root.add_child(viewport)
	viewport.add_child(Actors.new())
	await process_frame
	await RenderingServer.frame_post_draw
	var target := ProjectSettings.globalize_path("res://assets/menu/colony_actors.png")
	var result := viewport.get_texture().get_image().save_png(target)
	quit(0 if result == OK else 1)
