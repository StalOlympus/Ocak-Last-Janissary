class_name ArtisticTonemapperProfile
extends Resource

## Ported configuration profile for Fronkon Games - Artistic: Tonemapper (URP).

enum Operator {
	LINEAR = 0,
	LOGARITHMIC = 1,
	EXPONENTIAL = 2,
	SIMPLE_REINHARD = 3,
	LUMA_REINHARD = 4,
	LUMA_INVERTED_REINHARD = 5,
	WHITE_LUMA_REINHARD = 6,
	HEJL_2015 = 7,
	FILMIC = 8,
	FILMIC_ALDRIDGE = 9,
	ACES = 10,
	ACES_OSCARS = 11,
	ACES_HILL = 12,
	ACES_NARKOWICZ = 13,
	ACES_13_RGC = 14,
	ACES_ODT = 15,
	UE5_ACES = 16,
	LOTTES = 17,
	UCHIMURA = 18,
	UNREAL = 19,
	UNCHARTED2 = 20,
	WATCH_DOGS = 21,
	PIECE_WISE = 22,
	ROM_BIN_DA_HOUSE = 23,
	OKLAB = 24,
	CLAMPING = 25,
	MAX3 = 26,
	MAX3_INVERTED = 27,
	PBR_NEUTRAL = 28,
	SCHLICK = 29,
	DRAGO = 30,
	AGX = 31,
	TUMBLIN_RUSHMEIER = 32,
	WARD = 33,
	NAKA_RUSHTON = 34,
	WEBER_FECHNER = 35,
	MICHAELIS_MENTEN = 36,
	CRY_ENGINE = 37,
	FROSTBITE = 38,
	CALL_OF_DUTY = 39,
	BLEACH_BYPASS = 40,
	CROSS_PROCESS = 41,
	VINTAGE_FILM = 42,
	TECHNICOLOR = 43,
	SEPIA = 44,
	REINHARD_EXTENDED = 45,
	ACES_EXTENDED = 46,
	CUSTOM_S_CURVE = 47,
}

@export var preset_name: String = "Custom"
@export_range(0.0, 1.0, 0.01) var intensity: float = 1.0
@export var tonemapper_operator: Operator = Operator.AGX
@export var input_is_srgb: bool = true

@export_group("Color Filter & White Balance")
@export_range(-4.0, 10.0, 0.01) var exposure: float = 0.0
@export var color_filter: Color = Color.WHITE
@export_range(-1.0, 1.0, 0.01) var temperature: float = 0.0
@export_range(-1.0, 1.0, 0.01) var tint: float = 0.0
@export_range(-1.0, 1.0, 0.01) var vibrance: float = 0.0
@export var vibrance_balance: Vector3 = Vector3.ONE
@export_range(0.0, 10.0, 0.01) var contrast: float = 1.0
@export_range(0.0, 1.0, 0.01) var contrast_midpoint: float = 0.18
@export_range(0.0, 2.0, 0.01) var saturation: float = 1.0

@export_group("Operator Parameters")
@export_range(0.0001, 5.0, 0.01) var white_level: float = 1.0
@export_range(0.5, 2.0, 0.01) var linear_white: float = 1.5
@export_range(0.5, 2.0, 0.01) var linear_color: float = 1.5
@export_range(0.0001, 0.5, 0.005) var cutoff: float = 0.025
@export var agx_punchy_look: bool = true
@export_range(0.0, 1.0, 0.01) var agc_expand_gamut: float = 1.0
@export_range(0.0, 1.0, 0.01) var agc_rgc_strength: float = 1.0
@export_range(0.0001, 3.0, 0.01) var agc_rgc_power: float = 1.2

@export_group("Lift, Midtones & Gain")
@export var lift: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var lift_bright: float = 1.0
@export var midtones: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var midtones_bright: float = 1.0
@export var gain: Color = Color.WHITE
@export_range(0.0, 2.0, 0.01) var gain_bright: float = 1.0

@export_group("Tone Curve")
@export_range(0.0, 0.5, 0.01) var black_point: float = 0.0
@export_range(0.5, 1.0, 0.01) var white_point: float = 1.0
@export_range(0.0, 1.0, 0.01) var toe_strength: float = 0.0
@export_range(0.0, 1.0, 0.01) var shoulder_strength: float = 0.0

@export_group("Channel Mixer")
@export var red_channel_mixer: Vector3 = Vector3(1.0, 0.0, 0.0)
@export var green_channel_mixer: Vector3 = Vector3(0.0, 1.0, 0.0)
@export var blue_channel_mixer: Vector3 = Vector3(0.0, 0.0, 1.0)

@export_group("Split Toning")
@export var highlight_tint: Color = Color(1.0, 1.0, 1.0, 0.0)
@export var shadow_tint: Color = Color(1.0, 1.0, 1.0, 0.0)
@export_range(-1.0, 1.0, 0.01) var split_balance: float = 0.0

@export_group("Selective Color (CMYB)")
@export var reds_adjustment: Vector4 = Vector4.ZERO
@export var yellows_adjustment: Vector4 = Vector4.ZERO
@export var greens_adjustment: Vector4 = Vector4.ZERO
@export var cyans_adjustment: Vector4 = Vector4.ZERO
@export var blues_adjustment: Vector4 = Vector4.ZERO
@export var magentas_adjustment: Vector4 = Vector4.ZERO
@export var whites_adjustment: Vector4 = Vector4.ZERO
@export var neutrals_adjustment: Vector4 = Vector4.ZERO
@export var blacks_adjustment: Vector4 = Vector4.ZERO

@export_group("Advanced Vibrance")
@export_range(-1.0, 1.0, 0.01) var advanced_vibrance: float = 0.0
@export_range(0.0, 2.0, 0.01) var vibrance_saturation: float = 1.0
@export_range(0.0, 1.0, 0.01) var vibrance_protect: float = 0.0
@export var vibrance_color_balance: Vector3 = Vector3.ONE
@export_range(-1.0, 1.0, 0.01) var vibrance_skin_tone: float = 0.0
@export_range(-1.0, 1.0, 0.01) var vibrance_sky: float = 0.0
@export_range(-1.0, 1.0, 0.01) var vibrance_foliage: float = 0.0
@export_range(-1.0, 1.0, 0.01) var vibrance_warmth: float = 0.0
@export_range(-1.0, 1.0, 0.01) var vibrance_coolness: float = 0.0

@export_group("Final Adjust")
@export_range(-1.0, 1.0, 0.01) var brightness: float = 0.0
@export_range(0.1, 10.0, 0.01) var gamma: float = 1.0
@export_range(0.0, 1.0, 0.01) var hue: float = 0.0


func apply_to_material(mat: ShaderMaterial) -> void:
	if mat == null:
		return
	mat.set_shader_parameter(&"intensity", intensity)
	mat.set_shader_parameter(&"tonemapper_operator", int(tonemapper_operator))
	mat.set_shader_parameter(&"input_is_srgb", input_is_srgb)

	mat.set_shader_parameter(&"exposure", exposure)
	mat.set_shader_parameter(&"color_filter", Vector3(color_filter.r, color_filter.g, color_filter.b))
	mat.set_shader_parameter(&"temperature", temperature)
	mat.set_shader_parameter(&"tint", tint)
	mat.set_shader_parameter(&"vibrance", vibrance)
	mat.set_shader_parameter(&"vibrance_balance", vibrance_balance)
	mat.set_shader_parameter(&"contrast", contrast)
	mat.set_shader_parameter(&"contrast_midpoint", contrast_midpoint)
	mat.set_shader_parameter(&"saturation", saturation)

	mat.set_shader_parameter(&"white_level", maxf(white_level, 0.0001))
	mat.set_shader_parameter(&"linear_white", linear_white)
	mat.set_shader_parameter(&"linear_color", linear_color)
	mat.set_shader_parameter(&"cutoff", maxf(cutoff, 0.0001))
	mat.set_shader_parameter(&"agx_punchy_look", agx_punchy_look)
	mat.set_shader_parameter(&"agc_expand_gamut", agc_expand_gamut)
	mat.set_shader_parameter(&"agc_rgc_strength", agc_rgc_strength)
	mat.set_shader_parameter(&"agc_rgc_power", maxf(agc_rgc_power, 0.0001))

	mat.set_shader_parameter(&"lift", lift)
	mat.set_shader_parameter(&"lift_bright", lift_bright)
	mat.set_shader_parameter(&"midtones", midtones)
	mat.set_shader_parameter(&"midtones_bright", midtones_bright)
	mat.set_shader_parameter(&"gain", gain)
	mat.set_shader_parameter(&"gain_bright", gain_bright)

	mat.set_shader_parameter(&"black_point", black_point)
	mat.set_shader_parameter(&"white_point", white_point)
	mat.set_shader_parameter(&"toe_strength", toe_strength)
	mat.set_shader_parameter(&"shoulder_strength", shoulder_strength)

	mat.set_shader_parameter(&"red_channel_mixer", red_channel_mixer)
	mat.set_shader_parameter(&"green_channel_mixer", green_channel_mixer)
	mat.set_shader_parameter(&"blue_channel_mixer", blue_channel_mixer)

	mat.set_shader_parameter(&"highlight_tint", highlight_tint)
	mat.set_shader_parameter(&"shadow_tint", shadow_tint)
	mat.set_shader_parameter(&"split_balance", split_balance)

	mat.set_shader_parameter(&"reds_adjustment", reds_adjustment)
	mat.set_shader_parameter(&"yellows_adjustment", yellows_adjustment)
	mat.set_shader_parameter(&"greens_adjustment", greens_adjustment)
	mat.set_shader_parameter(&"cyans_adjustment", cyans_adjustment)
	mat.set_shader_parameter(&"blues_adjustment", blues_adjustment)
	mat.set_shader_parameter(&"magentas_adjustment", magentas_adjustment)
	mat.set_shader_parameter(&"whites_adjustment", whites_adjustment)
	mat.set_shader_parameter(&"neutrals_adjustment", neutrals_adjustment)
	mat.set_shader_parameter(&"blacks_adjustment", blacks_adjustment)

	mat.set_shader_parameter(&"advanced_vibrance", advanced_vibrance)
	mat.set_shader_parameter(&"vibrance_saturation", vibrance_saturation)
	mat.set_shader_parameter(&"vibrance_protect", vibrance_protect)
	mat.set_shader_parameter(&"vibrance_color_balance", vibrance_color_balance)
	mat.set_shader_parameter(&"vibrance_skin_tone", vibrance_skin_tone)
	mat.set_shader_parameter(&"vibrance_sky", vibrance_sky)
	mat.set_shader_parameter(&"vibrance_foliage", vibrance_foliage)
	mat.set_shader_parameter(&"vibrance_warmth", vibrance_warmth)
	mat.set_shader_parameter(&"vibrance_coolness", vibrance_coolness)

	mat.set_shader_parameter(&"brightness", brightness)
	mat.set_shader_parameter(&"gamma", gamma)
	mat.set_shader_parameter(&"hue", hue)


const PRESET_PATHS: Array[String] = [
	"res://resources/postprocess/tonemapper/neo_ottoman_agx.tres",
	"res://resources/postprocess/tonemapper/uchimura_arcade.tres",
	"res://resources/postprocess/tonemapper/ue5_aces_cinema.tres",
	"res://resources/postprocess/tonemapper/pbr_neutral_crisp.tres",
	"res://resources/postprocess/tonemapper/uncharted2_heroic.tres",
	"res://resources/postprocess/tonemapper/aces13_wide_gamut.tres",
	"res://resources/postprocess/tonemapper/oklab_perceptual.tres",
	"res://resources/postprocess/tonemapper/technicolor_bazaar.tres",
	"res://resources/postprocess/tonemapper/cross_process_neon.tres",
	"res://resources/postprocess/tonemapper/vintage_kodachrome.tres",
	"res://resources/postprocess/tonemapper/bleach_bypass_noir.tres",
	"res://resources/postprocess/tonemapper/off.tres",
]


static func get_all_presets() -> Array[ArtisticTonemapperProfile]:
	var out: Array[ArtisticTonemapperProfile] = []
	for path in PRESET_PATHS:
		var res := load(path) as ArtisticTonemapperProfile
		if res:
			out.append(res.duplicate(true) as ArtisticTonemapperProfile)
	return out
