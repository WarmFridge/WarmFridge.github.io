shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The coast behind you: a picture on a strip, and where the picture has nothing the sky, so that nothing has to be blended. Two rows of it: UV.x runs from 0 to 2.
#include "water.gdshaderinc"
uniform sampler2D pic : source_color, repeat_disable, filter_linear_mipmap;
uniform float gloom = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float low = step(1.0, UV.x); vec2 q = vec2(UV.x - low, (clamp(UV.y, 0.006, 0.994) + low) * 0.5); vec2 w = vec2(UV.x, UV.y * 0.5); vec4 c = textureGrad(pic, q, dFdx(w), dFdy(w)); vec3 d = normalize(wp - (CAMERA_POSITION_WORLD + mat3(INV_VIEW_MATRIX) * EYE_OFFSET));
	ALBEDO = mix(sky_color(d, 0.0) * mix(1.0, 0.72, gloom), c.rgb * mix(1.0, 0.45, gloom), c.a);
}
