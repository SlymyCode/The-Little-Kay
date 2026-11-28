shader_type canvas_item;

uniform sampler2D order_map : filter_nearest;
uniform vec2 rect_position;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform vec4 edge_color : source_color = vec4(1.0, 0.93, 0.72, 1.0);
uniform float edge_width = 0.07;

varying vec2 local_position;

void vertex() {
	local_position = VERTEX;
}

void fragment() {
	float order = texelFetch(order_map, ivec2(floor(local_position - rect_position)), 0).r;
	if (order < progress) {
		COLOR.a = 0.0;
	} else if (order < progress + edge_width) {
		COLOR.rgb = edge_color.rgb;
	}
}
