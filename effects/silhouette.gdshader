shader_type canvas_item;

uniform vec3 silhouette_color = vec3(0.263, 0.400, 0.749);

void fragment() {
	COLOR = vec4(silhouette_color, COLOR.a);
}
