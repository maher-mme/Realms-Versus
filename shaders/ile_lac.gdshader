// 🌊 Île avec lac : même rendu que le matériau à couleurs de sommets, mais la moitié avant
// de l'île (z > 0) est découpée à l'endroit du bassin, pour qu'on voie l'intérieur du
// lac comme dans un aquarium. La fenêtre suit le profil du bassin (voir PALIERS_LAC
// dans scripts/decor/ile_volante.gd), donc on ne voit jamais à travers l'île.
// 🌊 Les faces internes de la coque sont dessinées aussi (cull_disabled), en terre
// sableuse sombre : la fenêtre, plus proche de la caméra que la cuvette, paraît un peu
// plus grande qu'elle, et sans cela on verrait le ciel dans l'écart.
shader_type spatial;
render_mode cull_disabled;

uniform float rayon_x = 5.0;
uniform float profondeur = 3.0;
// 🌊 Couleur de l'intérieur de l'île, vue par la découpe
uniform vec3 interieur : source_color = vec3(0.28, 0.24, 0.16);

varying vec3 position_locale;

// 🌊 Rayon du bassin selon la fraction de profondeur (0 en surface, 1 au fond)
float rayon_bassin(float f) {
	if (f < 0.23) {
		return mix(1.0, 0.9, f / 0.23);
	} else if (f < 0.67) {
		return mix(0.9, 0.75, (f - 0.23) / 0.44);
	}
	return mix(0.75, 0.55, (f - 0.67) / 0.33);
}

void vertex() {
	position_locale = VERTEX;
}

void fragment() {
	// 🌊 Seulement sous le niveau de l'herbe : la bande d'herbe devant le lac reste visible
	if (position_locale.z > 0.0 && position_locale.y < -0.02 && position_locale.y > -profondeur) {
		float f = clamp(-position_locale.y / profondeur, 0.0, 1.0);
		if (abs(position_locale.x) < rayon_x * rayon_bassin(f)) {
			discard;
		}
	}
	// 🌊 Couleurs de sommets enregistrées en sRGB : on les passe en linéaire comme le matériau standard
	vec3 c = COLOR.rgb;
	vec3 lineaire = mix(pow((c + vec3(0.055)) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045)));
	if (!FRONT_FACING) {
		// 🌊 Face interne de la coque : terre sableuse sombre, éclairée comme si elle nous faisait face
		lineaire = interieur;
		NORMAL = -NORMAL;
	}
	ALBEDO = lineaire;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}
