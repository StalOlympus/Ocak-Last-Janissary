class_name ArtisticOneBitProfile
extends Resource

## Ported configuration profile for Fronkon Games - Artistic: One Bit (URP).

enum BlendMode {
	ADDITIVE = 0,
	BURN = 1,
	COLOR = 2,
	DARKEN = 3,
	DARKER = 4,
	DIFFERENCE = 5,
	DIVIDE = 6,
	DODGE = 7,
	HARD_MIX = 8,
	HUE = 9,
	HARD_LIGHT = 10,
	LIGHTEN = 11,
	LIGHTER = 12,
	MULTIPLY = 13,
	OVERLAY = 14,
	SCREEN = 15,
	SOLID = 16,
	SOFT_LIGHT = 17,
	PIN_LIGHT = 18,
	SATURATION = 19,
	SUBTRACT = 20,
	VIVID_LIGHT = 21,
	LUMINOSITY = 22,
}

enum ColorMode {
	SOLID = 0,
	GRADIENT = 1,
	HORIZONTAL = 2,
	VERTICAL = 3,
	CIRCULAR = 4,
}

@export var preset_name: String = "Custom"
@export_range(0.0, 1.0, 0.01) var intensity: float = 0.0

@export_group("One Bit")
@export_range(0.0, 10.0, 0.05) var edges: float = 0.5
@export_range(0.0, 10.0, 0.05) var noise_strength: float = 0.25
@export_range(0.0, 5.0, 0.05) var noise_seed: float = 1.7
@export var blend_mode: BlendMode = BlendMode.MULTIPLY
@export var color_mode: ColorMode = ColorMode.SOLID
@export var tint_color: Color = Color.WHITE
@export var color0: Color = Color.WHITE
@export var color1: Color = Color.WHITE
@export var gradient: Gradient
@export_range(0.0, 1.0, 0.01) var lum_range_min: float = 0.0
@export_range(0.0, 1.0, 0.01) var lum_range_max: float = 1.0
@export_range(0.0, 10.0, 0.05) var gradient_radius: float = 2.0
@export_range(0.0, 2.0, 0.01) var gradient_horizontal_offset: float = 1.0
@export_range(0.0, 2.0, 0.01) var gradient_vertical_offset: float = 1.0
@export_range(1, 255, 1) var red_count: int = 255
@export_range(1, 255, 1) var green_count: int = 255
@export_range(1, 255, 1) var blue_count: int = 255
@export var invert_color: bool = false

@export_group("Color Adjust")
@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0
@export_range(0.0, 10.0, 0.01) var contrast: float = 1.0
@export_range(0.1, 10.0, 0.01) var gamma: float = 1.0
@export_range(0.0, 1.0, 0.01) var hue: float = 0.0
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0

@export_group("Pixel Alignment")
@export var use_virtual_resolution: bool = true
@export var virtual_resolution: Vector2 = Vector2(480.0, 270.0)

var _cached_grad_tex: GradientTexture1D
var _cached_grad_ref: Gradient


func apply_to_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	mat.set_shader_parameter(&"intensity", intensity)
	mat.set_shader_parameter(&"edges", edges)
	mat.set_shader_parameter(&"noise_strength", noise_strength)
	mat.set_shader_parameter(&"noise_seed", noise_seed)
	mat.set_shader_parameter(&"invert_color", invert_color)
	mat.set_shader_parameter(&"blend_mode", int(blend_mode))
	mat.set_shader_parameter(&"color_mode", int(color_mode))
	mat.set_shader_parameter(&"tint_color", tint_color)
	mat.set_shader_parameter(&"color0", color0)
	mat.set_shader_parameter(&"color1", color1)

	if gradient != null:
		if _cached_grad_tex == null or _cached_grad_ref != gradient:
			_cached_grad_ref = gradient
			_cached_grad_tex = GradientTexture1D.new()
			_cached_grad_tex.width = 256
			_cached_grad_tex.gradient = gradient
		mat.set_shader_parameter(&"gradient_tex", _cached_grad_tex)
		mat.set_shader_parameter(&"use_gradient_tex", true)
	else:
		mat.set_shader_parameter(&"use_gradient_tex", false)

	mat.set_shader_parameter(&"lum_range_min", lum_range_min)
	mat.set_shader_parameter(&"lum_range_max", lum_range_max)
	mat.set_shader_parameter(&"gradient_radius", gradient_radius)
	mat.set_shader_parameter(&"gradient_horizontal_offset", gradient_horizontal_offset)
	mat.set_shader_parameter(&"gradient_vertical_offset", gradient_vertical_offset)
	mat.set_shader_parameter(&"red_count", red_count)
	mat.set_shader_parameter(&"green_count", green_count)
	mat.set_shader_parameter(&"blue_count", blue_count)

	mat.set_shader_parameter(&"brightness", brightness)
	mat.set_shader_parameter(&"contrast", contrast)
	mat.set_shader_parameter(&"gamma", gamma)
	mat.set_shader_parameter(&"hue", hue)
	mat.set_shader_parameter(&"saturation", saturation)

	mat.set_shader_parameter(&"use_virtual_resolution", use_virtual_resolution)
	mat.set_shader_parameter(&"virtual_resolution", virtual_resolution)


static func _make_gradient(colors: PackedColorArray, offsets: PackedFloat32Array) -> Gradient:
	var g := Gradient.new()
	g.colors = colors
	g.offsets = offsets
	return g


static func create_impact_cut_preset(accent: Color, inverted: bool) -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Impact Cut"
	p.intensity = 0.95
	p.edges = 1.8
	p.noise_strength = 0.35
	p.noise_seed = 2.1
	p.blend_mode = BlendMode.SOLID
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("080914"), accent, Color("FFFDF5")]),
		PackedFloat32Array([0.0, 0.5, 1.0])
	)
	p.invert_color = inverted
	return p


static func create_execution_slowmo_preset(weight: float, accent: Color, inverted: bool) -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Execution Slow-Mo"
	p.intensity = clampf(weight, 0.0, 1.0)
	p.edges = 0.95
	p.noise_strength = 0.30
	p.noise_seed = 1.7
	p.blend_mode = BlendMode.MULTIPLY
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("0B1024"), accent, Color("FFB224"), Color("FFFDF5")]),
		PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	)
	p.invert_color = inverted
	return p


static func create_woodblock_ink() -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Woodblock Ink"
	p.intensity = 1.0
	p.edges = 1.15
	p.noise_strength = 0.42
	p.noise_seed = 1.35
	p.blend_mode = BlendMode.SOLID
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("0D1021"), Color("F2ECE1")]),
		PackedFloat32Array([0.0, 1.0])
	)
	return p


static func create_crimson_manga() -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Crimson Manga"
	p.intensity = 1.0
	p.edges = 1.05
	p.noise_strength = 0.34
	p.noise_seed = 1.7
	p.blend_mode = BlendMode.MULTIPLY
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("0B0914"), Color("E01E48"), Color("FF9E44"), Color("FFFDF5")]),
		PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	)
	return p


static func create_ottoman_brass() -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Ottoman Brass"
	p.intensity = 1.0
	p.edges = 0.90
	p.noise_strength = 0.28
	p.noise_seed = 1.7
	p.blend_mode = BlendMode.MULTIPLY
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("0C1226"), Color("6B5B95"), Color("D4A24C"), Color("FFF6DF")]),
		PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	)
	return p


static func create_cyber_phosphor() -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Cyber Phosphor"
	p.intensity = 1.0
	p.edges = 0.95
	p.noise_strength = 0.32
	p.noise_seed = 1.7
	p.blend_mode = BlendMode.MULTIPLY
	p.color_mode = ColorMode.GRADIENT
	p.gradient = _make_gradient(
		PackedColorArray([Color("060D1A"), Color("0B6B7A"), Color("18D6D0"), Color("E8FFFF")]),
		PackedFloat32Array([0.0, 0.35, 0.70, 1.0])
	)
	return p


static func create_off() -> ArtisticOneBitProfile:
	var p := ArtisticOneBitProfile.new()
	p.preset_name = "Exec Only"
	p.intensity = 0.0
	return p


const PRESET_PATHS: Array[String] = [
	"res://resources/postprocess/onebit/exec_only.tres",
	"res://resources/postprocess/onebit/neo_ottoman_1bit.tres",
	"res://resources/postprocess/onebit/woodblock_ink.tres",
	"res://resources/postprocess/onebit/crimson_manga.tres",
	"res://resources/postprocess/onebit/ottoman_brass.tres",
	"res://resources/postprocess/onebit/cyber_phosphor.tres",
]


static func get_all_presets() -> Array[ArtisticOneBitProfile]:
	var out: Array[ArtisticOneBitProfile] = []
	for path in PRESET_PATHS:
		var res := load(path) as ArtisticOneBitProfile
		if res:
			out.append(res.duplicate(true) as ArtisticOneBitProfile)
	return out


static func get_execution_style_names() -> PackedStringArray:
	return PackedStringArray([
		"Neo-Ottoman Duotone",
		"Woodblock Ink",
		"Crimson Manga",
		"Ottoman Brass",
		"Cyber Phosphor",
		"Off",
	])


static func create_execution_style(style_idx: int, weight: float, accent: Color, inverted: bool) -> ArtisticOneBitProfile:
	var w := clampf(weight, 0.0, 1.0)
	var p: ArtisticOneBitProfile
	match style_idx:
		1:
			p = create_woodblock_ink()
			p.intensity = w
			p.invert_color = inverted
		2:
			p = create_crimson_manga()
			p.intensity = w
			p.invert_color = inverted
		3:
			p = create_ottoman_brass()
			p.intensity = w
			p.invert_color = inverted
		4:
			p = create_cyber_phosphor()
			p.intensity = w
			p.invert_color = inverted
		5:
			p = create_off()
		_:
			p = create_execution_slowmo_preset(w, accent, inverted)
	return p
