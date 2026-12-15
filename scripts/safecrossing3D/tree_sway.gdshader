// Photo-billboard tree that turns around Y to face the camera and sways gently in the
// wind. The trunk base (bottom of the quad) stays put; the crown moves the most.
// Phase comes from the tree's world position, so neighbouring trees don't move in step.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform vec4 tint : source_color = vec4(0.88, 0.9, 0.86, 1.0);
uniform bool flip = false;
uniform float sway_amount = 0.14;   // metres at the top of the crown
uniform float sway_speed = 1.1;     // radians per second

void vertex() {
	// Fixed-Y billboard (same maths as StandardMaterial3D BILLBOARD_FIXED_Y)
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(normalize(cross(vec3(0.0, 1.0, 0.0), INV_VIEW_MATRIX[2].xyz)), 0.0),
		vec4(0.0, 1.0, 0.0, 0.0),
		vec4(normalize(cross(INV_VIEW_MATRIX[0].xyz, vec3(0.0, 1.0, 0.0))), 0.0),
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);

	float h = clamp(1.0 - UV.y, 0.0, 1.0);          // 0 at the trunk base, 1 at the top
	float phase = MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.21;
	float wind = sin(TIME * sway_speed + phase) + 0.35 * sin(TIME * sway_speed * 2.7 + phase * 1.7);
	VERTEX.x += sway_amount * wind * h * h;
	if (flip) {
		UV.x = 1.0 - UV.x;
	}
}

void fragment() {
	vec4 c = texture(tex, UV);
	if (c.a < 0.5) {
		discard;
	}
	ALBEDO = c.rgb * tint.rgb;
}
