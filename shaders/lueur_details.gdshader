shader_type spatial;
// 🕯️ Ce qui luit dans les petits détails d'un terrain (cage des lanternes, champignons,
// fleurs de nuit) : la couleur vient des sommets, sans ombrage, poussée au-dessus du blanc
// pour accrocher le halo ; « battement » fait vaciller doucement la lueur (0 = fixe)
render_mode unshaded, shadows_disabled;

uniform float energie = 2.2;
uniform float battement = 0.0;

void fragment() {
	vec3 couleur = pow(COLOR.rgb, vec3(2.2));
	float vacille = 1.0 + battement * sin(TIME * 5.3) * sin(TIME * 2.1 + 1.0);
	ALBEDO = couleur * energie * vacille;
}
