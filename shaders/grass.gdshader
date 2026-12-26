shader_type spatial;
render_mode cull_disabled;

varying float tip;

void vertex() {
	tip = VERTEX.y / 0.45;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float wind = sin(TIME * 1.8 + world.x * 0.35 + world.z * 0.25);
	VERTEX.x += wind * 0.12 * tip * tip;
}

void fragment() {
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	ALBEDO = mix(vec3(0.05, 0.12, 0.02), vec3(0.32, 0.42, 0.08), clamp(tip, 0.0, 1.0));
	ROUGHNESS = 1.0;
}
