extends RefCounted
# Cabelo: mechas que nascem no couro cabeludo, escorrem por ele e afinam na ponta.
# Cada mecha guarda a raiz e a maleabilidade, e o shader dobra a mecha com o vento e a inércia.

const C := Vector3(0, 1.73, -0.006)          # crânio como elipsoide, nas medidas do modelo
const R := Vector3(0.101, 0.110, 0.117)
static var cache := {}

# fileira: phi (altura, 0 = topo), a0..a1 (0 = testa, 180 = nuca), n, comprimento, largura,
# lift (quanto levanta da cabeça), droop (peso), dir (para onde penteia), curl (onda), flex (balanço)
# cabelo de quem se transformou: lâminas grossas em pé. Na segunda são mais, mais longas e mais finas na ponta
const FORMS := ["Forma 1", "Forma 2", "Forma 3"]
const STYLES := {
	"Forma 1": [
		{"phi": 108, "a0": 118, "a1": 242, "n": 7, "len": 0.11, "w": 0.040, "lift": 0.35, "droop": -0.05, "dir": Vector3(0, 0.25, -0.9), "tan": 0.0, "flex": 0.12},
		{"phi": 84, "a0": 76, "a1": 284, "n": 10, "len": 0.20, "w": 0.050, "lift": 0.75, "droop": -0.22, "dir": Vector3(0, 0.38, -0.40), "tan": 0.0, "flex": 0.12},
		{"phi": 58, "a0": 52, "a1": 308, "n": 9, "len": 0.27, "w": 0.056, "lift": 0.75, "droop": -0.22, "dir": Vector3(0, 0.55, -0.30), "tan": 0.0, "flex": 0.12},
		{"phi": 30, "a0": 0, "a1": 320, "n": 8, "len": 0.33, "w": 0.060, "lift": 0.7, "droop": -0.10, "dir": Vector3(0, 0.55, -0.25), "tan": 0.0, "flex": 0.10},
		{"phi": 46, "a0": -44, "a1": 44, "n": 5, "len": 0.27, "w": 0.050, "lift": 0.8, "droop": -0.10, "dir": Vector3(0.1, 0.75, 0.05), "tan": 0.0, "flex": 0.12},
		{"phi": 50, "a0": 26, "a1": 38, "n": 2, "len": 0.13, "w": 0.028, "lift": 0.8, "droop": 0.75, "dir": Vector3(0.45, 0, 0.5), "flex": 0.4}],
	"Forma 2": [
		{"phi": 112, "a0": 116, "a1": 244, "n": 9, "len": 0.17, "w": 0.040, "lift": 0.4, "droop": -0.12, "dir": Vector3(0, 0.4, -0.9), "tan": 0.0, "flex": 0.12},
		{"phi": 88, "a0": 74, "a1": 286, "n": 13, "len": 0.27, "w": 0.046, "lift": 0.8, "droop": -0.30, "dir": Vector3(0, 0.42, -0.45), "tan": 0.0, "flex": 0.12},
		{"phi": 62, "a0": 52, "a1": 308, "n": 12, "len": 0.36, "w": 0.052, "lift": 0.8, "droop": -0.26, "dir": Vector3(0, 0.60, -0.35), "tan": 0.0, "flex": 0.12},
		{"phi": 32, "a0": 0, "a1": 326, "n": 10, "len": 0.44, "w": 0.056, "lift": 0.65, "droop": -0.12, "dir": Vector3(0, 0.60, -0.30), "tan": 0.0, "flex": 0.10},
		{"phi": 46, "a0": -46, "a1": 46, "n": 7, "len": 0.35, "w": 0.046, "lift": 0.8, "droop": -0.14, "dir": Vector3(0.1, 0.80, 0.0), "tan": 0.0, "flex": 0.12},
		{"phi": 50, "a0": 32, "a1": 33, "n": 1, "len": 0.15, "w": 0.026, "lift": 0.8, "droop": 0.8, "dir": Vector3(0.4, 0, 0.5), "flex": 0.45}],
	"Forma 3": [
		{"phi": 106, "a0": 112, "a1": 248, "n": 9, "len": 0.40, "w": 0.042, "lift": 0.35, "droop": 0.35, "dir": Vector3(0, 0, -0.6), "tan": 0.0, "flex": 0.8},
		{"phi": 80, "a0": 76, "a1": 284, "n": 12, "len": 0.42, "w": 0.046, "lift": 0.55, "droop": 0.20, "dir": Vector3(0, 0.45, -0.7), "tan": 0.0, "flex": 0.7},
		{"phi": 52, "a0": 50, "a1": 310, "n": 11, "len": 0.38, "w": 0.050, "lift": 0.6, "droop": 0.05, "dir": Vector3(0, 0.8, -0.6), "tan": 0.0, "flex": 0.5},
		{"phi": 26, "a0": 0, "a1": 320, "n": 8, "len": 0.32, "w": 0.050, "lift": 0.6, "droop": 0.0, "dir": Vector3(0, 1.0, -0.4), "tan": 0.0, "flex": 0.4},
		{"phi": 46, "a0": -42, "a1": 42, "n": 6, "len": 0.24, "w": 0.036, "lift": 0.8, "droop": 0.30, "dir": Vector3(0.2, 0.7, 0.3), "tan": 0.0, "flex": 0.5}],
	"Curto": [
		{"phi": 108, "a0": 122, "a1": 238, "n": 11, "len": 0.062, "w": 0.018, "droop": 0.5, "flex": 0.2},
		{"phi": 82, "a0": 78, "a1": 282, "n": 17, "len": 0.1, "w": 0.021, "droop": 0.4, "flex": 0.25},
		{"phi": 56, "a0": 62, "a1": 298, "n": 16, "len": 0.125, "w": 0.023, "lift": 0.18, "droop": 0.35, "flex": 0.3},
		{"phi": 32, "a0": 50, "a1": 310, "n": 13, "len": 0.135, "w": 0.025, "lift": 0.3, "droop": 0.35, "flex": 0.35},
		{"phi": 10, "a0": 0, "a1": 320, "n": 8, "len": 0.13, "w": 0.027, "lift": 0.45, "droop": 0.35, "dir": Vector3(0.35, 0.1, 0.1), "flex": 0.4},
		{"phi": 46, "a0": -52, "a1": 52, "n": 9, "len": 0.105, "w": 0.021, "lift": 0.75, "droop": 0.7, "dir": Vector3(0.7, 0.1, 0.3), "flex": 0.5}],
	"Juba": [
		{"phi": 112, "a0": 120, "a1": 240, "n": 9, "len": 0.2, "w": 0.034, "lift": 0.25, "droop": 0.3, "dir": Vector3(0, -0.3, -0.5), "flex": 0.7},
		{"phi": 88, "a0": 84, "a1": 276, "n": 15, "len": 0.23, "w": 0.034, "lift": 0.06, "droop": 0.7, "dir": Vector3(0, -0.2, -0.45), "flex": 0.7},
		{"phi": 60, "a0": 62, "a1": 298, "n": 15, "len": 0.27, "w": 0.037, "lift": 0.12, "droop": 0.62, "dir": Vector3(0, 0, -0.6), "flex": 0.7},
		{"phi": 32, "a0": 0, "a1": 340, "n": 14, "len": 0.29, "w": 0.038, "lift": 0.26, "droop": 0.5, "dir": Vector3(0, 0, -1.2), "flex": 0.65},
		{"phi": 52, "a0": -50, "a1": 50, "n": 9, "len": 0.24, "w": 0.03, "lift": 0.55, "droop": 0.42, "dir": Vector3(0, 0.25, -1.6), "tan": 0.0, "flex": 0.6},
		{"phi": 50, "a0": -24, "a1": 8, "n": 2, "len": 0.13, "w": 0.014, "lift": 0.8, "droop": 0.9, "dir": Vector3(-0.3, 0.1, 0.4), "flex": 0.9}],
	"Ventania": [
		{"phi": 106, "a0": 125, "a1": 235, "n": 7, "len": 0.09, "w": 0.026, "droop": 0.3, "dir": Vector3(-0.6, 0, 0), "flex": 0.4},
		{"phi": 82, "a0": 78, "a1": 282, "n": 12, "len": 0.13, "w": 0.03, "lift": 0.15, "droop": 0.2, "dir": Vector3(-0.9, 0.1, -0.2), "flex": 0.5},
		{"phi": 58, "a0": 58, "a1": 302, "n": 16, "len": 0.17, "w": 0.028, "lift": 0.3, "droop": 0.28, "dir": Vector3(-1.4, 0.15, -0.2), "flex": 0.6},
		{"phi": 26, "a0": 0, "a1": 330, "n": 14, "len": 0.2, "w": 0.032, "lift": 0.4, "droop": 0.28, "dir": Vector3(-1.7, 0.2, -0.1), "tan": 0.4, "flex": 0.6},
		{"phi": 47, "a0": -50, "a1": 52, "n": 9, "len": 0.17, "w": 0.024, "lift": 0.55, "droop": 0.42, "dir": Vector3(-1.5, 0.1, 0.5), "tan": 0.3, "flex": 0.7}],
	"Moicano": [
		{"phi": 60, "a0": -12, "a1": 12, "n": 3, "len": 0.12, "w": 0.026, "lift": 1.0, "droop": 0.1, "dir": Vector3(0, 0.5, 0.2), "tan": 0.0, "flex": 0.4},
		{"phi": 40, "a0": -16, "a1": 16, "n": 3, "len": 0.17, "w": 0.03, "lift": 1.0, "droop": 0.05, "dir": Vector3(0, 0.4, -0.3), "tan": 0.0, "flex": 0.4},
		{"phi": 18, "a0": -30, "a1": 30, "n": 3, "len": 0.19, "w": 0.032, "lift": 1.0, "droop": 0.05, "dir": Vector3(0, 0.3, -0.5), "tan": 0.0, "flex": 0.4},
		{"phi": 12, "a0": 150, "a1": 210, "n": 3, "len": 0.19, "w": 0.032, "lift": 1.0, "droop": 0.08, "dir": Vector3(0, 0.2, -0.7), "tan": 0.0, "flex": 0.4},
		{"phi": 34, "a0": 162, "a1": 198, "n": 4, "len": 0.18, "w": 0.032, "lift": 1.0, "droop": 0.08, "dir": Vector3(0, 0.1, -0.7), "tan": 0.0, "flex": 0.45},
		{"phi": 58, "a0": 167, "a1": 193, "n": 4, "len": 0.16, "w": 0.03, "lift": 1.0, "droop": 0.12, "dir": Vector3(0, 0.1, -0.7), "tan": 0.0, "flex": 0.5},
		{"phi": 84, "a0": 168, "a1": 192, "n": 4, "len": 0.13, "w": 0.028, "lift": 0.8, "droop": 0.25, "flex": 0.5}],
	"Longo": [
		{"phi": 100, "a0": 105, "a1": 255, "n": 11, "len": 0.36, "w": 0.04, "lift": 0.05, "droop": 0.9, "flex": 1.0},
		{"phi": 74, "a0": 84, "a1": 276, "n": 14, "len": 0.43, "w": 0.042, "lift": 0.1, "droop": 0.85, "flex": 1.0},
		{"phi": 46, "a0": 58, "a1": 302, "n": 14, "len": 0.48, "w": 0.044, "lift": 0.18, "droop": 0.8, "flex": 0.95},
		{"phi": 14, "a0": 90, "a1": 270, "n": 7, "len": 0.5, "w": 0.044, "lift": 0.25, "droop": 0.8, "flex": 0.9},
		{"phi": 40, "a0": 40, "a1": 62, "n": 3, "len": 0.33, "w": 0.024, "lift": 0.5, "droop": 0.8, "dir": Vector3(0.95, 0, 0.05), "flex": 0.95},
		{"phi": 40, "a0": -62, "a1": -40, "n": 3, "len": 0.33, "w": 0.024, "lift": 0.5, "droop": 0.8, "dir": Vector3(-0.95, 0, 0.05), "flex": 0.95},
		{"phi": 34, "a0": 5, "a1": 24, "n": 2, "len": 0.17, "w": 0.024, "lift": 0.6, "droop": 0.8, "dir": Vector3(0.9, 0, 0.4), "flex": 0.7},
		{"phi": 34, "a0": -24, "a1": -5, "n": 2, "len": 0.17, "w": 0.024, "lift": 0.6, "droop": 0.8, "dir": Vector3(-0.9, 0, 0.4), "flex": 0.7}],
	"Franja": [
		{"phi": 104, "a0": 100, "a1": 260, "n": 10, "len": 0.12, "w": 0.032, "droop": 0.7, "flex": 0.5},
		{"phi": 76, "a0": 74, "a1": 286, "n": 14, "len": 0.17, "w": 0.036, "lift": 0.08, "droop": 0.7, "flex": 0.55},
		{"phi": 46, "a0": 56, "a1": 304, "n": 13, "len": 0.2, "w": 0.038, "lift": 0.2, "droop": 0.65, "flex": 0.55},
		{"phi": 14, "a0": 60, "a1": 300, "n": 7, "len": 0.19, "w": 0.038, "lift": 0.3, "droop": 0.55, "flex": 0.5},
		{"phi": 30, "a0": -46, "a1": 46, "n": 8, "len": 0.128, "w": 0.026, "lift": 0.5, "droop": 0.8, "dir": Vector3(0.12, 0, 0.8), "flex": 0.6},
		{"phi": 56, "a0": 58, "a1": 70, "n": 2, "len": 0.18, "w": 0.02, "lift": 0.35, "droop": 0.9, "flex": 0.8},
		{"phi": 56, "a0": -70, "a1": -58, "n": 2, "len": 0.18, "w": 0.02, "lift": 0.35, "droop": 0.9, "flex": 0.8}],
	"Ondulado": [
		{"phi": 104, "a0": 100, "a1": 260, "n": 10, "len": 0.16, "w": 0.034, "lift": 0.2, "droop": 0.6, "curl": 1.0, "flex": 0.6},
		{"phi": 78, "a0": 74, "a1": 286, "n": 13, "len": 0.2, "w": 0.036, "lift": 0.3, "droop": 0.6, "curl": 1.0, "flex": 0.65},
		{"phi": 50, "a0": 52, "a1": 308, "n": 13, "len": 0.23, "w": 0.038, "lift": 0.45, "droop": 0.55, "curl": 1.1, "flex": 0.65},
		{"phi": 18, "a0": 30, "a1": 330, "n": 8, "len": 0.22, "w": 0.038, "lift": 0.55, "droop": 0.5, "curl": 1.1, "flex": 0.6},
		{"phi": 40, "a0": -44, "a1": 44, "n": 7, "len": 0.13, "w": 0.027, "lift": 0.75, "droop": 0.7, "dir": Vector3(0.5, 0, 0.5), "curl": 0.9, "flex": 0.6}],
	"Chama": [
		{"phi": 106, "a0": 120, "a1": 240, "n": 8, "len": 0.08, "w": 0.026, "droop": 0.1, "flex": 0.3},
		{"phi": 82, "a0": 78, "a1": 282, "n": 13, "len": 0.13, "w": 0.032, "lift": 0.5, "droop": -0.3, "dir": Vector3(0, 0.7, -0.5), "tan": 0.2, "flex": 0.4},
		{"phi": 58, "a0": 50, "a1": 310, "n": 13, "len": 0.18, "w": 0.036, "lift": 0.6, "droop": -0.35, "dir": Vector3(0, 0.9, -0.35), "tan": 0.0, "curl": 0.45, "flex": 0.5},
		{"phi": 32, "a0": 0, "a1": 330, "n": 11, "len": 0.23, "w": 0.038, "lift": 0.6, "droop": -0.35, "dir": Vector3(0, 0.9, -0.25), "tan": 0.0, "curl": 0.6, "flex": 0.55},
		{"phi": 8, "a0": 0, "a1": 270, "n": 4, "len": 0.27, "w": 0.038, "lift": 0.7, "droop": -0.3, "dir": Vector3(0, 0.9, -0.2), "tan": 0.0, "curl": 0.7, "flex": 0.6},
		{"phi": 50, "a0": -44, "a1": 44, "n": 7, "len": 0.15, "w": 0.03, "lift": 0.6, "droop": -0.3, "dir": Vector3(0, 0.9, -0.3), "tan": 0.0, "curl": 0.4, "flex": 0.5}],
	"Topete": [
		{"phi": 106, "a0": 125, "a1": 235, "n": 8, "len": 0.055, "w": 0.024, "droop": 0.5, "flex": 0.1},
		{"phi": 82, "a0": 78, "a1": 282, "n": 14, "len": 0.075, "w": 0.028, "droop": 0.4, "dir": Vector3(0, 0, -0.8), "flex": 0.15},
		{"phi": 56, "a0": 62, "a1": 298, "n": 13, "len": 0.11, "w": 0.032, "lift": 0.1, "droop": 0.3, "dir": Vector3(0, 0, -0.9), "flex": 0.2},
		{"phi": 28, "a0": 60, "a1": 300, "n": 9, "len": 0.14, "w": 0.034, "lift": 0.35, "droop": 0.35, "dir": Vector3(0, 0, -1.0), "flex": 0.3},
		{"phi": 34, "a0": -42, "a1": 42, "n": 7, "len": 0.17, "w": 0.034, "lift": 0.6, "droop": 0.4, "dir": Vector3(0.15, 0.5, -1.0), "tan": 0.0, "flex": 0.3},
		{"phi": 51, "a0": -46, "a1": 46, "n": 9, "len": 0.18, "w": 0.032, "lift": 0.9, "droop": 0.45, "dir": Vector3(0.12, 0.8, -0.9), "tan": 0.0, "flex": 0.3}],
	"Relâmpago": [
		{"phi": 106, "a0": 124, "a1": 236, "n": 9, "len": 0.08, "w": 0.02, "droop": 0.4, "dir": Vector3(-0.3, 0, 0), "flex": 0.2},
		{"phi": 82, "a0": 78, "a1": 282, "n": 14, "len": 0.13, "w": 0.026, "lift": 0.18, "droop": 0.18, "dir": Vector3(-0.7, 0.1, -0.5), "zig": 1.0, "flex": 0.3},
		{"phi": 56, "a0": 60, "a1": 300, "n": 13, "len": 0.2, "w": 0.031, "lift": 0.35, "droop": 0.05, "dir": Vector3(-1.1, 0.25, -0.5), "zig": 1.3, "flex": 0.35},
		{"phi": 28, "a0": 0, "a1": 330, "n": 11, "len": 0.25, "w": 0.034, "lift": 0.45, "droop": 0.04, "dir": Vector3(-1.3, 0.35, -0.35), "tan": 0.3, "zig": 1.4, "flex": 0.35},
		{"phi": 48, "a0": -48, "a1": 50, "n": 7, "len": 0.19, "w": 0.027, "lift": 0.6, "droop": 0.4, "dir": Vector3(-1.2, 0.2, 0.5), "tan": 0.2, "zig": 1.2, "flex": 0.45}],
	"Rebelde": [
		{"phi": 110, "a0": 122, "a1": 238, "n": 10, "len": 0.12, "w": 0.024, "lift": 0.25, "droop": 0.3, "dir": Vector3(0, -0.2, -0.4), "flex": 0.35},
		{"phi": 86, "a0": 78, "a1": 282, "n": 15, "len": 0.16, "w": 0.029, "lift": 0.45, "droop": 0.22, "flex": 0.4},
		{"phi": 60, "a0": 62, "a1": 298, "n": 14, "len": 0.18, "w": 0.032, "lift": 0.6, "droop": 0.2, "flex": 0.4},
		{"phi": 34, "a0": 0, "a1": 335, "n": 12, "len": 0.18, "w": 0.033, "lift": 0.7, "droop": 0.22, "flex": 0.4},
		{"phi": 10, "a0": 20, "a1": 320, "n": 6, "len": 0.17, "w": 0.031, "lift": 0.75, "droop": 0.2, "dir": Vector3(0.1, 0, -0.3), "flex": 0.4},
		{"phi": 44, "a0": -50, "a1": 16, "n": 6, "len": 0.19, "w": 0.028, "lift": 0.65, "droop": 0.7, "dir": Vector3(-0.35, 0, 0.5), "flex": 0.55},
		{"phi": 48, "a0": 24, "a1": 52, "n": 3, "len": 0.13, "w": 0.024, "lift": 0.7, "droop": 0.5, "dir": Vector3(0.7, 0.1, 0.2), "flex": 0.5}],
	"Leão": [
		{"phi": 116, "a0": 118, "a1": 242, "n": 10, "len": 0.46, "w": 0.04, "lift": 0.18, "droop": 0.6, "dir": Vector3(0, -0.3, -0.35), "flex": 0.8},
		{"phi": 92, "a0": 88, "a1": 272, "n": 14, "len": 0.5, "w": 0.043, "lift": 0.28, "droop": 0.52, "dir": Vector3(0, 0, -0.5), "flex": 0.8},
		{"phi": 64, "a0": 66, "a1": 294, "n": 14, "len": 0.48, "w": 0.045, "lift": 0.36, "droop": 0.46, "dir": Vector3(0, 0.1, -0.7), "flex": 0.75},
		{"phi": 36, "a0": 40, "a1": 320, "n": 12, "len": 0.44, "w": 0.045, "lift": 0.42, "droop": 0.4, "dir": Vector3(0, 0.1, -1.0), "flex": 0.7},
		{"phi": 10, "a0": 100, "a1": 260, "n": 5, "len": 0.42, "w": 0.044, "lift": 0.4, "droop": 0.38, "dir": Vector3(0, 0, -1.0), "flex": 0.65},
		{"phi": 66, "a0": 62, "a1": 80, "n": 3, "len": 0.32, "w": 0.026, "lift": 0.2, "droop": 0.8, "flex": 0.8},
		{"phi": 66, "a0": -80, "a1": -62, "n": 3, "len": 0.32, "w": 0.026, "lift": 0.2, "droop": 0.8, "flex": 0.8},
		{"phi": 40, "a0": -40, "a1": 40, "n": 7, "len": 0.15, "w": 0.026, "lift": 0.6, "droop": 0.7, "dir": Vector3(0.4, 0, 0.5), "flex": 0.5}],
	"Navalhado": [
		{"phi": 34, "a0": 80, "a1": 280, "n": 9, "len": 0.17, "w": 0.031, "lift": 0.3, "droop": 0.35, "dir": Vector3(-0.8, 0, -0.3), "tan": 0.4, "flex": 0.4},
		{"phi": 14, "a0": 0, "a1": 340, "n": 8, "len": 0.2, "w": 0.033, "lift": 0.35, "droop": 0.4, "dir": Vector3(-1.1, 0, 0.1), "tan": 0.2, "flex": 0.45},
		{"phi": 40, "a0": -56, "a1": 44, "n": 9, "len": 0.23, "w": 0.028, "lift": 0.5, "droop": 0.62, "dir": Vector3(-1.1, 0, 0.35), "tan": 0.15, "flex": 0.6},
		{"phi": 56, "a0": -96, "a1": -56, "n": 5, "len": 0.19, "w": 0.027, "lift": 0.2, "droop": 0.8, "flex": 0.6}],
	"Fênix": [
		{"phi": 108, "a0": 122, "a1": 238, "n": 9, "len": 0.1, "w": 0.022, "droop": 0.4, "flex": 0.2},
		{"phi": 84, "a0": 80, "a1": 280, "n": 14, "len": 0.17, "w": 0.028, "lift": 0.1, "droop": -0.05, "dir": Vector3(0, 0.35, -1.3), "tan": 0.2, "flex": 0.3},
		{"phi": 58, "a0": 62, "a1": 298, "n": 14, "len": 0.21, "w": 0.032, "lift": 0.1, "droop": 0.04, "dir": Vector3(0, 0.15, -1.6), "tan": 0.1, "flex": 0.35},
		{"phi": 34, "a0": 20, "a1": 340, "n": 13, "len": 0.25, "w": 0.034, "lift": 0.16, "droop": 0.05, "dir": Vector3(0, 0.12, -1.7), "tan": 0.0, "flex": 0.35},
		{"phi": 50, "a0": -46, "a1": 46, "n": 9, "len": 0.27, "w": 0.031, "lift": 0.3, "droop": 0.02, "dir": Vector3(0, 0.42, -1.6), "tan": 0.0, "flex": 0.3}],
}


static func _hairline(a: float) -> float:
	# até onde vai o couro cabeludo em cada direção
	var k := absf(wrapf(a, -180.0, 180.0))
	var pts := [[0.0, 53.0], [35.0, 55.0], [58.0, 66.0], [74.0, 96.0], [92.0, 84.0], [112.0, 104.0], [140.0, 126.0], [180.0, 130.0]]
	for i in pts.size() - 1:
		if k <= pts[i + 1][0]:
			return lerpf(pts[i][1], pts[i + 1][1], smoothstep(pts[i][0], pts[i + 1][0], k))
	return 130.0


static func at(a: float, phi: float) -> Vector3:
	var ra := deg_to_rad(a)
	var rp := deg_to_rad(phi)
	return C + R * Vector3(sin(rp) * sin(ra), cos(rp), sin(rp) * cos(ra))


static func _out(p: Vector3) -> Vector3:
	return ((p - C) / (R * R)).normalized()


# caminho de uma mecha: anda pelo couro cabeludo e se solta aos poucos
static func _path(root: Vector3, d0: Vector3, row: Dictionary, length: float, n: int, ph: float) -> Array:
	var pts: Array = [root]
	var d := d0
	var step := length / n
	var p := root
	var side := d0.cross(_out(root)).normalized()
	var zig := float(row.get("zig", 0.0))
	for i in n:
		var t := float(i + 1) / n
		if zig > 0.0 and i > 0:
			d = (d + side * zig * (0.95 if (i / 2) % 2 == 0 else -0.95) * (1.0 if i % 2 == 1 else 0.15)).normalized()   # quebra em raio
		d = (d + Vector3.DOWN * float(row.get("droop", 0.3)) * (0.9 if i > 0 else 0.3) + side * sin(t * 9.0 + ph) * float(row.get("curl", 0.0)) * 0.55).normalized()
		p += d * step
		var q := (p - C) / (R * 1.05)
		if q.length() < 1.0:
			p = C + q.normalized() * R * 1.05
			d = (p - pts[-1]).normalized()
		if p.y < 1.64 and p.z < 0.01:
			# cai por cima do pescoço e das costas, nunca por dentro
			var back := lerpf(-0.1, -0.2, smoothstep(1.62, 1.42, p.y))
			if p.z > back and absf(p.x) < 0.17:
				p.z = lerpf(p.z, back, 0.4 * smoothstep(0.17, 0.11, absf(p.x)))
				d = (p - pts[-1]).normalized()
		pts.append(p)
	return pts


static func _emit(o: Dictionary, pts: Array, w: float, flex: float, rnd: float, fat := 0.42, tip := 1.6, root_k := 0.62) -> void:
	var n := pts.size() - 1
	var prof := [Vector2(-1, 0), Vector2(-0.6, 0.62), Vector2(0, 0.95), Vector2(0.6, 0.62), Vector2(1, 0), Vector2(0, -0.3)]
	var first: int = o["v"].size()
	for i in n + 1:
		var t := float(i) / n
		var tan: Vector3 = (pts[mini(i + 1, n)] - pts[maxi(i - 1, 0)]).normalized()
		var out := _out(pts[i])
		out = (out - tan * out.dot(tan))
		out = out.normalized() if out.length() > 0.05 else tan.cross(Vector3.RIGHT).normalized()
		var side := tan.cross(out).normalized()
		var k := lerpf(root_k, 1.0, smoothstep(0.0, 0.32, t)) * (1.0 - pow(t, tip * 1.5)) + 0.004
		for j in 6:
			var pr: Vector2 = prof[j]
			o["v"].append(pts[i] + side * pr.x * w * k + out * pr.y * w * fat * k)
			o["n"].append((side * pr.x * 0.8 + out * (pr.y if j < 5 else -1.0) + tan * 0.12 * t).normalized())
			o["u"].append(Vector2(t, j / 4.0 if j < 5 else 0.5))
			o["c"].append(Color(rnd, 1.0 if j == 5 else 0.0, 0, 1))
			o["r"].append_array([pts[0].x, pts[0].y, pts[0].z, flex])
	for i in n:
		for j in 6:
			var a := first + i * 6 + j
			var b := first + i * 6 + (j + 1) % 6
			o["i"].append_array([a, a + 6, b, b, a + 6, b + 6])


static func _row(o: Dictionary, row: Dictionary, rng: RandomNumberGenerator) -> void:
	var n: int = row["n"]
	for i in n:
		var a := lerpf(row["a0"], row["a1"], (i + 0.5) / n) + rng.randf_range(-3.0, 3.0)
		var phi := minf(float(row["phi"]) + rng.randf_range(-4.0, 4.0), _hairline(a) - 2.0)
		var root := at(a, phi)
		var nor := _out(root)
		var tan := (at(a, phi + 4.0) - root).normalized()
		var dir: Vector3 = row.get("dir", Vector3.ZERO)
		var d := tan * float(row.get("tan", 1.0)) + dir + Vector3(rng.randf_range(-0.09, 0.09), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.09, 0.09))
		d = d - nor * minf(d.dot(nor), 0.0) + nor * float(row.get("lift", 0.0))
		var ln := float(row["len"]) * rng.randf_range(0.84, 1.16)
		_emit(o, _path(root - nor * 0.004, d.normalized(), row, ln, 5 if ln < 0.12 else (7 if ln < 0.26 else 10), rng.randf() * TAU), float(row["w"]) * 1.3 * rng.randf_range(0.92, 1.12), float(row.get("flex", 0.5)), rng.randf())


# cabelo preso: penteado rente até o elástico
static func _pulled(o: Dictionary, tie: Vector3, rng: RandomNumberGenerator, a_min := -180.0, a_max := 180.0) -> void:
	var n := 26 if a_max - a_min > 300.0 else 14
	for i in n:
		var a := lerpf(a_min, a_max, (i + 0.5) / n)
		var from := at(a, _hairline(a) - 3.0)
		var pts: Array = []
		for s in 8:
			var q := (from.lerp(tie, s / 7.0) - C) / R
			pts.append(C + q.normalized() * R * (1.03 + 0.05 * sin(s / 7.0 * PI)))
		pts[6] = pts[6].lerp(tie, 0.35)
		pts[7] = tie
		_emit(o, pts, 0.021 * rng.randf_range(0.9, 1.15), 0.0, rng.randf(), 0.35, 5.0, 0.8)


# elástico em volta do cabelo preso
static func _band(o: Dictionary, at_p: Vector3, axis: Vector3, r: float) -> void:
	var x := axis.cross(Vector3.RIGHT).normalized()
	var y := axis.cross(x).normalized()
	for h in 2:
		var pts: Array = []
		for s in 8:
			var a := PI * h + s / 7.0 * PI * 1.25
			pts.append(at_p + axis * 0.012 + (x * cos(a) + y * sin(a)) * r)
		_emit(o, pts, 0.011, 0.0, 0.1, 0.9, 6.0, 0.9)


static func _tuft(o: Dictionary, root: Vector3, dir: Vector3, n: int, length: float, w: float, spread: float, droop: float, flex: float, rng: RandomNumberGenerator, curl := 0.0) -> void:
	for i in n:
		var d := (dir + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * spread).normalized()
		_emit(o, _path(root + d * 0.006, d, {"droop": droop, "curl": curl}, length * rng.randf_range(0.8, 1.1), 10, rng.randf() * TAU), w * 1.35 * rng.randf_range(0.9, 1.1), flex, rng.randf(), 0.6, 1.9, 0.6)


static func _fringe(o: Dictionary, rng: RandomNumberGenerator) -> void:
	_row(o, {"phi": 44, "a0": 8, "a1": 40, "n": 3, "len": 0.15, "w": 0.017, "lift": 0.7, "droop": 0.85, "dir": Vector3(0.6, 0, 0.4), "flex": 0.8}, rng)
	_row(o, {"phi": 44, "a0": -40, "a1": -8, "n": 3, "len": 0.15, "w": 0.017, "lift": 0.7, "droop": 0.85, "dir": Vector3(-0.6, 0, 0.4), "flex": 0.8}, rng)


# monta os penteados aos poucos numa linha separada, para ninguém travar o jogo ao aparecer
static var thread: Thread
static var made := {}
static var guard := Mutex.new()
static var stop_now := false


static func warm(names: Array) -> void:
	if thread:
		return
	stop_now = false
	thread = Thread.new()
	thread.start(_warm_job.bind(names), Thread.PRIORITY_LOW)


static func _warm_job(names: Array) -> void:
	for n in names:
		if stop_now:
			return
		var m := _build(n)
		guard.lock()
		made[n] = m
		guard.unlock()


static func finish() -> void:
	if thread:
		stop_now = true
		thread.wait_to_finish()
		thread = null
	made.clear()
	cache.clear()


static func mesh(style: String) -> ArrayMesh:
	if not cache.has(style):
		guard.lock()
		var ready_m = made.get(style)
		guard.unlock()
		cache[style] = ready_m if ready_m else _build(style)
	return cache[style]


static var obra := Mutex.new()
static func _build(style: String) -> ArrayMesh:
	obra.lock()
	var m := _faz(style)
	obra.unlock()
	return m


static func _faz(style: String) -> ArrayMesh:
	var o := {"v": PackedVector3Array(), "n": PackedVector3Array(), "u": PackedVector2Array(), "c": PackedColorArray(), "r": PackedFloat32Array(), "i": PackedInt32Array()}
	var rng := RandomNumberGenerator.new()
	rng.seed = style.hash()
	if STYLES.has(style):
		for row in STYLES[style]:
			_row(o, row, rng)
	match style:
		"Rabo de cavalo":
			var tie := at(180, 42) + Vector3(0, 0.008, -0.010)
			_pulled(o, tie, rng)
			_band(o, tie, Vector3(0, 0.55, -0.85).normalized(), 0.017)
			_tuft(o, tie - Vector3(0, 0.45, -0.9) * 0.012, Vector3(0, 0.45, -0.9), 13, 0.42, 0.03, 0.1, 0.62, 0.85, rng, 0.08)
			_fringe(o, rng)
		"Dois rabos":
			for s in [1.0, -1.0]:
				var tie := at(112.0 * s, 58) + Vector3(0.018 * s, 0.012, 0)
				_pulled(o, tie, rng, 4.0 if s > 0 else -176.0, 176.0 if s > 0 else -4.0)
				for i in 12:
					# risca no meio: os fios descem da risca até o elástico
					var from := at(0.0 if i < 5 else 180.0, 44.0 - i * 11.0 if i < 5 else (i - 4) * 16.0) + Vector3(0.004 * s, 0, 0)
					var pts: Array = []
					for k in 7:
						pts.append(C + ((from.lerp(tie, k / 6.0) - C) / R).normalized() * R * (1.03 + 0.05 * sin(k / 6.0 * PI)))
					_emit(o, pts, 0.02, 0.0, rng.randf(), 0.35, 5.0, 0.9)
				_tuft(o, tie, Vector3(0.9 * s, 0.3, -0.25), 10, 0.38, 0.028, 0.1, 0.66, 0.85, rng, 0.1)
			_fringe(o, rng)
		"Samurai":
			var tie := at(180, 30) + Vector3(0, 0.010, -0.006)
			_pulled(o, tie, rng)
			_tuft(o, tie, Vector3(0, 0.9, -0.55), 9, 0.24, 0.026, 0.28, 0.35, 0.6, rng, 0.05)
			for s in [1.0, -1.0]:
				_row(o, {"phi": 58, "a0": 52.0 * s, "a1": 72.0 * s, "n": 3, "len": 0.34, "w": 0.018, "lift": 0.35, "droop": 0.95, "flex": 0.85}, rng)
		"Trança de guerra":
			var tie := at(180, 62) + Vector3(0, 0.0, -0.02)
			_pulled(o, tie, rng)
			var path := _path(tie, Vector3(0, -0.2, -1.0).normalized(), {"droop": 0.7}, 0.62, 20, 0.0)
			for leg in 3:
				var pts: Array = []
				for s in path.size():
					var tw := s * 1.15 + leg * TAU / 3.0
					pts.append(path[s] + Vector3(cos(tw) * 0.022, 0, sin(tw * 2.0) * 0.010) * (1.0 - 0.45 * s / path.size()))
				_emit(o, pts, 0.021, 0.8, 0.25 + 0.25 * leg, 0.85, 5.0, 0.9)
			_fringe(o, rng)
		"Coque":
			var tie := at(180, 22) + Vector3(0, 0.03, -0.012)
			_pulled(o, tie, rng)
			for i in 9:
				# voltas do coque
				var pts: Array = []
				var a0 := TAU * i / 9.0
				for s in 9:
					var t := s / 8.0
					var a := a0 + t * 2.6
					pts.append(tie + Vector3(cos(a) * 0.043 * sin(0.35 + t * 2.4), -0.012 + t * 0.06, sin(a) * 0.043 * sin(0.35 + t * 2.4)))
				_emit(o, pts, 0.02, 0.0, rng.randf(), 0.8, 3.0, 0.8)
			# dois fiapos soltos na têmpora: o rosto fica livre
			for q in [1.0, -1.0]:
				_row(o, {"phi": 62, "a0": 50.0 * q, "a1": 66.0 * q, "n": 2, "len": 0.15, "w": 0.010, "lift": 0.35, "droop": 0.9, "dir": Vector3(0.35 * q, 0, 0.1), "flex": 0.8}, rng)
		"Tranças":
			for i in 13:
				var a := lerpf(66.0, 294.0, i / 12.0)
				for row in [[70.0, 0.34], [34.0, 0.4]]:
					if row[0] == 34.0 and i % 2 == 1:
						continue
					var root := at(a, row[0])
					var d: Vector3 = (at(a, row[0] + 4.0) - root).normalized() + _out(root) * 0.25
					var path := _path(root, d.normalized(), {"droop": 0.75}, row[1], 16, 0.0)
					# gomos da trança: duas pernas torcidas
					for leg in 2:
						var pts: Array = []
						for s in path.size():
							var tw := s * 1.35 + leg * PI
							pts.append(path[s] + Vector3(cos(tw), 0, sin(tw)) * 0.0065)
						_emit(o, pts, 0.0125, 0.9, 0.3 + 0.4 * leg, 0.9, 4.0, 0.9)
			for i in 7:
				var a := lerpf(-48.0, 48.0, i / 6.0)
				var pts: Array = []
				for s in 8:
					pts.append(C + (at(a, lerpf(_hairline(a) - 3.0, 20.0, s / 7.0)) - C) * 1.05)
				_emit(o, pts, 0.014, 0.0, 0.5, 0.7, 6.0, 0.9)
		"Cristais":
			for i in 15:
				var a := i * 137.5
				var phi := 8.0 + i * 5.2
				if absf(wrapf(a, -180, 180)) < 55.0 and phi > 42.0:
					phi = 40.0
				var root := at(a, phi)
				var d := (_out(root) + Vector3(0, 0.35, -0.55)).normalized()
				var ln := rng.randf_range(0.09, 0.2)
				_emit(o, [root - d * 0.02, root + d * ln * 0.35, root + d * ln * 0.7, root + d * ln], rng.randf_range(0.018, 0.03), 0.0, rng.randf(), 0.9, 1.2, 0.9)
	_scalp(o, style)
	var m := ArrayMesh.new()
	if o["v"].size() > 0:
		var A := []
		A.resize(Mesh.ARRAY_MAX)
		A[Mesh.ARRAY_VERTEX] = o["v"]
		A[Mesh.ARRAY_NORMAL] = o["n"]
		A[Mesh.ARRAY_TEX_UV] = o["u"]
		A[Mesh.ARRAY_COLOR] = o["c"]
		A[Mesh.ARRAY_CUSTOM0] = o["r"]
		A[Mesh.ARRAY_INDEX] = o["i"]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m


# base rente à cabeça, com a linha do cabelo desenhada
static func _scalp(o: Dictionary, style: String) -> void:
	if style in ["Careca", "Cristais"]:
		return
	var first: int = o["v"].size()
	var na := 40
	var np := 10
	for i in na + 1:
		var a := 360.0 * i / na
		var lim := _hairline(a)
		if style == "Raspado" or style == "Moicano":
			lim -= 2.0
		for j in np + 1:
			var p := at(a, lim * j / np)
			var n := _out(p)
			o["v"].append(p + n * (0.0035 if j < np else -0.002))
			o["n"].append(n)
			o["u"].append(Vector2(0.0, 0.5))
			o["c"].append(Color(0.5, 0.0, 1.0, 1))
			o["r"].append_array([p.x, p.y, p.z, 0.0])
	for i in na:
		for j in np:
			var a := first + i * (np + 1) + j
			var b := a + np + 1
			o["i"].append_array([a, b, a + 1, b, b + 1, a + 1])
