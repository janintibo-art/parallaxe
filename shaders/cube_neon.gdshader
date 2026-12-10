shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Bloc translucide aux arêtes néon (direction artistique PARALLAXE).
uniform vec4 couleur : source_color = vec4(0.25, 0.9, 1.0, 1.0);
uniform float remplissage = 0.28;
uniform float epaisseur = 0.09;
uniform float eclat = 1.0;
uniform float demi_taille = 0.47;

varying vec3 position_locale;

void vertex() {
	position_locale = VERTEX;
}

void fragment() {
	vec3 a = abs(position_locale) / demi_taille;
	float seuil = 1.0 - epaisseur;
	float n = step(seuil, a.x) + step(seuil, a.y) + step(seuil, a.z);
	float arete = step(1.5, n);
	float hauteur = clamp(position_locale.y / demi_taille * 0.5 + 0.5, 0.0, 1.0);
	vec3 interieur = couleur.rgb * (0.45 + 0.4 * hauteur);
	vec3 lumiere = couleur.rgb * 1.8 + vec3(0.18);
	float bordure_vue = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0);
	vec3 verre = interieur + couleur.rgb * bordure_vue * 0.9;
	ALBEDO = mix(verre, lumiere, arete) * eclat;
	ALPHA = clamp((mix(remplissage + bordure_vue * 0.35, 1.0, arete)) * couleur.a, 0.0, 1.0);
}
