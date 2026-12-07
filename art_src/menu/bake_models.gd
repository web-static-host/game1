extends SceneTree
## godot --path . -s res://art_src/menu/bake_models.gd
## Снимает игровые модели в позах для фона меню, чтобы при запуске не рендерить 3D-атласы.

func _initialize() -> void:
	bake.call_deferred()


func bake() -> void:
	var models := ModelSprites.new()
	root.add_child(models)
	await models.baked
	var sheets := {}
	for shape: int in ModelSprites.MODELS:
		var keys := ["body/%d/0/4/0" % shape]
		for female in 2:
			keys.append("face/1/0/%d/%d/0" % [female, ModelSprites.face_style_of(shape)])
		for key: String in keys:
			var sheet = models.sheets.get(key)
			if sheet == null:
				sheet = await models._sheet(key, 0)
			if sheet == null:
				push_error("Unable to bake %s: %s" % [key, models._error])
				quit(1)
				return
			sheets[key] = half_size(sheet)
	var pack := Resource.new()
	pack.set_meta("sheets", sheets)
	var result := ResourceSaver.save(pack, "res://assets/menu/model_sheets.res", ResourceSaver.FLAG_COMPRESS)
	quit(result)


func half_size(sheet: Dictionary) -> Dictionary:
	var image: Image = sheet["tex"].get_image()
	image.clear_mipmaps()
	image.resize(image.get_width() / 2, image.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	image.generate_mipmaps()
	var frames: Dictionary = sheet["frames"].duplicate(true)
	for frame: Dictionary in frames.values():
		var r: Rect2 = frame["region"]
		frame["region"] = Rect2(r.position * 0.5, r.size * 0.5)
		for key in ["foot", "hand", "eye_r"]:
			frame[key] *= 0.5
		for i in frame["eyes"].size():
			frame["eyes"][i] *= 0.5
	return {"tex": ImageTexture.create_from_image(image), "ppm": sheet["ppm"] * 0.5, "frames": frames}
