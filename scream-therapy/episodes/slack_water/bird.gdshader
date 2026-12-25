shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform float now = 0.0;
uniform float phase = 0.0;
uniform float hard = 0.4;
varying float tip;
void vertex() { tip = abs(VERTEX.x); float f = sin(now * mix(3.0, 9.0, hard) + phase * 6.0); VERTEX.y += tip * (0.16 + 0.55 * hard * f) + tip * tip * 0.22 * (hard * f - 0.7); }
void fragment() { ALBEDO = mix(vec3(0.62, 0.64, 0.64), vec3(0.05), smoothstep(0.52, 0.60, tip)); }
