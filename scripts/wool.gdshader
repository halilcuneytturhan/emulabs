// Yün / örgü görünümü: nesne uzayında üç düzlemli (triplanar) "V" ilmekleri
// + kenarlarda tüylü parlama.
shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;

uniform vec4 base_color : source_color = vec4(1.0);
uniform float stitch_scale = 10.0;
uniform float fuzz_strength = 0.25;
uniform float contrast = 0.5;
uniform float flash = 0.0;

varying vec3 v_pos;
varying vec3 v_nrm;

void vertex() {
	v_pos = VERTEX;
	v_nrm = NORMAL;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float stitch(vec2 p) {
	vec2 c = vec2(p.x, p.y * 1.25);
	float row = floor(c.y);
	c.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(c) - 0.5;
	float s = f.x < 0.0 ? -1.0 : 1.0;
	vec2 q = vec2(f.x - s * 0.24, f.y);
	float a = s * 0.55;
	q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q;
	float e = 1.0 - length(q / vec2(0.2, 0.52));
	return clamp(e, 0.0, 1.0);
}

void fragment() {
	vec3 w = pow(abs(normalize(v_nrm)), vec3(4.0));
	w /= (w.x + w.y + w.z);
	vec3 p = v_pos * stitch_scale;
	// Uzakta ilmekler bir pikselden küçülür: desen hesabı atlanır, ortalama tonu kalır (karıncalanma da olmaz)
	vec3 fw = fwidth(p);
	float far = smoothstep(0.45, 0.9, max(fw.x, max(fw.y, fw.z)));
	float k = 0.2;
	if (far < 1.0) {
		float d = 0.0;
		if (w.x > 0.02) d += stitch(p.zy) * w.x;
		if (w.z > 0.02) d += stitch(p.xy) * w.z;
		if (w.y > 0.02) d += stitch(p.xz) * w.y;
		k = mix(d, 0.2, far);
	}
	float n = hash(floor(p.xy * 3.0) + floor(p.z * 3.0));
	vec3 col = base_color.rgb * (1.0 - contrast * 0.75 + contrast * k + 0.05 * n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	col = mix(col, col * 1.3 + 0.08, rim * fuzz_strength);
	col = mix(col, vec3(1.0), flash * 0.65);
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
