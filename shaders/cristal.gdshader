// 💎 Cristal de l'Île de cristal : facettes luisantes, lueur propre qui bat doucement, liseré
// clair sur les arêtes vues de biais, et (option) flottement lent de haut en bas pour les
// cristaux qui lévitent. Chaque cristal bat et flotte à son rythme, d'après sa position.
shader_type spatial;

// 💎 Couleur du cristal (les sommets l'assombrissent vers la base)
uniform vec3 teinte : source_color = vec3(0.3, 0.85, 0.8);
// 💎 Force de la lueur propre
uniform float lueur = 0.6;
// 💎 Amplitude du flottement, en unités du monde (0 = cristal planté, immobile)
uniform float flottement = 0.0;

varying float phase;

void vertex() {
	vec3 origine = MODEL_MATRIX[3].xyz;
	phase = origine.x * 0.37 + origine.y * 0.53 + origine.z * 0.21;
	if (flottement > 0.0) {
		// 💎 Vers le haut du monde, quelle que soit l'inclinaison ou la taille du cristal
		vec3 haut = (inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
		VERTEX += haut * sin(TIME * 0.55 + phase) * flottement;
	}
}

void fragment() {
	vec3 couleur = teinte * COLOR.rgb;
	float bord = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float pouls = 0.86 + 0.14 * sin(TIME * 1.2 + phase);
	ALBEDO = couleur;
	ROUGHNESS = 0.22;
	SPECULAR = 0.6;
	EMISSION = couleur * lueur * pouls + mix(teinte, vec3(1.0), 0.55) * bord * lueur * 0.7;
}
