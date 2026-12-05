## Interactive card with a procedural pseudo-3D perspective tilt shader and holographic glare.
##
## Automatically applies a perspective 3D shader to the container, shifts a rainbow foil glare
## based on tilt angle, and springs back smoothly when released.
@tool
@icon("res://addons/custom_ui/icons/tilt_card.svg")
class_name TiltCard
extends PanelContainer

@export_group("3D Tilt")
## Maximum tilt angle in degrees along the X and Y axes.
@export_range(1.0, 45.0) var max_tilt_angle: float = 15.0
## Speed of the springy tilt and return interpolation.
@export var spring_speed: float = 12.0
## Scale multiplier applied when interacting with the card (1.0 = no zoom).
@export var hover_scale: float = 1.05

@export_group("Holographic Glare")
## Enables a specular holographic foil shimmer that reacts to the card's tilt angle.
@export var glare_enabled: bool = true:
	set(val):
		glare_enabled = val
		if _shader_mat:
			_shader_mat.set_shader_parameter("glare_enabled", val)

## Brightness intensity of the specular glare highlight.
@export_range(0.0, 1.5) var glare_intensity: float = 0.45:
	set(val):
		glare_intensity = val
		if _shader_mat:
			_shader_mat.set_shader_parameter("glare_intensity", val)

## Strength of the rainbow iridescent foil tint across the glare band.
@export_range(0.0, 1.0) var rainbow_foil: float = 0.65:
	set(val):
		rainbow_foil = val
		if _shader_mat:
			_shader_mat.set_shader_parameter("rainbow_foil", val)

var _target_rot: Vector2 = Vector2.ZERO
var _current_rot: Vector2 = Vector2.ZERO
var _target_scale: Vector2 = Vector2.ONE
var _is_pressed: bool = false
var _shader_mat: ShaderMaterial

const TILT_SHADER = """
shader_type canvas_item;

uniform vec2 rot = vec2(0.0);
uniform float fov = 90.0;
uniform bool glare_enabled = true;
uniform float glare_intensity = 0.45;
uniform float rainbow_foil = 0.65;

varying flat vec2 o;
varying vec3 p;

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p_col = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p_col - K.xxx, 0.0, 1.0), c.y);
}

void vertex() {
	float sin_b = sin(rot.y);
	float cos_b = cos(rot.y);
	float sin_c = sin(rot.x);
	float cos_c = cos(rot.x);
	
	mat3 inv_rot_mat;
	inv_rot_mat[0] = vec3(cos_b, 0.0, -sin_b);
	inv_rot_mat[1] = vec3(sin_b * sin_c, cos_c, cos_b * sin_c);
	inv_rot_mat[2] = vec3(sin_b * cos_c, -sin_c, cos_b * cos_c);
	
	float t = tan(fov / 360.0 * PI);
	p = inv_rot_mat * vec3((UV - 0.5), 0.5 / t);
	float v = (0.5 / t) + 0.5;
	p.xy *= v * inv_rot_mat[2].z;
	o = v * inv_rot_mat[2].xy;

	VERTEX += (UV - 0.5) / TEXTURE_PIXEL_SIZE * t * (1.0 - inv_rot_mat[2].z);
}

void fragment() {
	if (p.z <= 0.0) discard;
	vec2 uv = (p.xy / p.z).xy - o;
	vec2 final_uv = uv + 0.5;
	vec4 base_col = texture(TEXTURE, final_uv);
	
	if (glare_enabled) {
		float tilt_mag = clamp(length(rot) * 3.5, 0.0, 1.0);
		float band = sin((final_uv.x * 3.2 + final_uv.y * 2.4) + (rot.y - rot.x) * 8.0);
		float shimmer = smoothstep(0.25, 0.95, band) * tilt_mag;
		float hue = fract(final_uv.x * 0.7 + final_uv.y * 0.5 + (rot.x + rot.y) * 1.5);
		vec3 foil_col = mix(vec3(1.0), hsv2rgb(vec3(hue, 0.75, 1.0)), rainbow_foil);
		base_col.rgb += foil_col * shimmer * glare_intensity * base_col.a;
	}
	
	COLOR = base_col;
	COLOR.a *= step(max(abs(uv.x), abs(uv.y)), 0.5);
}
"""

func _ready() -> void:
	var shader := Shader.new()
	shader.code = TILT_SHADER
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = shader
	_shader_mat.set_shader_parameter("glare_enabled", glare_enabled)
	_shader_mat.set_shader_parameter("glare_intensity", glare_intensity)
	_shader_mat.set_shader_parameter("rainbow_foil", rainbow_foil)
	material = _shader_mat
	
	_update_pivot()
	resized.connect(_update_pivot)

func _update_pivot() -> void:
	pivot_offset = size / 2.0

func _gui_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
		
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_pressed = event.pressed
		if not _is_pressed:
			_reset_tilt()
			
	if event is InputEventMouseMotion or event is InputEventScreenDrag:
		if _is_pressed or get_global_rect().has_point(get_global_mouse_position()):
			_calculate_tilt(event.position)

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_reset_tilt()

func _calculate_tilt(local_pos: Vector2) -> void:
	var norm_x: float = clamp((local_pos.x / size.x) * 2.0 - 1.0, -1.0, 1.0)
	var norm_y: float = clamp((local_pos.y / size.y) * 2.0 - 1.0, -1.0, 1.0)
	
	var rad_max: float = deg_to_rad(max_tilt_angle)
	_target_rot = Vector2(-norm_y * rad_max, norm_x * rad_max)
	_target_scale = Vector2(hover_scale, hover_scale)

func _reset_tilt() -> void:
	_target_rot = Vector2.ZERO
	_target_scale = Vector2.ONE

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
		
	_current_rot = _current_rot.lerp(_target_rot, spring_speed * delta)
	scale = scale.lerp(_target_scale, spring_speed * delta)
	
	if _shader_mat:
		_shader_mat.set_shader_parameter("rot", _current_rot)
