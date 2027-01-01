// Welche Verkleinerungsstufe der Textur hier gezeichnet wird (0 = volle Grösse). Nur in fragment().
// Compatibility kennt textureQueryLod nicht, darum wird die Stufe dort aus der Änderung der UV von Bildpunkt zu Bildpunkt gerechnet.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
#define TEXTURE_LEVEL(image, uv) (0.5 * log2(max(max(dot(dFdx(uv) * vec2(textureSize(image, 0)), dFdx(uv) * vec2(textureSize(image, 0))), \
		dot(dFdy(uv) * vec2(textureSize(image, 0)), dFdy(uv) * vec2(textureSize(image, 0)))), 0.000001)))
#else
#define TEXTURE_LEVEL(image, uv) (textureQueryLod(image, uv).y)
#endif
