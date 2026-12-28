// As cores do chão, iguais no mapa e no campo de batalha. Tons quentes e calmos: o que tem de saltar à vista são as pessoas e as casas.

vec3 tom5(int n, vec3 a, vec3 b, vec3 c, vec3 d, vec3 e) {
	return n <= 0 ? a : (n == 1 ? b : (n == 2 ? c : (n == 3 ? d : e)));
}

vec3 tom_erva(int n) {
	return tom5(n, vec3(0.196, 0.302, 0.192), vec3(0.294, 0.404, 0.216), vec3(0.365, 0.471, 0.239), vec3(0.439, 0.537, 0.267), vec3(0.549, 0.624, 0.325));
}

vec3 tom_mata(int n) {
	return tom5(n, vec3(0.133, 0.208, 0.165), vec3(0.176, 0.267, 0.180), vec3(0.227, 0.325, 0.196), vec3(0.286, 0.388, 0.216), vec3(0.365, 0.463, 0.243));
}

vec3 tom_palha(int n) {
	return tom5(n, vec3(0.310, 0.337, 0.196), vec3(0.435, 0.451, 0.235), vec3(0.518, 0.522, 0.271), vec3(0.600, 0.588, 0.314), vec3(0.698, 0.671, 0.392));
}

// o chão de cada região, nos mesmos cinco tons da erva
vec3 tom_chao(int t, int n) {
	if (t == 1) return tom5(n, vec3(0.490, 0.565, 0.678), vec3(0.655, 0.725, 0.804), vec3(0.780, 0.835, 0.882), vec3(0.867, 0.902, 0.929), vec3(0.957, 0.969, 0.973));
	if (t == 2) return tom5(n, vec3(0.165, 0.145, 0.160), vec3(0.235, 0.205, 0.212), vec3(0.302, 0.263, 0.259), vec3(0.373, 0.322, 0.302), vec3(0.478, 0.408, 0.361));
	if (t == 3) return tom5(n, vec3(0.588, 0.431, 0.294), vec3(0.741, 0.573, 0.376), vec3(0.827, 0.671, 0.451), vec3(0.890, 0.757, 0.533), vec3(0.949, 0.855, 0.663));
	if (t == 4) return tom5(n, vec3(0.208, 0.345, 0.231), vec3(0.302, 0.463, 0.267), vec3(0.388, 0.545, 0.302), vec3(0.486, 0.620, 0.353), vec3(0.624, 0.722, 0.435));
	if (t == 5) return tom5(n, vec3(0.373, 0.365, 0.220), vec3(0.510, 0.490, 0.282), vec3(0.612, 0.573, 0.333), vec3(0.698, 0.647, 0.396), vec3(0.808, 0.753, 0.518));
	if (t == 6) return tom5(n, vec3(0.180, 0.325, 0.220), vec3(0.263, 0.443, 0.247), vec3(0.345, 0.533, 0.275), vec3(0.459, 0.624, 0.325), vec3(0.627, 0.741, 0.420));
	if (t == 7) return tom5(n, vec3(0.384, 0.345, 0.204), vec3(0.533, 0.482, 0.267), vec3(0.635, 0.573, 0.325), vec3(0.722, 0.655, 0.392), vec3(0.827, 0.769, 0.525));
	return tom_erva(n);
}
