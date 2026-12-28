// Rebuilds maps/relay/relay.gdshader from maps/common/lit.gdshader: the same walls with winter on them.
// Run after lit.gdshader changes: node art/relay/make_shader.mjs
import fs from "fs";
import path from "path";
import url from "url";

const game = path.join(path.dirname(url.fileURLToPath(import.meta.url)), "..", "..", "game", "maps");
let s = fs.readFileSync(path.join(game, "common", "lit.gdshader"), "utf8").replace(/\r\n/g, "\n");
s = s.slice(s.indexOf("shader_type spatial;"));
function swap(from, to) {
	if (!s.includes(from)) throw new Error("lit.gdshader no longer has: " + from);
	s = s.replace(from, to);
}
swap('#include "res://sky/cloud_shade.gdshaderinc"', `#include "res://sky/cloud_shade.gdshaderinc"
#include "res://maps/relay/relay_snow.gdshaderinc"
// The kit's number for plain snow (relay_light.gd).
const int SNOW = 38;`);
swap("uniform vec3 fill_open = vec3(0.55, 0.72, 1.12);", "uniform vec3 fill_open = vec3(0.3, 0.38, 0.6);");
swap("uniform vec3 fill_in = vec3(0.46, 0.45, 0.45);", "uniform vec3 fill_in = vec3(0.62, 0.52, 0.45);");
swap("uniform float lamp_power = 3.9;", "uniform float lamp_power = 2.6;");
swap("	bool ours = kind >= 26;\n", `	bool plain_snow = kind == SNOW;
	if (plain_snow) {
		kind = 24;
		layer = 24.0;
	}
	bool ours = kind >= 26;
`);
swap("	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));", `	// Winter. Level things under the open sky are capped; the foot of walls catches the splash.
	float skyward = smoothstep(0.3, 0.65, baked.a);
	float lying = smoothstep(0.5, 0.78, facing.y + (patches.a - 0.5) * 0.55) * skyward;
	float splashed = foot * upright * skyward * smoothstep(0.35, 0.6, patches.g);
	float rime = upright * skyward * smoothstep(0.55, 0.85, streak.b * 0.6 + patches.b * 0.5) * 0.22;
	float white = plain_snow ? 1.0 : clamp(max(lying, max(splashed * 0.75, rime)), 0.0, 1.0);
	if (white > 0.0) {
		vec4 snow = snow_at(spot.xz + spot.y * vec2(0.7, 0.45));
		col = mix(col, SNOW_WHITE * snow.x, white);
		rough = mix(rough, 0.85, white);
		metal *= 1.0 - white;
		bump.ag = mix(bump.ag, snow.yz, white);
		bump.b = mix(bump.b, 1.0, white);
	}
	ALBEDO = pow(max(col, vec3(0.0)), vec3(2.2));`);
swap("	float damp = wet * up_flat", "	float damp = 0.0 * wet * up_flat");
swap("	NORMAL_MAP_DEPTH = ours ? 1.5 : 1.15;", `	NORMAL_MAP_DEPTH = ours ? 1.5 : 1.15;
	EMISSION += vec3(0.9, 0.95, 1.1) * snow_glint(spot, normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz)) * white * skyward * (1.0 - smoothstep(4.0, 12.0, length(VERTEX))) * 0.6;`);
const head = `// Made by art/relay/make_shader.mjs from maps/common/lit.gdshader; change it there.
// Relay's walls with winter on them: snow lies on whatever faces the open sky, is splashed up the
// foot of walls, and frost greys the rest.
`;
fs.writeFileSync(path.join(game, "relay", "relay.gdshader"), head + s);
console.log("relay.gdshader written");
