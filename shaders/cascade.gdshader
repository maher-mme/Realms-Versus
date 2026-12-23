// 🌊 Eau qui coule (ruisseau et cascade de la Jungle tropicale) : des filets d'écume
// blanche défilent le long du ruban (UV.y = sens du courant, UV.x = largeur), les bords
// moussent, et la fin du ruban se fond dans le vide (la cascade se perd en brume).
shader_type spatial;
render_mode cull_disabled;

uniform vec3 eau : source_color = vec3(0.2, 0.62, 0.9);
uniform vec3 ecume : source_color = vec3(0.95, 0.99, 1.0);
// 🌊 Vitesse du courant et nombre de filets sur la longueur du ruban
uniform float vitesse = 0.6;
uniform float longueur = 6.0;
// 🌊 Part de la fin du ruban qui s'efface (0 = rien, 0.5 = la moitié)
uniform float fondu = 0.0;
uniform float opacite = 0.86;

void fragment() {
	float v = UV.y * longueur - TIME * vitesse;
	// 🌊 Filets : des bandes qui serpentent un peu, plus serrées sur les bords
	float filet = sin(UV.x * 26.0 + sin(v * 2.1) * 1.4) * 0.5 + 0.5;
	float vague = fract(v + sin(UV.x * 9.0) * 0.25);
	float blanc = step(0.78, filet) * step(0.35, vague);
	float bord = smoothstep(0.34, 0.5, abs(UV.x - 0.5));
	blanc = max(blanc, bord * step(0.3, fract(v * 1.7)));
	vec3 couleur = mix(eau, ecume, clamp(blanc, 0.0, 1.0) * 0.85);
	ALBEDO = couleur;
	ROUGHNESS = 0.25;
	EMISSION = couleur * 0.12;
	ALPHA = opacite * (1.0 - smoothstep(1.0 - fondu, 1.0, UV.y) * step(0.001, fondu));
}
