class_name WreckageShatterBurst
extends Node3D

var _chunks: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


func setup(
	origin_world: Vector3,
	dash_dir: int,
	count: int = 10,
	accent_col: Color = Color("E01E48")
) -> void:
	_rng.randomize()
	position = Vector3.ZERO
	var dir_sign := 1.0 if dash_dir >= 0 else -1.0
	var base_dir := Vector3(dir_sign, 0.35, 0.0).normalized()
	var base_ang := atan2(base_dir.y, base_dir.x)

	var sizes: Array[Vector3] = [
		Vector3(0.15, 0.11, 0.05),
		Vector3(0.19, 0.048, 0.048),
		Vector3(0.10, 0.065, 0.055),
		Vector3(0.085, 0.085, 0.06),
	]
	var palette: Array[Color] = [
		Color("24283D"),
		Color("D4A24C"),
		accent_col,
		Color("0D1021"),
	]

	for i in range(count):
		var ang := base_ang + _rng.randf_range(-0.62, 0.72)
		var spd := _rng.randf_range(5.5, 12.5)
		var vel := Vector3(
			cos(ang) * spd,
			sin(ang) * spd + _rng.randf_range(2.2, 6.4),
			_rng.randf_range(-1.6, 1.6)
		)
		var spin := Vector3(
			_rng.randf_range(-14.0, 14.0),
			_rng.randf_range(-14.0, 14.0),
			_rng.randf_range(-14.0, 14.0)
		)

		var col := palette[i % palette.size()]
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = col

		var box := BoxMesh.new()
		box.size = sizes[i % sizes.size()] * _rng.randf_range(0.85, 1.25)

		var mi := MeshInstance3D.new()
		mi.mesh = box
		mi.position = origin_world + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(-0.22, 0.28), _rng.randf_range(-0.10, 0.16))
		mi.rotation = Vector3(_rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU), _rng.randf_range(0.0, TAU))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.material_override = mat
		add_child(mi)

		var max_life := _rng.randf_range(1.1, 1.6)
		_chunks.append({
			"mesh": mi,
			"mat": mat,
			"pos": mi.position,
			"vel": vel,
			"spin": spin,
			"life": max_life,
		})


func _process(delta: float) -> void:
	if _chunks.is_empty():
		queue_free()
		return

	var alive := 0
	for c in _chunks:
		var life := float(c["life"]) - delta
		c["life"] = life
		var mi: MeshInstance3D = c["mesh"]
		var mat: StandardMaterial3D = c["mat"]
		if life <= 0.0:
			mi.visible = false
			continue

		alive += 1
		var vel: Vector3 = c["vel"]
		var spin: Vector3 = c["spin"]
		vel.y -= 22.0 * delta
		var pos: Vector3 = (c["pos"] as Vector3) + vel * delta

		if pos.y <= 0.05:
			pos.y = 0.05
			if vel.y < -0.5:
				vel.y = absf(vel.y) * 0.38
				spin *= 0.65
			else:
				vel.y = 0.0
				spin *= 0.35
			vel.x *= 0.68
			vel.z *= 0.68

		c["pos"] = pos
		c["vel"] = vel
		c["spin"] = spin
		mi.position = pos
		mi.rotation += spin * delta

		if life < 0.35:
			mat.albedo_color.a = clampf(life / 0.35, 0.0, 1.0)

	if alive == 0:
		queue_free()
