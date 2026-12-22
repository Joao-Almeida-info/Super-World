extends RefCounted
# Aparência: raças, cabelos, rabos e cores.

const RACES := ["Humano", "Áureo", "Cristalino", "Ferino", "Rochoso", "Abissal", "Astral", "Autômato"]
const RACE_INFO := {
	"Humano": "Equilibrado. Mais stamina.",
	"Áureo": "Golpes mais fortes.",
	"Cristalino": "Mais vida e ki rápido.",
	"Ferino": "Corre e esquiva melhor.",
	"Rochoso": "Muita vida, mais lento.",
	"Abissal": "Stamina alta e ki rápido.",
	"Astral": "Carrega ki muito rápido.",
	"Autômato": "Forte e resistente, ki lento.",
}
# vida, stamina, dano, carga de ki, velocidade, custo da esquiva
const STATS := {
	"Humano": [100, 130, 10.5, 24, 1.0, 18],
	"Áureo": [100, 100, 13.0, 24, 1.0, 18],
	"Cristalino": [115, 100, 10.5, 32, 1.0, 18],
	"Ferino": [95, 110, 10.5, 24, 1.2, 12],
	"Rochoso": [140, 100, 11.5, 20, 0.88, 22],
	"Abissal": [105, 120, 10.0, 30, 1.05, 16],
	"Astral": [90, 100, 11.0, 42, 1.05, 16],
	"Autômato": [120, 110, 12.0, 17, 0.95, 18],
}
const BUILDS := ["Magro", "Atlético", "Forte", "Gigante"]
const BUILD_BULK := [-0.012, 0.0, 0.016, 0.03]
const BUILD_SIZE := [0.97, 1.0, 1.03, 1.14]
const HAIRS := ["Curto", "Juba", "Ventania", "Moicano", "Longo", "Rabo de cavalo", "Cristais", "Careca", "Franja", "Ondulado", "Coque", "Tranças", "Chama", "Topete", "Dois rabos", "Raspado"]
const TAILS := ["Sem rabo", "Felino", "Raposa", "Réptil", "Dragão", "Curto", "Dois rabos"]
const EXTRAS := ["Nada", "Orelhas", "Chifres curvos", "Chifres retos", "Barbatanas", "Coroa de pedra"]
const EYES := ["Calmo", "Bravo", "Brilhante", "Gentil", "Fera", "Frio"]
const IRIS := [Color(0.35, 0.22, 0.12), Color(0.2, 0.45, 0.9), Color(0.25, 0.7, 0.3), Color(0.95, 0.65, 0.12), Color(0.9, 0.15, 0.15), Color(0.6, 0.3, 0.9), Color(0.35, 0.95, 0.95), Color(0.1, 0.1, 0.13)]
const MARKS := ["Nenhuma", "Cicatriz no olho", "Listras", "Pintura de guerra", "Sardas", "Símbolo na testa"]
const SKINS := [Color(0.98, 0.8, 0.67), Color(0.94, 0.7, 0.53), Color(0.82, 0.57, 0.4), Color(0.63, 0.41, 0.28), Color(0.45, 0.29, 0.2), Color(0.3, 0.19, 0.14), Color(0.42, 0.64, 0.85), Color(0.35, 0.68, 0.62), Color(0.76, 0.66, 0.92), Color(0.86, 0.4, 0.36), Color(0.6, 0.6, 0.64), Color(0.93, 0.93, 0.97)]
const HAIRC := [Color(0.1, 0.09, 0.13), Color(0.36, 0.18, 0.1), Color(0.92, 0.75, 0.3), Color(0.9, 0.9, 0.96), Color(0.75, 0.15, 0.16), Color(0.2, 0.42, 0.85), Color(0.25, 0.85, 0.8), Color(0.9, 0.45, 0.7), Color(0.3, 0.65, 0.25), Color(0.5, 0.25, 0.75), Color(0.95, 0.5, 0.15), Color(0.5, 0.5, 0.55)]
const SUITS := [
	[Color(0.08, 0.42, 0.48), Color(0.12, 0.13, 0.22), Color(1.0, 0.6, 0.18)],
	[Color(0.62, 0.08, 0.14), Color(0.16, 0.14, 0.18), Color(1.0, 0.8, 0.3)],
	[Color(0.16, 0.2, 0.34), Color(0.34, 0.82, 0.8), Color(0.95, 0.97, 1.0)],
	[Color(0.93, 0.93, 0.96), Color(0.2, 0.3, 0.62), Color(0.9, 0.25, 0.25)],
	[Color(0.34, 0.2, 0.5), Color(0.13, 0.11, 0.17), Color(0.6, 1.0, 0.45)],
	[Color(0.2, 0.42, 0.22), Color(0.3, 0.2, 0.13), Color(0.95, 0.85, 0.5)],
]
const SUIT_NAMES := ["Maré", "Brasa", "Cristal", "Nobre", "Sombra", "Mata"]
const AURAS := [Color(1.0, 0.8, 0.12), Color(0.25, 0.65, 1.0), Color(1.0, 0.25, 0.18), Color(0.3, 1.0, 0.55), Color(0.8, 0.35, 1.0)]
const DEFAULTS := {
	"Humano": {"build": 1, "hair": 0, "hairc": 1, "skin": 0, "eyes": 0, "iris": 0, "marks": 0, "extra": 0, "suit": 0, "tail": 0, "scarf": 1, "aura": 0},
	"Áureo": {"build": 2, "hair": 1, "hairc": 3, "skin": 2, "eyes": 1, "iris": 3, "marks": 0, "extra": 0, "suit": 1, "tail": 0, "scarf": 1, "aura": 2},
	"Cristalino": {"build": 1, "hair": 6, "hairc": 6, "skin": 6, "eyes": 2, "iris": 6, "marks": 0, "extra": 0, "suit": 2, "tail": 0, "scarf": 0, "aura": 3},
	"Ferino": {"build": 1, "hair": 2, "hairc": 4, "skin": 3, "eyes": 4, "iris": 2, "marks": 2, "extra": 1, "suit": 5, "tail": 2, "scarf": 0, "aura": 0},
	"Rochoso": {"build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 5, "iris": 3, "marks": 0, "extra": 5, "suit": 4, "tail": 0, "scarf": 0, "aura": 0},
	"Abissal": {"build": 1, "hair": 4, "hairc": 5, "skin": 7, "eyes": 3, "iris": 6, "marks": 2, "extra": 4, "suit": 2, "tail": 3, "scarf": 0, "aura": 1},
	"Astral": {"build": 0, "hair": 12, "hairc": 9, "skin": 8, "eyes": 2, "iris": 5, "marks": 5, "extra": 2, "suit": 3, "tail": 0, "scarf": 1, "aura": 4},
	"Autômato": {"build": 2, "hair": 15, "hairc": 11, "skin": 11, "eyes": 2, "iris": 4, "marks": 1, "extra": 0, "suit": 4, "tail": 0, "scarf": 0, "aura": 1},
}


const SIZES := {"build": 4, "hair": 16, "hairc": 12, "skin": 12, "eyes": 6, "iris": 8, "marks": 6, "extra": 6, "suit": 6, "tail": 7, "scarf": 2, "aura": 5}


# mecha: [raiz, direção, curvatura, largura, comprimento]; coordenadas da cabeça sem escala
static func hair(style: String) -> Array:
	match style:
		"Curto":
			return [
				[Vector3(-0.045, 1.795, 0.05), Vector3(0.75, 0.2, 0.55), Vector3(0.1, -0.5, 0.05), 0.05, 0.13],
				[Vector3(-0.05, 1.80, 0.02), Vector3(0.9, 0.35, 0.2), Vector3(0.1, -0.5, 0), 0.055, 0.17],
				[Vector3(-0.04, 1.81, -0.03), Vector3(0.9, 0.3, -0.2), Vector3(0.1, -0.5, 0), 0.055, 0.17],
				[Vector3(-0.02, 1.79, -0.08), Vector3(0.5, 0.0, -0.8), Vector3(0, -0.5, 0), 0.055, 0.14],
				[Vector3(-0.05, 1.79, 0.03), Vector3(-0.7, -0.1, 0.35), Vector3(0, -0.6, 0), 0.045, 0.1],
				[Vector3(-0.055, 1.78, -0.04), Vector3(-0.6, -0.1, -0.4), Vector3(0, -0.6, 0), 0.05, 0.12],
				[Vector3(0, 1.72, -0.11), Vector3(0, -0.8, -0.35), Vector3(0, -0.2, 0.2), 0.065, 0.12],
			]
		"Juba":
			return [
				[Vector3(0, 1.80, 0.06), Vector3(0, 0.5, -0.85), Vector3(0, -0.15, -0.25), 0.075, 0.30],
				[Vector3(0.05, 1.79, 0.04), Vector3(0.35, 0.35, -0.85), Vector3(0.05, -0.3, -0.1), 0.065, 0.32],
				[Vector3(-0.05, 1.79, 0.04), Vector3(-0.35, 0.35, -0.85), Vector3(-0.05, -0.3, -0.1), 0.065, 0.32],
				[Vector3(0.075, 1.75, 0.0), Vector3(0.4, 0.0, -0.9), Vector3(0.0, -0.4, 0.05), 0.055, 0.30],
				[Vector3(-0.075, 1.75, 0.0), Vector3(-0.4, 0.0, -0.9), Vector3(0.0, -0.4, 0.05), 0.055, 0.30],
				[Vector3(0, 1.76, -0.08), Vector3(0, -0.2, -0.95), Vector3(0, -0.6, 0.15), 0.085, 0.38],
				[Vector3(0.05, 1.70, -0.09), Vector3(0.15, -0.6, -0.7), Vector3(0, -0.4, 0.2), 0.06, 0.34],
				[Vector3(-0.05, 1.70, -0.09), Vector3(-0.15, -0.6, -0.7), Vector3(0, -0.4, 0.2), 0.06, 0.34],
				[Vector3(0.03, 1.80, 0.07), Vector3(0.5, 0.1, 0.6), Vector3(0.1, -0.9, 0), 0.028, 0.13],
			]
		"Ventania":  # tudo soprado para o mesmo lado
			return [
				[Vector3(0.05, 1.80, 0.05), Vector3(-0.85, 0.45, 0.3), Vector3(-0.2, 0.05, 0), 0.05, 0.24],
				[Vector3(0.03, 1.81, 0.01), Vector3(-0.85, 0.55, -0.05), Vector3(-0.2, 0.1, -0.1), 0.06, 0.30],
				[Vector3(0.03, 1.81, -0.04), Vector3(-0.75, 0.5, -0.4), Vector3(-0.2, 0.0, -0.1), 0.06, 0.30],
				[Vector3(-0.05, 1.77, -0.03), Vector3(-0.95, 0.15, -0.3), Vector3(-0.1, 0.05, -0.1), 0.055, 0.24],
				[Vector3(-0.04, 1.73, -0.08), Vector3(-0.7, -0.15, -0.7), Vector3(-0.2, -0.1, 0), 0.055, 0.23],
				[Vector3(0.06, 1.76, -0.05), Vector3(-0.1, 0.1, -0.95), Vector3(-0.5, 0.0, 0), 0.055, 0.22],
				[Vector3(0.05, 1.79, 0.075), Vector3(-0.8, -0.05, 0.4), Vector3(-0.1, -0.5, 0), 0.03, 0.15],
				[Vector3(0.07, 1.76, 0.03), Vector3(0.3, -0.8, 0.3), Vector3(0, 0, 0.1), 0.025, 0.12],
			]
		"Moicano":
			return [
				[Vector3(0, 1.79, 0.07), Vector3(0, 0.75, 0.6), Vector3(0, 0.1, -0.3), 0.035, 0.17],
				[Vector3(0, 1.81, 0.03), Vector3(0, 0.95, 0.2), Vector3(0, 0.0, -0.4), 0.042, 0.22],
				[Vector3(0, 1.81, -0.03), Vector3(0, 0.9, -0.3), Vector3(0, 0.0, -0.3), 0.045, 0.23],
				[Vector3(0, 1.78, -0.08), Vector3(0, 0.55, -0.8), Vector3(0, -0.1, -0.2), 0.045, 0.22],
				[Vector3(0, 1.73, -0.11), Vector3(0, 0.05, -1), Vector3(0, -0.4, 0), 0.042, 0.2],
			]
		"Longo":
			return [
				[Vector3(0.03, 1.80, 0.05), Vector3(0.75, -0.1, 0.4), Vector3(0.0, -0.9, -0.05), 0.045, 0.2],
				[Vector3(-0.03, 1.80, 0.05), Vector3(-0.75, -0.1, 0.4), Vector3(0.0, -0.9, -0.05), 0.045, 0.2],
				[Vector3(0.06, 1.77, -0.02), Vector3(0.4, -0.7, -0.2), Vector3(-0.05, -0.4, -0.05), 0.055, 0.4],
				[Vector3(-0.06, 1.77, -0.02), Vector3(-0.4, -0.7, -0.2), Vector3(0.05, -0.4, -0.05), 0.055, 0.4],
				[Vector3(0, 1.78, -0.08), Vector3(0, -0.6, -0.6), Vector3(0, -0.6, 0.15), 0.09, 0.48],
				[Vector3(0.05, 1.74, -0.08), Vector3(0.15, -0.8, -0.45), Vector3(0, -0.4, 0.1), 0.065, 0.46],
				[Vector3(-0.05, 1.74, -0.08), Vector3(-0.15, -0.8, -0.45), Vector3(0, -0.4, 0.1), 0.065, 0.46],
			]
		"Rabo de cavalo":
			return [
				[Vector3(0, 1.79, -0.10), Vector3(0, 0.4, -0.8), Vector3(0, -0.9, 0.05), 0.05, 0.44],
				[Vector3(0.02, 1.79, -0.10), Vector3(0.25, 0.3, -0.8), Vector3(0.05, -0.9, 0.05), 0.04, 0.38],
				[Vector3(0.02, 1.80, 0.07), Vector3(0.65, 0.05, 0.45), Vector3(0.05, -0.9, 0), 0.03, 0.14],
				[Vector3(-0.02, 1.80, 0.07), Vector3(-0.65, 0.05, 0.45), Vector3(-0.05, -0.9, 0), 0.03, 0.14],
				[Vector3(0, 1.80, 0.04), Vector3(0, 0.05, -1), Vector3.ZERO, 0.07, 0.14],
			]
		"Cristais":
			return [
				[Vector3(0, 1.80, 0.04), Vector3(0, 0.9, -0.2), Vector3.ZERO, 0.035, 0.17],
				[Vector3(0, 1.80, -0.04), Vector3(0, 0.85, -0.5), Vector3.ZERO, 0.045, 0.24],
				[Vector3(0, 1.77, -0.1), Vector3(0, 0.45, -0.9), Vector3.ZERO, 0.042, 0.2],
				[Vector3(0.055, 1.78, -0.03), Vector3(0.6, 0.7, -0.4), Vector3.ZERO, 0.03, 0.14],
				[Vector3(-0.055, 1.78, -0.03), Vector3(-0.6, 0.7, -0.4), Vector3.ZERO, 0.03, 0.14],
			]
		"Franja":
			return [
				[Vector3(0.04, 1.8, 0.075), Vector3(0.35, 0, 0.5), Vector3(0, -1.1, 0), 0.042, 0.13],
				[Vector3(0, 1.8, 0.08), Vector3(-0.05, 0, 0.6), Vector3(0, -1.1, 0), 0.042, 0.13],
				[Vector3(-0.04, 1.8, 0.075), Vector3(-0.4, 0, 0.5), Vector3(0, -1.1, 0), 0.042, 0.13],
				[Vector3(0.07, 1.77, 0.03), Vector3(0.5, -0.5, 0.25), Vector3(-0.05, -0.5, 0), 0.045, 0.19],
				[Vector3(-0.07, 1.77, 0.03), Vector3(-0.5, -0.5, 0.25), Vector3(0.05, -0.5, 0), 0.045, 0.19],
				[Vector3(0.05, 1.75, -0.08), Vector3(0.2, -0.6, -0.4), Vector3(0, -0.4, 0.15), 0.065, 0.2],
				[Vector3(-0.05, 1.75, -0.08), Vector3(-0.2, -0.6, -0.4), Vector3(0, -0.4, 0.15), 0.065, 0.2],
				[Vector3(0, 1.75, -0.1), Vector3(0, -0.6, -0.4), Vector3(0, -0.4, 0.15), 0.07, 0.2],
			]
		"Ondulado":
			return [
				[Vector3(0.05, 1.81, 0.04), Vector3(0.7, 0.3, 0.3), Vector3(0.1, -0.8, 0.2), 0.06, 0.17],
				[Vector3(-0.05, 1.81, 0.04), Vector3(-0.7, 0.3, 0.3), Vector3(-0.1, -0.8, 0.2), 0.06, 0.17],
				[Vector3(0.07, 1.78, -0.04), Vector3(0.8, 0, -0.3), Vector3(-0.2, -0.8, 0.1), 0.065, 0.22],
				[Vector3(-0.07, 1.78, -0.04), Vector3(-0.8, 0, -0.3), Vector3(0.2, -0.8, 0.1), 0.065, 0.22],
				[Vector3(0.04, 1.78, -0.1), Vector3(0.3, 0.1, -0.8), Vector3(0.1, -0.9, 0.3), 0.07, 0.24],
				[Vector3(-0.04, 1.78, -0.1), Vector3(-0.3, 0.1, -0.8), Vector3(-0.1, -0.9, 0.3), 0.07, 0.24],
				[Vector3(0, 1.82, 0), Vector3(0.2, 0.6, -0.4), Vector3(0, -0.5, -0.4), 0.07, 0.14],
			]
		"Coque":
			return [
				[Vector3(0, 1.83, -0.06), Vector3(0, 0.9, -0.35), Vector3(0, -0.1, 0), 0.055, 0.1],
				[Vector3(0.02, 1.88, -0.09), Vector3(0.6, 0.4, -0.3), Vector3(-0.5, 0.2, 0), 0.04, 0.09],
				[Vector3(-0.02, 1.88, -0.09), Vector3(-0.6, 0.4, -0.3), Vector3(0.5, 0.2, 0), 0.04, 0.09],
				[Vector3(0.055, 1.79, 0.07), Vector3(0.4, -0.6, 0.2), Vector3(0, -0.4, 0), 0.018, 0.17],
				[Vector3(-0.055, 1.79, 0.07), Vector3(-0.4, -0.6, 0.2), Vector3(0, -0.4, 0), 0.018, 0.17],
			]
		"Tranças":
			return [
				[Vector3(-0.075, 1.77, -0.03), Vector3(-0.45, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(-0.075, 1.77, -0.075), Vector3(-0.45, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(-0.045, 1.782, -0.03), Vector3(-0.27, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(-0.045, 1.782, -0.075), Vector3(-0.27, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(-0.015, 1.794, -0.03), Vector3(-0.09, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(-0.015, 1.794, -0.075), Vector3(-0.09, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.015, 1.794, -0.03), Vector3(0.09, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.015, 1.794, -0.075), Vector3(0.09, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.045, 1.782, -0.03), Vector3(0.27, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.045, 1.782, -0.075), Vector3(0.27, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.075, 1.77, -0.03), Vector3(0.45, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
				[Vector3(0.075, 1.77, -0.075), Vector3(0.45, -0.1, -0.75), Vector3(0, -1, 0.1), 0.022, 0.34],
			]
		"Chama":
			return [
				[Vector3(0, 1.79, 0.03), Vector3(0.1, 1, -0.05), Vector3(-0.25, 0.2, -0.2), 0.06, 0.3],
				[Vector3(0.045, 1.78, 0), Vector3(0.4, 0.9, -0.1), Vector3(-0.4, 0.25, -0.1), 0.055, 0.25],
				[Vector3(-0.045, 1.78, 0), Vector3(-0.4, 0.9, -0.1), Vector3(0.3, 0.25, -0.2), 0.055, 0.24],
				[Vector3(0, 1.78, -0.06), Vector3(0, 0.85, -0.5), Vector3(0.2, 0.2, -0.1), 0.065, 0.28],
				[Vector3(0.05, 1.75, -0.07), Vector3(0.4, 0.4, -0.7), Vector3(-0.2, 0.4, 0), 0.05, 0.2],
				[Vector3(-0.05, 1.75, -0.07), Vector3(-0.4, 0.4, -0.7), Vector3(0.2, 0.4, 0), 0.05, 0.2],
			]
		"Topete":
			return [
				[Vector3(0.025, 1.8, 0.06), Vector3(0.1, 0.75, 0.55), Vector3(-0.05, -0.1, -0.9), 0.05, 0.2],
				[Vector3(-0.025, 1.8, 0.06), Vector3(-0.1, 0.75, 0.55), Vector3(0.05, -0.1, -0.9), 0.05, 0.19],
				[Vector3(0, 1.81, 0.02), Vector3(0, 0.5, -0.6), Vector3(0, -0.4, -0.3), 0.065, 0.18],
				[Vector3(0, 1.78, -0.07), Vector3(0, -0.1, -0.8), Vector3(0, -0.7, 0.1), 0.07, 0.15],
			]
		"Dois rabos":
			return [
				[Vector3(0.075, 1.79, -0.05), Vector3(0.85, 0.2, -0.25), Vector3(0.1, -1, 0), 0.045, 0.42],
				[Vector3(-0.075, 1.79, -0.05), Vector3(-0.85, 0.2, -0.25), Vector3(-0.1, -1, 0), 0.045, 0.42],
				[Vector3(0.03, 1.8, 0.075), Vector3(0.4, 0, 0.5), Vector3(0, -1, 0), 0.035, 0.13],
				[Vector3(-0.03, 1.8, 0.075), Vector3(-0.4, 0, 0.5), Vector3(0, -1, 0), 0.035, 0.13],
			]
	return []


static func load_saved() -> Dictionary:
	if FileAccess.file_exists("user://personagem.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://personagem.json"))
		if d is Dictionary and d.get("race", "") in RACES:
			var out: Dictionary = DEFAULTS[d["race"]].duplicate()
			for k in out:
				out[k] = posmod(int(d.get(k, out[k])), int(SIZES[k]))
			out["race"] = d["race"]
			return out
	return preset("Humano")


static func preset(race: String) -> Dictionary:
	var d: Dictionary = DEFAULTS[race].duplicate()
	d["race"] = race
	return d


static func random() -> Dictionary:
	var d := preset(RACES[randi() % RACES.size()])
	for k in SIZES:
		d[k] = randi() % int(SIZES[k])
	return d


static func save(d: Dictionary) -> void:
	var f := FileAccess.open("user://personagem.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
