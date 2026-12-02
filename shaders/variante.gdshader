shader_type canvas_item;
// 👥 Deuxième exemplaire d'un même combattant dans un match : on décale la teinte de tout
// son dessin (sans toucher à la luminosité ni à la transparence) pour le distinguer du premier.
// Posé par Personnage.poser_variante(), avec le décalage de teinte de 0 à 1 (tour complet).

uniform float decalage_teinte : hint_range(0.0, 1.0) = 0.0;

varying vec4 modulation; // la couleur « modulate » du sprite (clignotement, teintes d'effets)


// 🎨 RVB → TSV et retour (formules classiques de Sam Hocevar)
vec3 rvb_vers_tsv(vec3 c) {
	vec4 k = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, k.wz), vec4(c.gb, k.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}


vec3 tsv_vers_rvb(vec3 c) {
	vec4 k = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + k.xyz) * 6.0 - k.www);
	return c.z * mix(k.xxx, clamp(p - k.xxx, 0.0, 1.0), c.y);
}


void vertex() {
	modulation = COLOR;
}


void fragment() {
	vec4 image = texture(TEXTURE, UV);
	vec3 tsv = rvb_vers_tsv(image.rgb);
	tsv.x = fract(tsv.x + decalage_teinte);
	COLOR = vec4(tsv_vers_rvb(tsv), image.a) * modulation;
}
