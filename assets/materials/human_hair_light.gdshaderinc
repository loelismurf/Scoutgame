// Licht auf Haaren (human_hair, human_strands): Ein Haar ist ein dünner Zylinder. Es glänzt nicht wie eine Fläche in einem Punkt,
// sondern als Band quer über alle Haare, dahinter ein zweites, farbiges Band aus dem Inneren (nach Kajiya-Kay und Marschner).
// Nötig: varying vec3 strand (Richtung der Haare, Kamera-Raum), varying float strand_shift (−1 … 1, je Strähne anders).

float hair_band(vec3 along, vec3 half_way, float sharpness) {
	float d = dot(along, half_way);
	return smoothstep(-1.0, 0.0, d) * pow(sqrt(max(1.0 - d * d, 0.0)), sharpness);
}

void hair_light(vec3 normal, vec3 light, vec3 view, vec3 along, float shift, vec3 color, float shine, vec3 energy,
		inout vec3 diffuse, inout vec3 specular) {
	float side = dot(along, light);
	float facing = dot(normal, light);
	// Zylinder und Fläche gemischt: Die Fläche gibt dem Kopf seine Form, der Zylinder macht die Haare weich.
	float lit = mix(clamp((facing + 0.25) / 1.25, 0.0, 1.0), sqrt(max(1.0 - side * side, 0.0)) * smoothstep(-0.35, 0.5, facing), 0.4);
	diffuse += energy * lit / PI;
	vec3 half_way = normalize(light + view);
	float seen = smoothstep(-0.1, 0.4, facing);
	float first = hair_band(normalize(along + normal * (0.10 + shift * 0.10)), half_way, 90.0);
	float second = hair_band(normalize(along - normal * (0.16 - shift * 0.12)), half_way, 18.0);
	specular += energy / PI * seen * shine * (first * 0.05 + second * 0.45 * color);
	// Gegen das Licht leuchten die Spitzen.
	diffuse += energy / PI * pow(clamp(dot(-light, view), 0.0, 1.0), 6.0) * 0.35;
}
