class_name ProPixelizerProfile
extends Resource

## Ported configuration profile for ProPixelizer (Palette LUTs, Dither Patterns, Macro-Pixel Scale & Edge Ink).

enum DitherPattern {
	ORDERED_4X4 = 0,
	ORDERED_2X2 = 1,
	HATCH = 2,
	ARCANE = 3,
	TEMPLE = 4,
}

const PRESET_PATHS: Array[String] = [
	"res://resources/postprocess/propixelizer/neo_ottoman_crisp.tres",
	"res://resources/postprocess/propixelizer/prop_256_color.tres",
	"res://resources/postprocess/propixelizer/prop_pal_console.tres",
	"res://resources/postprocess/propixelizer/prop_ocean_cyber.tres",
	"res://resources/postprocess/propixelizer/prop_hatch_2x.tres",
	"res://resources/postprocess/propixelizer/prop_nes_8bit.tres",
	"res://resources/postprocess/propixelizer/prop_gameboy.tres",
	"res://resources/postprocess/propixelizer/off.tres",
]

@export var preset_name: String = "Custom"
@export_range(0.0, 1.0, 0.01) var intensity: float = 1.0
@export_range(1, 4, 1) var pixel_scale: int = 1
@export var virtual_resolution: Vector2 = Vector2(480.0, 270.0)

@export_group("Dithering & Quantization")
@export var dither_pattern: DitherPattern = DitherPattern.ORDERED_4X4
@export_range(4.0, 64.0, 1.0) var color_steps: float = 28.0
@export_range(0.0, 1.0, 0.01) var dither_strength: float = 0.0

@export_group("ProPixelizer Palette LUT")
@export var palette_lut: Texture2D
@export var use_lut_dither: bool = false
@export_range(0.0, 1.0, 0.01) var lut_strength: float = 0.0

@export_group("Pixel Edge Ink")
@export_range(0.0, 1.0, 0.01) var edge_ink_strength: float = 0.24
@export_range(0.02, 0.6, 0.01) var edge_threshold: float = 0.14
@export var edge_ink_color: Color = Color(0.031, 0.039, 0.094, 1.0)


func apply_to_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	mat.set_shader_parameter(&"intensity", intensity)
	mat.set_shader_parameter(&"pixel_scale", pixel_scale)
	mat.set_shader_parameter(&"virtual_resolution", virtual_resolution)
	mat.set_shader_parameter(&"dither_pattern", int(dither_pattern))
	mat.set_shader_parameter(&"color_steps", color_steps)
	mat.set_shader_parameter(&"dither_strength", dither_strength)

	if palette_lut != null:
		mat.set_shader_parameter(&"palette_lut", palette_lut)
		mat.set_shader_parameter(&"use_palette_lut", true)
		mat.set_shader_parameter(&"use_lut_dither", use_lut_dither)
		mat.set_shader_parameter(&"lut_strength", lut_strength)
	else:
		mat.set_shader_parameter(&"use_palette_lut", false)
		mat.set_shader_parameter(&"use_lut_dither", false)
		mat.set_shader_parameter(&"lut_strength", 0.0)

	mat.set_shader_parameter(&"edge_ink_strength", edge_ink_strength)
	mat.set_shader_parameter(&"edge_threshold", edge_threshold)
	mat.set_shader_parameter(&"edge_ink_color", Vector3(edge_ink_color.r, edge_ink_color.g, edge_ink_color.b))


static func get_all_presets() -> Array[ProPixelizerProfile]:
	var out: Array[ProPixelizerProfile] = []
	for path in PRESET_PATHS:
		var res := load(path) as ProPixelizerProfile
		if res:
			out.append(res.duplicate(true) as ProPixelizerProfile)
	return out
