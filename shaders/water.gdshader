shader_type spatial;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float a = cos(world.x * 0.9 + TIME * 1.6) + cos((world.x + world.z) * 0.5 + TIME);
	float b = cos(world.z * 1.1 + TIME * 1.3) + cos((world.x - world.z) * 0.7 - TIME);
	NORMAL = normalize((VIEW_MATRIX * vec4(a * 0.08, 1.0, b * 0.08, 0.0)).xyz);
	ALBEDO = vec3(0.02, 0.18, 0.24);
	ROUGHNESS = 0.08;
	METALLIC = 0.3;
}
