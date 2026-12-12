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
uniform sampler2D rough_map : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D id_map : filter_nearest, repeat_enable;
// Anisotropic filtering only where grazing views show it (the bond): it is
// costly on integrated GPUs (ATM-6).
uniform sampler2D face_map : filter_linear_mipmap, repeat_enable;
uniform sampler2D macro_map : source_color, filter_linear_mipmap, repeat_enable;
uniform float tile_scale = 0.4;      // tiles per metre: 2.5 m of wall
uniform float face_scale = 1.25;     // face detail repeats every 0.8 m
uniform float macro_scale = 0.08;    // grime and salt over 12.5 m
uniform float macro_strength = 1.0;  // 0 on dark or coloured tints
uniform float block_value = 0.09;    // per-block tone, +- (low: the board's stone is low-key)
uniform float block_warmth = 0.03;   // per-block warm/cool, +-
uniform float cool_bias = 0.04;      // slate sits cold, so warm brass and lamps read against it
uniform float block_tilt = 0.20;     // per-block plane tilt
uniform float relief_spread = 0.45;  // per-block strength of the baked relief (arrises, undulation), +-
uniform float face_strength = 0.55;  // dressed-face normal detail
uniform float face_tone = 0.40;      // dressed-face tone variation
uniform float metallic = 0.04;       // as the StandardMaterial3D it replaces
// Face detail fades out between these footprints (face texels per pixel), an
// LOD for cost: its fine grain is sub-pixel by then, though its broad tone
// would still show. Doubling the distance changed the probes not at all and
// cost about +0.1 ms (ATM-6/9).
uniform float face_fade_start = 16.0;
uniform float face_fade_end = 32.0;

// The level's look (ATM-11): one stone family, a different place. Defaults
// leave the stone as it is; StoneMaterial sets them per level.
uniform vec3 level_tint : source_color = vec3(1.0);
uniform float tide_height = -1000.0;  // world y of the tide line; below it, the stone is wet
uniform float tide_band = 0.35;       // m of algae under the line and salt over it
uniform vec3 algae_color : source_color = vec3(0.075, 0.150, 0.120);
uniform vec3 salt_color : source_color = vec3(0.640, 0.665, 0.655);
uniform float bloom = 0.0;            // salt efflorescence in the joints, rising from the floor
uniform float bloom_base = 0.0;       // world y the bloom rises from
uniform float bloom_height = 1.4;     // m
uniform float streaks = 0.0;          // soot and damp runs down the walls
uniform float lost = 0.0;             // HANDOFF 8b: share of stones gone where the floor is most worn
uniform vec3 bed_color : source_color = vec3(0.055, 0.060, 0.065);  // the mortar bed a lost stone shows
uniform float joint_share = 0.16;     // the kit's mean joint coverage (1 - ID face), set per kit
// Toward the moon, in world space; zero for none. A face that turns away from
// the moon takes no moon glints, whatever its normal map says (the review's
// white joint lines on the Saltbreak's unlit arch faces, 2026-12-11).
uniform vec3 moon_dir = vec3(0.0);
// HANDOFF 8b: soot above the flames. Each lamp (xyz, and w its weight) blackens
// the stone in a plume that rises 2.6 m and widens as it rises.
const int SOOT_MAX = 64;
uniform vec4 soot_lamps[SOOT_MAX];
uniform int soot_count = 0;
uniform float soot = 0.0;
// HANDOFF 8b: footpaths. Each doorway (xyz at its floor, w the radius) wears
// the floor round it smooth and pale: polished, joints and chisel flattened.
const int WEAR_MAX = 48;
uniform vec4 wear_spots[WEAR_MAX];
uniform int wear_count = 0;
uniform float footpath = 0.0;
// Weathered stone where the keep meets the sky: above weather_base (world y,
// per place) rain, lichen and salt-soot darken the saltstone toward the mood
// board's black stone (the review: moonlit merlons read as pale limestone).
uniform float weather = 0.0;
uniform float weather_base = 0.0;
// ...but not inside a room: each shelter is a room's volume (min, max), so a
// tall interior (the Bell Tower, the clerestory) does not weather (#112).
const int SHELTER_MAX = 32;
uniform vec4 shelter_min[SHELTER_MAX];
uniform vec4 shelter_max[SHELTER_MAX];
uniform int shelter_count = 0;

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);   // right under non-uniform scale
}

// PCG2D integer hash (Jarzynski and Olano 2020): exact on every GPU, unlike
// fract(sin(x)), which bands on WebGL2 hardware with poor range reduction.
uvec2 pcg2d(uvec2 v) {
	v = v * 1664525u + 1013904223u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v = v ^ (v >> 16u);
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v = v ^ (v >> 16u);
	return v;
}

// Eight 8-bit values from one hash: plenty for a block's tone, tilt and face.
void block_random(ivec2 key, out vec4 h, out vec4 g) {
	uvec2 a = pcg2d(uvec2(key));
	h = vec4(uvec4(a.x, a.x >> 8u, a.x >> 16u, a.x >> 24u) & uvec4(255u)) * (1.0 / 255.0);
	g = vec4(uvec4(a.y, a.y >> 8u, a.y >> 16u, a.y >> 24u) & uvec4(255u)) * (1.0 / 255.0);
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
void stone_plane(vec2 p, vec2 dpx, vec2 dpy, out vec3 albedo, out vec3 n, out float rough, out float surface) {
	vec2 uv = p * tile_scale;
	vec2 dx = dpx * tile_scale;
	vec2 dy = dpy * tile_scale;
	albedo = textureGrad(albedo_map, uv, dx, dy).rgb;
	n = textureGrad(normal_map, uv, dx, dy).rgb * 2.0 - 1.0;
	rough = textureGrad(rough_map, uv, dx, dy).r;

	// Which block, in which copy of the tile: its centre in continuous tile units.
	vec3 id = textureLod(id_map, uv, 0.0).rgb;   // no implicit derivatives in a branch
	vec2 cell = floor(uv);
	vec2 local = uv - cell;
	vec2 centre = cell + id.rg;
	centre += step(0.5, local - id.rg) - step(0.5, id.rg - local);
	float face = id.b;
	surface = face;
	ivec2 key = ivec2(floor(centre * 256.0 + 0.5));
	vec4 h;
	vec4 g;
	block_random(key, h, g);

	// Tone and warmth per block.
	float value = 1.0 + block_value * (h.x * 2.0 - 1.0) * face;
	vec3 warm = vec3(1.0 + block_warmth * (h.y * 2.0 - 1.0), 1.0, 1.0 - block_warmth * (h.y * 2.0 - 1.0));
	albedo *= value * mix(vec3(1.0), warm, face) * vec3(1.0 - cool_bias, 1.0, 1.0 + cool_bias);

	// The block's own plane, and its own relief: crisper or more worn. Faded to
	// nothing in the joints, where two blocks' values would meet in a step.
	n.xy *= 1.0 + relief_spread * (g.w * 2.0 - 1.0) * smoothstep(0.02, 0.15, face);
	n.xy += block_tilt * (h.zw * 2.0 - 1.0) * face;

	// A dressed face of its own: random offset and quarter turn per block.
	// Far away a pixel spans many face texels and the detail averages out, so
	// it fades by footprint and is not fetched at all (ATM-6).
	float footprint = max(length(dpx), length(dpy)) * face_scale * 512.0;
	float near = face * (1.0 - smoothstep(face_fade_start, face_fade_end, footprint));
	if (near > 0.0) {
		float quarter = floor(g.x * 4.0);
		vec2 fuv = turn(p * face_scale, quarter) + g.yz * 7.0;
		vec4 f = textureGrad(face_map, fuv, turn(dpx * face_scale, quarter), turn(dpy * face_scale, quarter));
		// The face map's normals are OpenGL (green = image up, while v runs down):
		// a mirrored frame, in which a turn of the uv is the same turn of the normal.
		vec2 fn = turn(f.rg * 2.0 - 1.0, quarter);
		n.xy += fn * face_strength * near;
		albedo *= 1.0 + face_tone * (f.a - 0.5) * 2.0 * near;
		rough = clamp(rough + 0.12 * (f.a - 0.5) * near, 0.0, 1.0);
	}

	// Grime and salt over 12.5 m, mixed by the macro's alpha.
	vec4 m = textureGrad(macro_map, p * macro_scale, dpx * macro_scale, dpy * macro_scale);

	// HANDOFF 8b: lost stones. A second hash per stone and per copy of the
	// tile, weighed by the world-space grime (where the floor is most worn),
	// so the gaps never repeat with the tile. A lost stone shows its mortar
	// bed and counts as joint, so the level's salt and grime gather in it.
	if (lost > 0.0 && face > 0.0) {
		uvec2 b = pcg2d(uvec2(key) ^ uvec2(40503u, 2654435769u));
		float roll = float(b.x & 65535u) * (1.0 / 65535.0);
		if (roll < lost * 2.0 * smoothstep(0.15, 0.65, m.a)) {
			albedo = bed_color;
			n = vec3(n.xy * 0.25, 1.0);
			rough = 0.97;
			surface = 0.0;
		}
	}
	albedo = mix(albedo, m.rgb, m.a * macro_strength);
	n = normalize(n);
}

void fragment() {
	vec3 wn = normalize(world_normal);
	// Sharp blend, and projections under 3% are skipped (then renormalised):
	// tilted pieces sample two planes at most, rarely three.
	vec3 weights = pow(abs(wn), vec3(8.0));
	weights /= weights.x + weights.y + weights.z;
	weights *= step(0.03, weights);
	weights /= weights.x + weights.y + weights.z;
	vec3 albedo = vec3(0.0);
	vec3 normal = vec3(0.0);
	float rough = 0.0;
	float face = 0.0;
	vec3 a;
	vec3 n;
	float r;
	float f;
	vec3 wdx = dFdx(world_pos), wdy = dFdy(world_pos);
	vec2 px = vec2(world_pos.z, -world_pos.y);
	vec2 py = world_pos.xz;
	vec2 pz = vec2(world_pos.x, -world_pos.y);
	// Each projection's gradients, from the one world-space derivative.
	vec2 px_dx = vec2(wdx.z, -wdx.y), px_dy = vec2(wdy.z, -wdy.y);
	vec2 py_dx = wdx.xz, py_dy = wdy.xz;
	vec2 pz_dx = vec2(wdx.x, -wdx.y), pz_dy = vec2(wdy.x, -wdy.y);
	// Tangent frames: x along the texture's u, y up the image (OpenGL normals).
	// The perturbation is added to the true geometric normal (UDN blend), so
	// tilted and turned pieces (arches, ramps) keep their own orientation.
	if (weights.x > 0.0) {
		stone_plane(px, px_dx, px_dy, a, n, r, f);
		albedo += a * weights.x;
		rough += r * weights.x;
		face += f * weights.x;
		normal += normalize(wn * n.z + vec3(0.0, 0.0, 1.0) * n.x + vec3(0.0, 1.0, 0.0) * n.y) * weights.x;
	}
	if (weights.y > 0.0) {
		stone_plane(py, py_dx, py_dy, a, n, r, f);
		albedo += a * weights.y;
		rough += r * weights.y;
		face += f * weights.y;
		normal += normalize(wn * n.z + vec3(1.0, 0.0, 0.0) * n.x + vec3(0.0, 0.0, -1.0) * n.y) * weights.y;
	}
	if (weights.z > 0.0) {
		stone_plane(pz, pz_dx, pz_dy, a, n, r, f);
		albedo += a * weights.z;
		rough += r * weights.z;
		face += f * weights.z;
		normal += normalize(wn * n.z + vec3(1.0, 0.0, 0.0) * n.x + vec3(0.0, 1.0, 0.0) * n.y) * weights.z;
	}
	// --- The level's look (ATM-11) ----------------------------------------
	float wall = 1.0 - abs(wn.y);
	// The joints, faded to their average share where the ID map (nearest, no
	// mips) would alias: past about two ID texels per pixel.
	float id_footprint = max(length(wdx), length(wdy)) * tile_scale * 1024.0;
	float joint = mix(1.0 - face, joint_share, smoothstep(1.0, 3.0, id_footprint));
	// Along the wall: z for walls facing x, x for walls facing z, blended by
	// the triplanar weights so diagonal walls have no seam. Two fetches only
	// where both weigh in.
	float along_x = weights.x / max(weights.x + weights.z, 1e-4);
	if (streaks > 0.0 && wall > 0.0) {
		// Thin runs, stretched down the wall, from the face map's tone.
		vec2 k = vec2(0.7, 0.05);
		// Thresholded per projection, then blended: averaging the raw fetches
		// would flatten their contrast on diagonal walls and hide the runs.
		float run = 0.0;
		if (along_x > 0.0) {
			run += smoothstep(0.52, 0.70, textureGrad(face_map, world_pos.zy * k, wdx.zy * k, wdy.zy * k).a) * along_x;
		}
		if (along_x < 1.0) {
			run += smoothstep(0.52, 0.70, textureGrad(face_map, world_pos.xy * k, wdx.xy * k, wdy.xy * k).a) * (1.0 - along_x);
		}
		// Runs come and go along the wall: a cheap sine beat, not a second fetch (ATM-6).
		float u = mix(world_pos.x, world_pos.z, along_x);
		float fade = 0.5 + 0.5 * sin(u * 0.9 + sin(u * 0.37) * 2.0);
		float streak = run * smoothstep(0.25, 0.75, fade) * wall;
		albedo *= 1.0 - streaks * streak;
		rough = mix(rough, 0.70, streaks * streak * 0.5);
	}
	if (tide_height > -999.0) {
		// A ragged line: the macro's broad noise (planar xz, so walls, floors
		// and ramps share it) lifts and drops it +-15 cm.
		vec2 q = world_pos.xz * 0.15;
		float ragged = (textureGrad(macro_map, q, wdx.xz * 0.15, wdy.xz * 0.15).a - 0.25) * 0.6;
		float line = tide_height + ragged;
		float wet = 1.0 - smoothstep(line - 0.08, line + 0.08, world_pos.y);
		float algae = smoothstep(line - tide_band, line - 0.02, world_pos.y) * wet * wall;
		float crust = (1.0 - smoothstep(line, line + tide_band * 0.6, world_pos.y)) * (1.0 - wet) * wall;
		albedo = mix(albedo, algae_color, wet * joint * 0.75);           // green in the wet joints
		albedo = mix(albedo, algae_color, algae * 0.65);
		albedo *= 1.0 - 0.30 * wet;                                      // wet stone is darker...
		rough = mix(rough, 0.34, wet * 0.80);                            // ...and glossy, not mirrored
		albedo = mix(albedo, salt_color, crust * 0.45);
	}
	if (bloom > 0.0) {
		// Salt rises from bloom_base up the walls. On floors, and in rooms far
		// above or below it, only a trace stays in the joints.
		float low = 1.0 - smoothstep(bloom_base, bloom_base + bloom_height, world_pos.y);
		low *= 1.0 - smoothstep(0.5, 1.5, bloom_base - world_pos.y);    // not in rooms below it
		float b = bloom * joint * (0.12 + 0.88 * low * wall);
		b += bloom * 0.18 * low * low * wall;                            // a faint crust on the faces
		albedo = mix(albedo, salt_color, clamp(b, 0.0, 0.85));
		rough = mix(rough, 0.95, clamp(b, 0.0, 1.0));
	}
	if (weather > 0.0) {
		// A ragged edge, as the tide line: the macro's broad noise lifts and
		// drops it about 0.9 m, so no course of blocks marks where it starts.
		vec2 q = world_pos.xz * 0.15;
		float ragged = (textureGrad(macro_map, q, wdx.xz * 0.15, wdy.xz * 0.15).a - 0.25) * 2.2;
		float line = weather_base + ragged + 0.6 * sin(world_pos.x * 0.7 + world_pos.z * 0.45);
		float open_sky = 1.0;
		for (int i = 0; i < SHELTER_MAX; i++) {
			if (i >= shelter_count) break;
			if (all(greaterThan(world_pos, shelter_min[i].xyz)) && all(lessThan(world_pos, shelter_max[i].xyz))) {
				open_sky = 0.0;
				break;
			}
		}
		albedo *= 1.0 - weather * open_sky * smoothstep(line - 1.2, line + 1.2, world_pos.y);
	}
	if (soot > 0.0 && soot_count > 0) {
		float plume = 0.0;
		for (int i = 0; i < SOOT_MAX; i++) {
			if (i >= soot_count) {
				break;
			}
			vec3 d = world_pos - soot_lamps[i].xyz;
			if (d.y < 0.05 || d.y > 2.6) {
				continue;
			}
			float spread = 0.45 + 0.25 * d.y;
			float r = length(d.xz);
			if (r < spread) {
				plume += soot_lamps[i].w * (1.0 - r / spread) * smoothstep(0.05, 0.4, d.y) * (1.0 - d.y / 2.6);
			}
		}
		albedo *= 1.0 - soot * clamp(plume, 0.0, 1.0);
	}
	if (footpath > 0.0 && wear_count > 0 && wn.y > 0.7) {
		float worn = 0.0;
		for (int i = 0; i < WEAR_MAX; i++) {
			if (i >= wear_count) {
				break;
			}
			vec3 d = world_pos - wear_spots[i].xyz;
			if (abs(d.y) > 0.6) {
				continue;
			}
			float r = wear_spots[i].w;
			worn = max(worn, 1.0 - smoothstep(0.25 * r, r, length(d.xz)));
		}
		worn *= footpath;
		rough = mix(rough, rough * 0.55, worn);
		albedo *= 1.0 + 0.12 * worn;
		normal = mix(normal, wn * length(normal), 0.6 * worn);
	}
	ALBEDO = albedo * tint * level_tint;
	ROUGHNESS = rough;
	METALLIC = metallic;
	// Geometric shadowing: the bevels of the normal map tilt a few pixels toward
	// the moon on faces turned from it, and they glinted as white lines. The
	// true surface decides; lit faces keep the default specular (0.5).
	if (dot(moon_dir, moon_dir) > 0.0) {
		SPECULAR = 0.5 * smoothstep(-0.05, 0.25, dot(wn, moon_dir));
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(normal), 0.0)).xyz);
	EMISSION = emission_color * emission_energy;
}
