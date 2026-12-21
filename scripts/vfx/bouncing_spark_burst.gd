class_name BouncingSparkBurst
extends Node3D

const HOT_CORE_COLOR := Color("FFFDF5")
const OBSIDIAN_DROP_COLOR := Color("0D1021")
const CRIMSON_DROP_COLOR := Color("6E0E24")

static var _needle_mesh: ArrayMesh

var _particles: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()


static func _get_needle_mesh() -> ArrayMesh:
	if _needle_mesh != null:
		return _needle_mesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var v_front := Vector3(0.085, 0.0, 0.0)
	var v_back := Vector3(-0.085, 0.0, 0.0)
	var v_top := Vector3(0.0, 0.013, 0.0)
	var v_bot := Vector3(0.0, -0.013, 0.0)
	var v_pz := Vector3(0.0, 0.0, 0.010)
	var v_nz := Vector3(0.0, 0.0, -0.010)

	var tris: Array[Vector3] = [
		v_front, v_top, v_pz,
		v_front, v_pz, v_bot,
		v_front, v_bot, v_nz,
		v_front, v_nz, v_top,
		v_back, v_pz, v_top,
		v_back, v_bot, v_pz,
		v_back, v_nz, v_bot,
		v_back, v_top, v_nz,
	]
	for v in tris:
		st.add_vertex(v)
	st.generate_normals()
	_needle_mesh = st.commit()
	return _needle_mesh


func setup(
	origin_world: Vector3,
	main_dir: Vector3,
	count: int,
	spread_rad: float,
	speed_min: float,
	speed_max: float,
	palette: Array[Color],
	include_oil: bool = false
) -> void:
	_rng.randomize()
	position = Vector3.ZERO
	var base_angle := atan2(main_dir.y, main_dir.x)
	var needle := _get_needle_mesh()

	for i in range(count):
		var is_oil := include_oil and (i % 4 == 3)
		var ang := base_angle + _rng.randf_range(-spread_rad, spread_rad)
		var spd := _rng.randf_range(speed_min, speed_max)
		if is_oil:
			spd *= 0.72
		var vel := Vector3(cos(ang) * spd, sin(ang) * spd + _rng.randf_range(1.0, 3.2), _rng.randf_range(-0.25, 0.25))

		var target_col: Color
		if is_oil:
			target_col = CRIMSON_DROP_COLOR if (i % 8 == 3) else OBSIDIAN_DROP_COLOR
		elif not palette.is_empty():
			target_col = palette[i % palette.size()]
		else:
			target_col = Color("F5A623")

		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.render_priority = 2 if is_oil else 3
		mat.albedo_color = target_col if is_oil else HOT_CORE_COLOR

		var mi := MeshInstance3D.new()
		mi.mesh = needle
		mi.position = origin_world + Vector3(_rng.randf_range(-0.06, 0.06), _rng.randf_range(-0.06, 0.06), 0.18)
		mi.rotation.z = atan2(vel.y, vel.x)
		if is_oil:
			mi.scale = Vector3(0.45, 1.35, 1.35)
		else:
			var len_scale := _rng.randf_range(0.85, 1.25)
			mi.scale = Vector3(len_scale, 1.0, 1.0)
		mi.material_override = mat
		add_child(mi)

		var max_life := _rng.randf_range(0.48, 0.88) if not is_oil else _rng.randf_range(0.60, 1.05)
		_particles.append({
			"mesh": mi,
			"mat": mat,
			"pos": mi.position,
			"vel": vel,
			"life": max_life,
			"max_life": max_life,
			"bounce": 0.24 if is_oil else _rng.randf_range(0.36, 0.46),
			"is_oil": is_oil,
			"target_color": target_col,
			"base_len_scale": mi.scale.x,
		})


func _process(delta: float) -> void:
	if _particles.is_empty():
		queue_free()
		return

	var drag := exp(-1.3 * delta)
	var alive := 0
	for p in _particles:
		var life: float = float(p["life"]) - delta
		p["life"] = life
		var mi: MeshInstance3D = p["mesh"]
		var mat: StandardMaterial3D = p["mat"]
		if life <= 0.0:
			mi.visible = false
			continue

		alive += 1
		var vel: Vector3 = p["vel"]
		vel.y -= 19.0 * delta
		vel.x *= drag
		vel.z *= drag
		var pos: Vector3 = (p["pos"] as Vector3) + vel * delta

		if pos.y <= 0.04:
			pos.y = 0.04
			if vel.y < -0.6:
				vel.y = absf(vel.y) * float(p["bounce"])
			else:
				vel.y = 0.0
			vel.x *= 0.74
			vel.z *= 0.74

		p["pos"] = pos
		p["vel"] = vel
		mi.position = pos

		var spd := Vector2(vel.x, vel.y).length()
		if spd > 0.2:
			mi.rotation.z = atan2(vel.y, vel.x)

		var max_life := float(p["max_life"])
		var life_rem_frac := clampf(life / max_life, 0.0, 1.0)
		var elapsed_frac := 1.0 - life_rem_frac

		if not bool(p["is_oil"]):
			var base_len := float(p["base_len_scale"])
			mi.scale.x = clampf((0.60 + spd * 0.20) * base_len, 0.40, 2.35)
			mi.scale.y = clampf(1.0 - spd * 0.03, 0.55, 1.0)
			var target_col: Color = p["target_color"]
			var col := HOT_CORE_COLOR if elapsed_frac < 0.25 else target_col
			col.a = clampf(life_rem_frac / 0.25, 0.0, 1.0) if life_rem_frac < 0.25 else 1.0
			mat.albedo_color = col
		else:
			if life_rem_frac < 0.28:
				mat.albedo_color.a = clampf(life_rem_frac / 0.28, 0.0, 1.0)

	if alive == 0:
		queue_free()
