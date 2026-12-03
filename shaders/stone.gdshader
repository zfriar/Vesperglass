// Saltstone ashlar with per-block variation (spec 011 ATM-9).
//
// The 2.5 m tile keeps its bond (courses and joints line up across tiles, as
// real masonry does), but every block in every copy of the tile gets its own
// tone, tilt and dressed face: the ID map records each pixel's block centre,
// and hash(tile cell + block centre) seeds the variation. The face detail is
// sampled per block at a random offset and quarter turn, with its normal turned
// back to match. Triplanar on world position, like the StandardMaterial3D it
// replaces; on axis-aligned walls only one projection is sampled.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 emission_color : source_color = vec3(0.0);
uniform float emission_energy = 0.0;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_map : hint_roughness_r, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D id_map : filter_nearest, repeat_enable;
uniform sampler2D face_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile_scale = 0.4;      // tiles per metre: 2.5 m of wall
uniform float face_scale = 1.25;     // face detail repeats every 0.8 m
uniform float macro_scale = 0.08;    // grime and salt over 12.5 m
uniform float macro_strength = 1.0;  // 0 on dark or coloured tints
uniform float block_value = 0.18;    // per-block tone, +-
uniform float block_warmth = 0.04;   // per-block warm/cool, +-
uniform float block_tilt = 0.20;     // per-block plane tilt
uniform float face_strength = 0.55;  // dressed-face normal detail
uniform float face_tone = 0.40;      // dressed-face tone variation

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

vec4 hash4(vec2 p) {
	vec4 q = vec4(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)),
			dot(p, vec2(419.2, 371.9)), dot(p, vec2(113.5, 271.9)));
	return fract(sin(q) * 43758.5453);
}

vec2 turn(vec2 v, float quarter) {
	// Quarter turns: 0, 90, 180, 270 degrees.
	if (quarter < 1.0) return v;
	if (quarter < 2.0) return vec2(-v.y, v.x);
	if (quarter < 3.0) return -v;
	return vec2(v.y, -v.x);
}

// One projection: albedo, tangent-space normal and roughness at plane uv `p` (m).
// Derivatives come from the caller: they are undefined inside the branches.
void stone_plane(vec2 p, vec2 dpx, vec2 dpy, out vec3 albedo, out vec3 n, out float rough) {
	vec2 uv = p * tile_scale;
	vec2 dx = dpx * tile_scale;
	vec2 dy = dpy * tile_scale;
	albedo = textureGrad(albedo_map, uv, dx, dy).rgb;
	n = textureGrad(normal_map, uv, dx, dy).rgb * 2.0 - 1.0;
	rough = textureGrad(rough_map, uv, dx, dy).r;

	// Which block, in which copy of the tile: its centre in continuous tile units.
	vec3 id = texture(id_map, uv).rgb;
	vec2 cell = floor(uv);
	vec2 local = uv - cell;
	vec2 centre = cell + id.rg;
	centre += step(0.5, local - id.rg) - step(0.5, id.rg - local);
	float face = id.b;
	vec4 h = hash4(floor(centre * 256.0 + 0.5));
	vec4 g = hash4(floor(centre * 256.0 + 0.5) + 17.0);

	// Tone and warmth per block.
	float value = 1.0 + block_value * (h.x * 2.0 - 1.0) * face;
	vec3 warm = vec3(1.0 + block_warmth * (h.y * 2.0 - 1.0), 1.0, 1.0 - block_warmth * (h.y * 2.0 - 1.0));
	albedo *= value * mix(vec3(1.0), warm, face);

	// The block's own plane.
	n.xy += block_tilt * (h.zw * 2.0 - 1.0) * face;

	// A dressed face of its own: random offset and quarter turn per block.
	float quarter = floor(g.x * 4.0);
	vec2 fuv = turn(p * face_scale, quarter) + g.yz * 7.0;
	vec4 f = textureGrad(face_map, fuv, turn(dpx * face_scale, quarter), turn(dpy * face_scale, quarter));
	vec2 fn = turn(f.rg * 2.0 - 1.0, mod(4.0 - quarter, 4.0));
	n.xy += fn * face_strength * face;
	albedo *= 1.0 + face_tone * (f.a - 0.5) * 2.0 * face;
	rough = clamp(rough + 0.12 * (f.a - 0.5) * face, 0.0, 1.0);

	// Grime and salt over 12.5 m, mixed by the macro's alpha.
	vec4 m = textureGrad(macro_map, p * macro_scale, dpx * macro_scale, dpy * macro_scale);
	albedo = mix(albedo, m.rgb, m.a * macro_strength);
	n = normalize(n);
}

void fragment() {
	vec3 wn = normalize(world_normal);
	vec3 weights = pow(abs(wn), vec3(8.0));
	weights /= weights.x + weights.y + weights.z;
	vec3 albedo = vec3(0.0);
	vec3 normal = vec3(0.0);
	float rough = 0.0;
	vec3 a;
	vec3 n;
	float r;
	vec2 px = vec2(world_pos.z, -world_pos.y);
	vec2 py = world_pos.xz;
	vec2 pz = vec2(world_pos.x, -world_pos.y);
	vec2 px_dx = dFdx(px), px_dy = dFdy(px);
	vec2 py_dx = dFdx(py), py_dy = dFdy(py);
	vec2 pz_dx = dFdx(pz), pz_dy = dFdy(pz);
	// Tangent frames: x along the texture's u, y up the image (OpenGL normals).
	if (weights.x > 0.01) {
		stone_plane(px, px_dx, px_dy, a, n, r);
		albedo += a * weights.x;
		rough += r * weights.x;
		normal += (vec3(0.0, 0.0, 1.0) * n.x + vec3(0.0, 1.0, 0.0) * n.y + vec3(sign(wn.x), 0.0, 0.0) * n.z) * weights.x;
	}
	if (weights.y > 0.01) {
		stone_plane(py, py_dx, py_dy, a, n, r);
		albedo += a * weights.y;
		rough += r * weights.y;
		normal += (vec3(1.0, 0.0, 0.0) * n.x + vec3(0.0, 0.0, -1.0) * n.y + vec3(0.0, sign(wn.y), 0.0) * n.z) * weights.y;
	}
	if (weights.z > 0.01) {
		stone_plane(pz, pz_dx, pz_dy, a, n, r);
		albedo += a * weights.z;
		rough += r * weights.z;
		normal += (vec3(1.0, 0.0, 0.0) * n.x + vec3(0.0, 1.0, 0.0) * n.y + vec3(0.0, 0.0, sign(wn.z)) * n.z) * weights.z;
	}
	ALBEDO = albedo * tint;
	ROUGHNESS = rough;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normal), 0.0)).xyz);
	EMISSION = emission_color * emission_energy;
}
