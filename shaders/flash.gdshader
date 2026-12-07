shader_type canvas_item;
// Destello provisional: tiñe la pieza de un color plano (desvío en ámbar, bloqueo en gris).

uniform vec4 flash_color : source_color = vec4(1.0);
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	COLOR = vec4(mix(c.rgb, flash_color.rgb, flash_amount), c.a);
}
