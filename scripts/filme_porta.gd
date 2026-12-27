extends RefCounted
# O final. A porta só responde ao coração dele: por isso abre, por isso ele fica, por isso ela morre junto.
# Lá fora é +Z (pátio, câmera, céu); lá dentro é -Z.
const BATE := [0.9, 1.75, 2.6, 3.45, 4.2, 4.9, 5.55, 6.15, 6.75, 7.3, 7.85, 8.4, 8.9, 9.4, 9.9, 10.35, 10.8,
	30.4, 31.5, 32.8, 36.9, 38.3, 39.9, 41.7, 43.7, 45.9, 48.4, 52.4]
var gap := 0.0
var racha: Array = []      # rachaduras que brilham com o coração dele
var pilar: Array = []     # [bloco, começou, velocidade]
var agora := 0.0
var solta: Node3D         # o puxador que sai na mão da Luma
var leaf: Array = []
var fresta: MeshInstance3D
var vao: MeshInstance3D
var luz: OmniLight3D
var po: Array = []
var bat := 0
var bk := 0.0
var once := {}
var set_n: Node3D
const PISA := [78.4, 79.9, 81.3, 82.6, 83.9, 85.2, 88.2]      # batem o pé e esperam ele responder


const VAO := 1.08            # a abertura que os braços dele aguentam: mão espalmada nas duas folhas
const KI := Color(1.0, 0.80, 0.30)
const CORTE := 11.6         # aqui entra o que a porta faz com quem está perto, e empurra o resto
const MAIS := 6.6
const CORTE2 := 15.7        # e aqui a discussão: por que só ele
const MAIS2 := 10.4
const CORTE3 := 42.9        # e aqui a queda do Tavo: quem volta por ele é quem menos se espera
const MAIS3 := 12.85


static func roteiro(main) -> Dictionary:
	var s = load("res://scripts/filme_porta.gd").new()
	var S = main.Story.CH
	var d: Dictionary = main.player.look.duplicate()
	var F := Color(1.0, 0.82, 0.36)
	var R := {
		"dono": s, "palco": true, "boca": "res://filmes/porta.json", "dura": 93.5 + MAIS + MAIS2 + MAIS3, "hora": 0.735,
		"monta": s.monta, "quadro": s.quadro,
		"sol": [Vector3(0.80, -0.46, -0.30), Color(1.0, 0.76, 0.58), 0.72],
		"nomes": {"j": [d.get("name", "Você"), F], "i": ["Ione", Color(0.80, 0.72, 1.0)], "n": ["Nox", Color(1.0, 0.55, 0.62)], "m": ["Mirel", Color(0.55, 0.90, 1.0)], "t": ["Tavo", Color(0.72, 0.92, 0.55)]},
		"berro": {"pk1": [1.7, 0.70], "pk2": [2.1, 0.72], "pna": [1.8, 0.70], "pnb": [1.8, 0.70], "pi1": [2.4, 0.80], "pj1": [1.9, 0.72]},
		"segura": {"pi1": 14.0, "pj1": 1.5},
		"texto": {"pm1": "Eu não planejei esse passo.", "pna": "Não! NÃO! Você não pode fazer isso!", "pnb": "Eu acabei de te reencontrar!", "pt1": "Nox! A gente tem que sair logo daqui!", "pk1": "Sai todo mundo! Só eu consigo segurar!", "pt2": "Que só você o quê! A gente segura junt-", "pk2": "A CHAVE SOU EU!", "pk3": "Quando eu parar... isso explode.", "pj1": "SAI AGORA DAQUI, NOX!", "pi1": "NÃO!!!"},
		"gente": {
			"j": [d, Vector3(0, 0, 3.4), 0.0, 0.4], "i": [S[0]["mlook"], Vector3(1.25, 0, 4.3), 0.25, 3.1],
			"n": [main.corte._nox_look(), Vector3(-1.5, 0, 4.7), -0.2, 1.0], "m": [S[2]["mlook"], Vector3(-2.7, 0, 5.4), -0.4, 2.0],
			"t": [S[1]["mlook"], Vector3(2.7, 0, 5.2), 0.4, 0.2], "o": [S[2]["look"], Vector3(3.7, 0, 6.1), 0.5, 1.5], "v": [S[4]["look"], Vector3(-2.6, 0, 1.3), -0.9, 0.0], "l": [S[3]["mlook"], Vector3(2.5, 0, 4.6), 0.35, 0.8]},
		"fatos": [
			[0.0, "x", "musica", "silencio"], [0.0, "x", "som", "vento", 0.8, -14.0],
			[0.0, "v", "corpo", "p/tired", 0.5, 0.0], [0.0, "v", "olha", "chao"],
			# --- o motivo: o peito dele bate, a porta responde
			[0.0, "j", "cara", "dor", 99.0], [0.0, "j", "olha", Vector3(0, 1.7, 0)], [0.0, "i", "olha", "j"], [0.0, "n", "olha", "j"], [0.0, "t", "olha", Vector3(0, 2, 0)], [0.0, "m", "olha", Vector3(0, 2, 0)], [0.0, "o", "cara", "arco", 99.0], [0.0, "o", "cabeca", Vector3(0.35, 0, 0.15)],
			[3.3, "j", "corpo", "p/hurt_gut", 0.55, 0.5], [4.2, "j", "pisca"], [4.9, "j", "cara", "engole", 5.0], [5.55, "j", "cara", "dor", 9.0],
			[8.35, "i", "cara", "seca", 99.0], [8.6, "i", "olha", "j"], [9.05, "i", "olha", Vector3(0, 1.8, 0)], [9.15, "i", "pisca"], [9.4, "i", "cara", "entende", 7.0], [9.9, "i", "olha", "j"],
			[10.9, "x", "som", "porta_abre", 0.8, 5.0],
			[11.1, "i", "corpo", "p/vendaval", 1.0, 0.2], [11.1, "n", "corpo", "p/vendaval", 1.1, 0.2], [11.15, "m", "corpo", "p/vendaval", 0.9, 0.2], [11.2, "t", "corpo", "p/vendaval", 1.05, 0.2], [11.3, "o", "corpo", "p/vendaval", 0.95, 0.2], [11.2, "v", "corpo", "p/vendaval", 1.0, 0.2], [11.1, "l", "corpo", "p/vendaval", 1.1, 0.2], [0.0, "l", "olha", "j"],
			[11.2, "i", "vai", Vector3(1.10, 0, 3.5), 2.0], [11.2, "n", "vai", Vector3(-1.45, 0, 3.0), 7.4], [11.2, "m", "vai", Vector3(-2.5, 0, 3.7), 7.4], [11.2, "t", "vai", Vector3(2.45, 0, 3.7), 7.4], [11.2, "o", "vai", Vector3(3.3, 0, 4.4), 7.4], [11.2, "v", "vai", Vector3(-4.3, 0, 0.9), 1.5],
			[11.7, "j", "corpo", "Jog_Fwd_Loop", 1.7, 0.12], [11.7, "j", "cara", "forca", 12.0], [11.75, "j", "vai", Vector3(0, 0, -0.42), 0.95], [11.8, "x", "som", "whoosh", 0.8, 0.0],
			[12.65, "j", "corpo", "p/segura", 1.0, 0.12], [12.7, "x", "som", "heavy", 0.6, 3.0], [12.7, "x", "som", "block", 0.6, 0.0],
			[12.7, "j", "olha", Vector3(0, 1.5, -6)],
			[30.3, "j", "fala", "pjg", -2.0], [36.9, "n", "fala", "pn2", 0.0], [44.3, "j", "fala", "pjb", 0.0], [69.7, "i", "fala", "pir", 0.0],
			# --- o desenho entra quando a força é maior que a pessoa
			[11.7, "x", "raios", 0.55], [12.7, "x", "tinta"], [12.75, "x", "raios", 0.0], [12.7, "j", "aura", KI, 0.55], [31.6, "j", "aura", KI, 0.25], [33.1, "j", "aura", KI, 0.75], [34.1, "x", "raios", 0.40], [35.6, "x", "raios", 0.0], [42.9, "j", "aura", KI, 0.40], [54.3, "j", "aura", KI, 0.0],
			# --- quem fala
			[15.8, "m", "poe", Vector3(-1.75, 0, 3.0), 0.0], [15.8, "m", "corpo", "g/calm", 1.0, 0.0], [15.8, "m", "cara", "medo", 99.0], [15.8, "m", "olha", "j"], [16.5, "m", "pisca"], [15.95, "m", "fala", "pm1", 2.0], [17.6, "m", "cara", "desespero", 4.0],
			# Oskar acordado, e calado
			[18.6, "o", "cara", "morto", 99.0], [18.7, "o", "cabeca", Vector3(0.1, 0, 0)], [18.6, "o", "corpo", "g/calm", 1.0, 0.0], [18.7, "o", "olha", "j"], [19.25, "o", "cara", "susto", 16.0], [19.9, "o", "cara", "medo", 3.0], [19.25, "o", "cabeca", Vector3(0, 0, 0)],
			# --- a Nox
			[20.6, "n", "poe", Vector3(-1.3, 0, 4.3), 0.28], [20.6, "n", "corpo", "Sprint_Loop", 1.0, 0.0], [20.6, "n", "cara", "desespero", 99.0], [20.6, "n", "vai", Vector3(-0.20, 0, 0.09), 1.0], [21.5, "n", "vira", 0.0, 0.15],
			[21.6, "n", "corpo", "p/gruda", 1.0, 0.12], [21.6, "x", "som", "tapa", 0.6, -4.0], [21.6, "x", "som", "pano", 0.8, 0.0],
			[21.65, "j", "cara", "medo", 14.0], [22.0, "n", "pele", "tears", 0.0, 1.0, 2.5], [21.6, "n", "fala", "pna", 3.0], [25.05, "n", "cara", "chora", 5.0], [25.12, "n", "fala", "pnb", 3.0], [25.0, "n", "cabeca", Vector3(-0.10, 0, 0)], [22.3, "j", "olha", ""], [23.0, "j", "cara", "aperta", 5.0], [25.2, "j", "cara", "dor", 3.0],
			# --- o Tavo
			[27.2, "t", "poe", Vector3(1.7, 0, 3.0), 0.5], [27.2, "t", "corpo", "Jog_Fwd_Loop", 1.2, 0.0], [27.2, "t", "vai", Vector3(0.62, 0, 0.95), 0.75], [27.95, "t", "corpo", "p/calm", 0.8, 0.2], [27.2, "t", "olha", "n"], [27.2, "t", "cara", "desespero", 99.0], [27.5, "t", "fala", "pt1", 2.0], [27.2, "t", "pele", "tears", 0.0, 0.6, 3.0],
			# --- o coração falha
			[30.2, "j", "cara", "dor", 99.0], [31.45, "j", "cara", "aperta", 12.0], [31.6, "x", "som", "tosse", 1.0, 3.0], [31.65, "j", "cabeca", Vector3(0.28, 0, 0)], [31.62, "j", "pele", "blood", 0.0, 0.7, 0.5], [32.3, "x", "som", "tosse2", 1.0, 2.0], [32.35, "j", "cabeca", Vector3(0.34, 0, 0.05)], [32.4, "j", "pele", "blood", 0.7, 1.0, 0.8], [33.1, "j", "cara", "forca", 5.0], [33.1, "j", "cabeca", Vector3(0.05, 0, 0)],
			[33.85, "j", "vira", 0.62, 0.35], [33.85, "j", "olha", Vector3(-1.5, 1.45, 0.9)], [33.9, "j", "cabeca", Vector3(0.0, 0.45, 0)], [34.0, "j", "cara", "raiva", 14.0], [34.15, "j", "fala", "pj1", 4.0], [35.9, "j", "cara", "desespero", 3.0], [35.6, "j", "pele", "tears", 0.0, 0.8, 1.6],
			# --- as mãos se soltam
			[36.5, "n", "cara", "chora", 8.0], [37.6, "n", "cara", "desespero", 9.0], [37.6, "n", "olha", "j"], [38.4, "n", "cara", "chora", 4.0], [36.7, "n", "corpo", "p/back", 0.8, 0.3], [36.7, "n", "vai", Vector3(0.34, 0, 0.56), 2.3, true], [36.7, "t", "corpo", "p/back", 0.8, 0.3], [36.7, "t", "vai", Vector3(0.95, 0, 1.75), 2.3, true], [37.0, "j", "vira", 0.2, 0.8], [36.9, "j", "cabeca", Vector3(0, 0.2, 0)],
			# --- câmera lenta: eles saem, ela olha para trás
			[39.0, "m", "poe", Vector3(3.1, 0, 4.9), PI], [39.0, "o", "poe", Vector3(2.0, 0, 5.6), PI], [39.0, "t", "poe", Vector3(-0.75, 0, 0.55), PI], [39.0, "n", "poe", Vector3(-0.15, 0, 4.0), PI - 0.1], [39.0, "i", "poe", Vector3(0.95, 0, 3.2), PI], [39.0, "v", "poe", Vector3(-1.9, 0, 5.2), PI], [39.0, "l", "poe", Vector3(1.55, 0, 3.75), PI],
			[39.0, "m", "corpo", "Jog_Fwd_Loop", 0.36, 0.0], [39.0, "o", "corpo", "Jog_Fwd_Loop", 0.33, 0.0], [39.0, "t", "corpo", "Jog_Fwd_Loop", 0.33, 0.0], [39.0, "t", "vai", Vector3(-0.75, 0, 1.6), 3.9], [39.0, "l", "corpo", "Jog_Fwd_Loop", 0.30, 0.0], [39.0, "l", "vai", Vector3(1.6, 0, 5.95), 4.6, true], [39.0, "l", "olha", ""], [39.0, "l", "cara", "chora", 99.0], [39.0, "l", "pele", "tears", 0.8, 0.9, 1.0], [39.0, "n", "corpo", "Jog_Fwd_Loop", 0.34, 0.0], [39.0, "i", "corpo", "Jog_Fwd_Loop", 0.30, 0.0], [39.0, "v", "corpo", "Jog_Fwd_Loop", 0.34, 0.0],
			[39.0, "m", "vai", Vector3(4.1, 0, 9.2), 5.0], [39.0, "o", "vai", Vector3(2.9, 0, 9.8), 5.0], [39.0, "t", "cara", "medo", 99.0], [39.0, "n", "vai", Vector3(-0.6, 0, 8.0), 5.0], [39.0, "i", "vai", Vector3(1.0, 0, 5.4), 5.0], 
			[39.0, "v", "vai", Vector3(-1.95, 0, 7.6), 5.0], [39.0, "v", "olha", ""], [39.0, "v", "cara", "seca", 99.0], [39.0, "n", "olha", ""], [39.0, "n", "cara", "chora", 99.0], [39.0, "t", "olha", ""], [39.0, "m", "olha", ""], [39.0, "m", "cara", "chora", 99.0], [39.0, "o", "olha", ""], [39.0, "i", "olha", ""], [39.0, "i", "cara", "desespero", 99.0], 
			
			[44.0, "m", "vai", Vector3(5.2, 0, 17.0), 7.0], [44.0, "o", "vai", Vector3(4.0, 0, 17.0), 7.0], [44.0, "t", "vai", Vector3(-2.0, 0, 16.0), 7.0], [44.0, "n", "vai", Vector3(-1.2, 0, 15.5), 7.0], [44.0, "v", "vai", Vector3(-2.55, 0, 16.0), 7.0], [48.9, "l", "some"], [51.5, "n", "some"], [51.5, "t", "some"], [51.5, "m", "some"], [51.5, "o", "some"], [51.5, "v", "some"],
			# --- ele sorri na brecha
			[42.9, "j", "corpo", "p/segura", 0.35, 0.3], [42.9, "j", "poe", Vector3(0.0, 0, -0.86), PI], [42.9, "j", "olha", "i"], [42.9, "j", "cabeca", Vector3(0.04, 0.12, 0.05)], [42.9, "j", "cara", "dor", 99.0], [43.0, "x", "musica", "ninar"], [44.4, "j", "pisca"], [44.7, "j", "cara", "adeus", 2.2],
			[48.55, "x", "som", "porta_fecha", 0.9, 3.0],
			# --- ela
			[49.0, "i", "poe", Vector3(0.9, 0, 5.4), PI], [49.0, "i", "corpo", "g/calm", 0.6, 0.0], [49.0, "i", "olha", ""], [49.0, "i", "cabeca", Vector3.ZERO], [49.0, "i", "cara", "medo", 99.0], [49.0, "i", "pele", "tears", 0.0, 0.5, 2.6], [50.3, "i", "cara", "desespero", 2.5], [51.0, "i", "cabeca", Vector3(0.20, 0, 0)], [51.1, "i", "cara", "aperta", 3.0],
			# --- a última batida
			[52.6, "x", "musica", "silencio"], [54.2, "x", "clarao", 1.0],
			[54.2, "x", "som", "boom", 0.55, 6.0], [54.25, "x", "som", "trovao", 0.7, 3.0], [54.9, "x", "som", "an_zumbido", 1.0, -2.0], [59.6, "x", "som", "an_zumbido", 0.98, -12.0], [58.0, "x", "som", "vento", 0.7, -14.0],
			# --- sentado contra a parede
			[54.4, "j", "poe", Vector3(3.05, 0, 0.42), PI], [54.4, "j", "corpo", "p/caido", 1.0, 0.0], [54.4, "j", "olha", ""], [54.4, "j", "cara", "morto", 99.0], [54.4, "j", "cabeca", Vector3.ZERO], [54.4, "j", "pele", "tears", 0.0, 0.0, 0.1], [54.4, "j", "efeito", {"vida": 0.0}],
			[54.4, "n", "some"], [54.4, "t", "some"], [54.4, "m", "some"], [54.4, "o", "some"], [54.4, "v", "some"], [54.4, "i", "some"], [54.4, "l", "some"],
			[59.3, "i", "poe", Vector3(0.4, 0, 5.8), -0.45], [59.3, "i", "corpo", "Walk_Loop", 0.7, 0.0], [59.3, "i", "vai", Vector3(1.75, 0, 2.1), 3.2, true], [59.3, "i", "olha", "j"], [59.3, "i", "cara", "medo", 99.0], [62.3, "i", "corpo", "g/calm", 0.6, 0.6],
			# --- no colo
			[65.4, "i", "poe", Vector3(2.35, 0, 1.75), PI], [65.4, "i", "corpo", "p/colo", 0.55, 0.0], [65.4, "i", "cara", "medo", 99.0], [65.4, "i", "cabeca", Vector3.ZERO], [65.4, "i", "olha", "j"], [65.4, "i", "pele", "tears", 0.5, 1.0, 4.0],
			[65.4, "j", "poe", Vector3(3.22, 0, 2.08), -PI * 0.5], [65.4, "j", "corpo", "p/no_colo", 1.0, 0.0], [67.5, "i", "cara", "desespero", 1.6], [69.6, "i", "cara", "chora", 2.0],
			[71.4, "i", "corpo", "p/colo_grito", 1.0, 0.3], [71.6, "i", "cara", "aperta", 6.0], [72.2, "i", "olha", ""], [72.25, "i", "cara", "urro", 16.0], [72.15, "i", "fala", "pi1", 4.0], [75.0, "i", "fala", "pic", 1.0], [78.9, "i", "fala", "pic", -5.0], [83.0, "i", "fala", "pic", -12.0], [74.7, "i", "cara", "chora", 3.0], [75.6, "i", "corpo", "p/colo", 1.0, 0.6],
			[74.4, "x", "musica", "ninar"],
			[73.25, "n", "poe", Vector3(-1.08, 0, 14.2), 0.0], [73.25, "n", "corpo", "Jog_Fwd_Loop", 0.8, 0.0], [73.3, "n", "vai", Vector3(-1.2, 0, 7.0), 3.6, true], [76.55, "n", "corpo", "g/a_triste", 0.8, 0.5], [76.40, "n", "vira", 0.5 - PI * 0.4, 0.7], [73.25, "l", "poe", Vector3(-0.18, 0, 14.6), 0.0], [73.25, "l", "corpo", "Walk_Loop", 0.85, 0.0], [73.5, "l", "vai", Vector3(-0.2, 0, 8.2), 4.4, true], [77.55, "l", "corpo", "g/a_triste", 0.7, 0.5], [77.40, "l", "vira", -0.35, 0.7], [73.25, "t", "poe", Vector3(-1.98, 0, 14.2), 0.0], [73.25, "t", "corpo", "Walk_Loop", 0.72, 0.0], [74.2, "t", "vai", Vector3(-2.2, 0, 7.8), 4.4, true], [78.25, "t", "corpo", "p/tired", 0.4, 0.5], [78.10, "t", "vira", -0.5, 0.7], [73.25, "m", "poe", Vector3(-3.24, 0, 14.2), 0.0], [73.25, "m", "corpo", "Walk_Loop", 0.85, 0.0], [74.9, "m", "vai", Vector3(-3.6, 0, 7.1), 4.4, true], [78.95, "m", "corpo", "g/a_triste", 0.7, 0.5], [78.80, "m", "vira", -0.7, 0.7], [73.25, "o", "poe", Vector3(1.71, 0, 15.4), 0.0], [73.25, "o", "corpo", "Walk_Loop", 0.85, 0.0], [75.2, "o", "vai", Vector3(1.9, 0, 9.0), 4.4, true], [79.25, "o", "corpo", "p/calm", 0.4, 0.5], [79.10, "o", "vira", -0.1, 0.7], [73.25, "v", "poe", Vector3(-2.61, 0, 14.7), 0.0], [73.25, "v", "corpo", "Walk_Loop", 0.75, 0.0], [74.2, "v", "vai", Vector3(-2.9, 0, 8.3), 4.4, true], [78.25, "v", "corpo", "g/calm", 0.5, 0.5], [78.10, "v", "vira", -0.6, 0.7], [73.25, "n", "cara", "chora", 99.0],
		],
		"planos": [
			# aberto e parado: eles são pequenos, a porta é enorme
			{"t": 0.0, "cam": Vector3(-3.9, 0.75, 10.8), "cam2": Vector3(-3.2, 0.85, 9.6), "alvo": "", "fora": Vector3(0.2, 2.5, 0), "fov": 40.0, "foco": "j", "abre": 0.5, "expo": 0.95},
			# o peito dele
			{"t": 3.4, "de": "j", "cam": Vector3(-0.75, -0.10, -1.05), "cam2": Vector3(-0.58, -0.04, -0.86), "alvo": "j", "fora": Vector3(0, -0.10, 0), "fov": 36.0, "rebate": 0.34},
			# a fresta responde
			{"t": 6.1, "cam": Vector3(0.75, 1.05, 2.1), "cam2": Vector3(0.45, 1.25, 1.35), "alvo": "", "fora": Vector3(0, 1.75, 0), "fov": 42.0, "abre": 0.4},
			# a Ione entende antes de todo mundo
			{"t": 8.35, "de": "i", "cam": Vector3(-0.42, 0.02, -0.92), "cam2": Vector3(-0.34, 0.02, -0.74), "alvo": "i", "fora": Vector3(0, -0.03, 0), "fov": 33.0, "rebate": 0.34},
			# ela abre sozinha
			{"t": 10.6, "cam": Vector3(1.4, 1.0, 7.8), "cam2": Vector3(0.9, 1.1, 6.6), "alvo": "", "fora": Vector3(0, 1.9, 0), "fov": 46.0, "abre": 0.35, "torta": 0.05, "mao": 0.006},
			# de dentro da porta: o esforço
			{"t": 13.2, "cam": Vector3(0.40, 1.05, -2.6), "cam2": Vector3(0.22, 1.25, -2.0), "alvo": "j", "fora": Vector3(0, -0.12, 0), "fov": 40.0, "mao": 0.005, "rebate": 0.34, "cor": 0.80},
			{"t": 15.8, "de": "m", "cam": Vector3(0.50, 0.0, -0.95), "cam2": Vector3(0.42, 0.0, -0.82), "alvo": "m", "fora": Vector3(0, -0.04, 0), "fov": 36.0, "mao": 0.003, "rebate": 0.34},
			{"t": 18.65, "de": "o", "cam": Vector3(-0.35, 0.0, -0.80), "alvo": "o", "fora": Vector3(0, -0.02, 0), "fov": 32.0, "mao": 0.002, "rebate": 0.05, "expo": 0.74},
			# corre com ela
			{"t": 20.6, "de": "n", "cam": Vector3(-2.3, -0.35, 0.5), "cam2": Vector3(-1.5, -0.10, 1.15), "alvo": "n", "fora": Vector3(0.25, -0.30, -0.35), "fov": 46.0, "mao": 0.010, "abre": 0.6},
			# grudada: o rosto dela e o dele no mesmo quadro
			{"t": 21.85, "de": "j", "cam": Vector3(-0.95, 0.10, -1.15), "cam2": Vector3(-0.78, 0.08, -0.98), "alvo": "j", "fora": Vector3(-0.10, -0.06, 0.12), "foco": "n", "fov": 38.0, "mao": 0.003, "abre": 0.55, "rebate": 0.34},
			# só ela: o rosto apertado nas costas dele
			{"t": 25.0, "de": "n", "cam": Vector3(-0.86, 0.06, -0.16), "cam2": Vector3(-0.70, 0.05, -0.18), "alvo": "n", "fora": Vector3(0.0, -0.02, -0.05), "fov": 38.0, "mao": 0.006, "rebate": 0.0, "frio": 0.05, "expo": 0.66},
			{"t": 27.2, "de": "t", "cam": Vector3(-0.95, 0.02, -0.95), "cam2": Vector3(-0.75, 0.02, -0.85), "alvo": "t", "fora": Vector3(-0.08, -0.06, 0), "fov": 40.0, "mao": 0.006, "rebate": 0.34},
			# o coração falha
			{"t": 30.2, "de": "j", "cam": Vector3(0.22, -0.02, -0.80), "cam2": Vector3(0.15, 0.0, -0.62), "alvo": "j", "fora": Vector3(0, -0.02, 0), "fov": 34.0, "mao": 0.002, "rebate": 0.34, "cor": 0.72},
			# por cima do ombro: a raiva é o jeito dele de salvar ela
			{"t": 33.8, "de": "j", "cam": Vector3(-0.95, 0.03, 0.50), "cam2": Vector3(-0.68, 0.03, 0.36), "alvo": "j", "fora": Vector3(-0.02, -0.03, 0), "fov": 36.0, "mao": 0.007, "rebate": 0.04, "frio": 0.1, "expo": 0.74, "cor": 0.80},
			# as mãos
			{"t": 36.6, "cam": Vector3(-1.5, 1.30, 1.7), "cam2": Vector3(-1.2, 1.35, 2.3), "alvo": "n", "fora": Vector3(0.0, -0.12, -0.25), "fov": 40.0, "mao": 0.004, "rebate": 0.34},
			{"t": 37.6, "de": "n", "cam": Vector3(0.28, 0.0, -0.50), "cam2": Vector3(0.33, 0.0, -0.62), "alvo": "n", "fora": Vector3(0, -0.03, 0), "fov": 40.0, "mao": 0.004, "abre": 0.8, "rebate": 0.2, "expo": 0.80},
			# câmera lenta
			{"t": 39.0, "cam": Vector3(0.35, 1.05, 9.6), "cam2": Vector3(0.55, 1.30, 8.4), "alvo": "i", "fora": Vector3(-0.15, -0.15, 0), "fov": 34.0, "abre": 0.9, "rebate": 0.34},
			# a brecha
			{"t": 42.9, "cam": Vector3(0.22, 1.62, 4.2), "cam2": Vector3(0.0, 1.74, 1.7), "alvo": "j", "fora": Vector3(0, -0.06, 0), "fov": 24.0, "fov2": 9.5, "abre": 0.8, "rebate": 0.30, "cor": 0.95, "contraste": 0.9},
			{"t": 49.0, "de": "i", "cam": Vector3(0.36, 0.0, 1.05), "cam2": Vector3(0.26, 0.0, 0.76), "alvo": "i", "fora": Vector3(0, -0.02, 0), "fov": 32.0, "rebate": 0.34, "cor": 0.8},
			# a porta fechada, e mais nada
			{"t": 51.7, "cam": Vector3(0.0, 1.2, 9.8), "alvo": "", "fora": Vector3(0, 2.2, 0), "fov": 40.0, "abre": 0.3, "mao": 0.0, "cor": 0.6},
			# a poeira baixa e ele está lá
			{"t": 54.9, "cam": Vector3(-0.6, 0.55, 6.6), "cam2": Vector3(1.9, 0.75, 3.6), "alvo": "", "fora": Vector3(2.7, 0.85, 0.4), "fov": 38.0, "abre": 0.5, "cor": 0.40},
			{"t": 62.4, "de": "j", "cam": Vector3(-0.42, -0.16, 0.95), "cam2": Vector3(-0.32, -0.14, 0.76), "alvo": "j", "fora": Vector3(0, -0.03, 0), "fov": 32.0, "cor": 0.38, "rebate": 0.34},
			# no colo
			{"t": 65.4, "cam": Vector3(1.2, 1.55, 4.3), "cam2": Vector3(1.5, 1.35, 3.9), "alvo": "", "fora": Vector3(2.65, 0.50, 1.9), "fov": 28.0, "cor": 0.38, "abre": 0.7},
			{"t": 69.2, "de": "i", "cam": Vector3(0.30, -0.30, 0.80), "cam2": Vector3(0.16, -0.04, 0.66), "alvo": "i", "fora": Vector3(0, -0.02, 0), "fov": 36.0, "cor": 0.38, "rebate": 0.34},
			# o que sobrou dele sobe, e a câmera vai junto
			{"t": 73.4, "cam": Vector3(-0.9, 0.95, 12.6), "cam2": Vector3(-0.6, 15.0, 17.0), "alvo": "", "fora": Vector3(1.3, 1.1, 1.9), "alvo2": "", "fora2": Vector3(2.0, 21.0, -40.0), "vira": [7.0, 16.0], "fov": 40.0, "fov2": 50.0, "abre": 0.1, "cor": 0.42, "cor2": 1.18, "expo": 0.98, "mao": 0.0008},
		],
	}
	return _empurra(R)



static func _empurra(R: Dictionary) -> Dictionary:
	for e in R["fatos"]:
		if e[0] >= CORTE:
			e[0] += MAIS + (MAIS2 if e[0] >= CORTE2 else 0.0) + (MAIS3 if e[0] >= CORTE3 else 0.0)
	for p in R["planos"]:
		if p["t"] >= CORTE:
			p["t"] += MAIS + (MAIS2 if p["t"] >= CORTE2 else 0.0) + (MAIS3 if p["t"] >= CORTE3 else 0.0)
	# a porta engole o que alcança. A mais leve vai primeiro; a mais forte tenta, e não basta
	R["fatos"] += [
		[11.7, "x", "som", "pedrao", 0.8, 3.0], [12.75, "x", "som", "splat", 0.5, 0.0], [12.8, "x", "som", "an_impacto", 0.7, 0.0], [11.6, "m", "cara", "medo", 6.0], [11.6, "t", "cara", "medo", 6.0], [11.6, "n", "cara", "medo", 6.0], [12.9, "j", "cara", "medo", 9.0],
		[13.2, "i", "cara", "medo", 14.0], [13.3, "x", "som", "pano", 0.7, 2.0], [13.3, "i", "vai", Vector3(0.55, 0, 1.5), 0.85, false], [13.2, "i", "vira", PI, 0.05], [13.25, "i", "corpo", "Sprint_Loop", 1.1, 0.05], [13.25, "i", "olha", ""], [14.0, "i", "corpo", "p/bandeira", 1.3, 0.22], [14.15, "i", "vai", Vector3(0.22, 0.36, -0.62), 0.75, true], [14.0, "i", "cara", "desespero", 14.0], [14.0, "i", "olha", "l"], [14.05, "x", "som", "voz_dor2", 1.5, -4.0],
		[13.3, "l", "corpo", "Sprint_Loop", 1.15, 0.12], [13.3, "l", "cara", "forca", 20.0], [13.3, "l", "olha", "i"], [13.3, "l", "vira", 0.30, 0.2], [13.35, "l", "vai", Vector3(0.96, 0, 0.20), 1.5], [14.85, "l", "corpo", "p/segura", 1.3, 0.1], [14.85, "x", "som", "tapa", 0.7, 2.0], [14.9, "x", "som", "block", 0.6, 1.0],
		[16.0, "l", "cara", "dor", 5.0], [16.1, "x", "som", "crack", 1.2, -2.0], [16.5, "x", "som", "crack", 1.0, 0.0],
		[16.9, "x", "som", "crack", 0.7, 5.0], [16.9, "l", "cara", "susto", 20.0], [16.9, "i", "vai", Vector3(0.10, 0.40, -1.25), 1.3, true], [16.95, "l", "vai", Vector3(0.70, 0, -0.10), 0.5], [16.95, "x", "som", "voz_dor2", 1.55, -5.0],
		[17.2, "j", "cara", "entende", 12.0], [17.2, "j", "olha", "i"], [17.0, "j", "corpo", "g/calm", 1.0, 0.0], [17.35, "x", "som", "an_batida", 1.0, 5.0], [17.8, "j", "cara", "raiva", 7.0], [17.85, "x", "som", "an_batida", 1.05, 6.0],
		# quando é ele quem segura, a força cede e ela cai
		[19.45, "i", "corpo", "p/caido", 1.0, 0.12], [19.45, "i", "vai", Vector3(0.62, 0, 0.75), 0.28], [19.45, "x", "som", "splat", 0.8, -4.0],
		[19.8, "i", "poe", Vector3(1.60, 0, 3.4), 0.30], [19.8, "i", "corpo", "g/g_frio", 0.9, 0.0], [19.8, "i", "olha", "j"], [19.8, "i", "cara", "desespero", 99.0], [19.8, "l", "poe", Vector3(2.15, 0, 3.2), 0.45], [19.8, "l", "corpo", "p/calm", 0.8, 0.0], [19.8, "l", "olha", "j"], [19.8, "l", "cara", "medo", 99.0],
	]
	R["planos"] += [
		{"t": 11.6, "cam": Vector3(-4.9, 0.60, 3.6), "cam2": Vector3(-4.3, 0.75, 3.3), "alvo": "", "fora": Vector3(-0.9, 1.45, 1.1), "fov": 52.0, "mao": 0.012, "abre": 0.35, "torta": 0.04},
		{"t": 13.25, "de": "i", "cam": Vector3(0.42, 0.06, 1.75), "cam2": Vector3(0.30, 0.04, 1.55), "alvo": "i", "fora": Vector3(-0.10, -0.14, 0), "fov": 44.0, "mao": 0.012, "abre": 0.7, "rebate": 0.2},
		{"t": 14.75, "cam": Vector3(-1.70, 1.35, 2.35), "cam2": Vector3(-1.35, 1.40, 1.85), "alvo": "", "fora": Vector3(0.42, 1.12, -0.25), "fov": 48.0, "mao": 0.012, "abre": 0.4},
		{"t": 17.15, "de": "j", "cam": Vector3(0.45, -0.02, -0.92), "cam2": Vector3(0.32, 0.0, -0.66), "alvo": "j", "fora": Vector3(0, -0.03, 0), "fov": 34.0, "mao": 0.004, "rebate": 0.2},
		{"t": 18.2, "cam": Vector3(1.9, 1.0, 6.6), "cam2": Vector3(1.4, 1.1, 5.2), "alvo": "", "fora": Vector3(0.1, 1.5, 0), "fov": 46.0, "abre": 0.35, "torta": -0.04, "mao": 0.012},
	]
	# segura -> "só eu" -> alguém se opõe -> ele corta -> o que acontece quando ele parar
	R["fatos"] += [
		[20.15, "j", "fala", "pk1", 3.0], [20.1, "j", "cara", "raiva", 9.0], [21.6, "j", "cabeca", Vector3(0.0, 0.25, 0)],
		[23.7, "t", "poe", Vector3(1.55, 0, 2.5), 0.30], [23.7, "t", "corpo", "g/a_abre", 1.1, 0.0], [23.7, "t", "olha", "j"], [23.7, "t", "cara", "indignado", 99.0], [23.75, "t", "fala", "pt2", 2.0], [25, "t", "vai", Vector3(1.30, 0, 1.7), 0.7],
		[26.32, "j", "vira", -0.60, 0.12], [26.3, "j", "olha", "t"], [26.3, "j", "cabeca", Vector3(-0.05, -0.42, 0)], [26.3, "j", "cara", "berro", 30.0], [26.32, "j", "fala", "pk2", 5.0], [26.32, "x", "som", "an_impacto", 0.75, -6.0],
		[26.35, "t", "corpo", "p/a_recua", 0.7, 0.1], [26.5, "t", "cara", "medo", 14.0],
		[28.7, "x", "som", "an_batida", 0.95, 5.0], [28.8, "j", "cara", "dor", 3.0], [29.1, "j", "cabeca", Vector3(-0.02, -0.38, 0.06)], [29.3, "j", "fala", "pk3", 3.0], [29.8, "j", "cara", "adeus", 1.6], [30, "x", "som", "an_batida", 0.9, 4.0], [30.05, "x", "som", "crack", 0.8, 0.0],
		[31.2, "n", "poe", Vector3(-0.35, 0, 3.5), -0.16], [31.2, "n", "corpo", "g/calm", 0.7, 0.0], [31.2, "n", "olha", "j"], [31.2, "n", "cara", "medo", 99.0], [31.95, "n", "cara", "desespero", 5.0], [31.8, "x", "som", "an_batida", 0.85, 3.0], [32, "j", "vira", 0.0, 0.4], [32, "j", "cabeca", Vector3.ZERO],
	]
	R["planos"] += [
		{"t": 23.65, "de": "t", "cam": Vector3(-0.62, -0.02, -1.05), "cam2": Vector3(-0.50, 0.0, -0.90), "alvo": "t", "fora": Vector3(0, -0.06, 0), "fov": 38.0, "mao": 0.006, "rebate": 0.2},
		{"t": 26.26, "de": "j", "cam": Vector3(0.50, 0.05, 0.98), "cam2": Vector3(0.40, 0.04, 0.72), "alvo": "j", "fora": Vector3(0.02, -0.03, 0), "fov": 36.0, "mao": 0.010, "rebate": 0.05, "expo": 0.78, "cor": 0.85},
		{"t": 31.15, "de": "n", "cam": Vector3(0.40, 0.02, -0.86), "cam2": Vector3(0.28, 0.02, -0.66), "alvo": "n", "fora": Vector3(0, -0.02, 0), "fov": 33.0, "mao": 0.002, "rebate": 0.15, "expo": 0.78},
	]
	# a queda. Ele era o último da fila porque voltou para buscar a Nox
	var S := CORTE3 + MAIS + MAIS2
	var X := -0.75
	R["fatos"] += [
		[13.3, "x", "raios", 0.35], [14.6, "x", "raios", 0.0], [16.9, "x", "tinta"], [20.2, "x", "raios", 0.45], [21.9, "x", "raios", 0.0], [26.34, "x", "tinta"], [26.5, "x", "raios", 0.55], [27.7, "x", "raios", 0.0],
		[S, "t", "poe", Vector3(X, 0, 1.6), PI], [S, "t", "corpo", "Sprint_Loop", 0.85, 0.0], [S, "t", "vai", Vector3(X, 0, 2.7), 0.62], [S, "t", "olha", ""], [S, "t", "cara", "medo", 99.0],
		[S + 0.55, "x", "som", "crack", 0.7, 5.0], [S + 0.60, "t", "corpo", "p/bandeira", 0.45, 0.16], [S + 0.62, "t", "vai", Vector3(X, -0.80, 3.1), 0.26], [S + 0.70, "t", "cara", "susto", 20.0], [S + 0.88, "x", "som", "splat", 0.6, 4.0], [S + 0.88, "x", "som", "pano", 0.6, 2.0], [S + 0.9, "t", "cara", "dor", 14.0], [S + 0.9, "t", "cabeca", Vector3(0.25, 0, 0)],
		# a porta puxa ele de volta, devagar
		[S + 1.25, "t", "vai", Vector3(X, -0.80, 2.2), 1.25], [S + 1.25, "x", "som", "pano", 0.45, 4.0], [S + 1.4, "t", "cabeca", Vector3(-0.15, 0, 0)], [S + 1.4, "t", "cara", "medo", 9.0],
		# acha uma fresta na pedra: segura
		[S + 2.50, "t", "vai", Vector3(X, -0.80, 2.18), 0.05], [S + 2.50, "x", "som", "block", 0.5, 4.0], [S + 2.5, "t", "cara", "forca", 14.0], [S + 3.05, "x", "som", "crack", 1.3, 0.0], [S + 3.45, "x", "som", "crack", 0.7, 6.0], [S + 3.5, "t", "vai", Vector3(X, -0.80, 1.45), 2.2],
		# olha para a frente: só vê as costas de todo mundo. E para de lutar
		[S + 3.7, "x", "som", "an_batida", 0.8, 5.0], [S + 3.75, "t", "cara", "medo", 12.0], [S + 3.9, "t", "olha", Vector3(1.2, 1.0, 9.0)], [S + 4.55, "t", "cara", "chora", 4.0], [S + 4.4, "t", "pele", "tears", 0.2, 1.0, 1.0], [S + 4.9, "x", "som", "an_batida", 0.72, 5.0], [S + 5.15, "t", "cara", "aperta", 5.0], [S + 5.15, "t", "cabeca", Vector3(0.22, 0, 0)], [S + 5.2, "t", "olha", ""],
		# a mão
		# todo mundo corre para longe; um só corre para perto. A câmera fica no chão, atrás dos dedos do Tavo
		[S + 5.50, "v", "poe", Vector3(X + 0.95, 0, 9.6), 0.0], [S + 5.50, "v", "corpo", "p/rush", 0.95, 0.0], [S + 5.52, "v", "vai", Vector3(X + 0.02, 0, 3.05), 1.32, true], [S + 5.50, "v", "olha", "t"], [S + 5.50, "v", "cara", "forca", 99.0],
		[S + 5.70, "x", "som", "pisada", 1.0, -4.0], [S + 5.95, "x", "som", "pisada", 0.95, -1.0], [S + 6.20, "x", "som", "pisada", 0.9, 2.0], [S + 6.45, "x", "som", "pisada", 0.85, 4.0], [S + 6.55, "x", "som", "whoosh", 0.6, 0.0],
		[S + 6.86, "v", "poe", Vector3(X - 0.03, -0.10, 2.60), 0.0], [S + 6.86, "v", "corpo", "p/reverencia", 1.0, 0.0], [S + 7.25, "v", "ritmo", 0.03],
		[S + 7.03, "x", "tinta"], [S + 7.03, "x", "som", "an_impacto", 0.7, 5.0], [S + 7.03, "x", "som", "tapa", 0.5, 5.0], [S + 7.05, "t", "vai", Vector3(X, -0.80, 1.50), 0.06], [S + 7.15, "t", "cara", "susto", 20.0],
		[S + 7.80, "x", "raios", 0.35], [S + 8.55, "x", "raios", 0.0], [S + 8.45, "v", "cara", "dor", 4.0],
		[S + 8.05, "t", "olha", "v"], [S + 8.05, "t", "cabeca", Vector3(-0.30, 0, 0)], [S + 9.00, "t", "cara", "susto", 99.0], [S + 9.40, "t", "pisca"], [S + 9.50, "t", "cara", "entende", 5.0],
		# levanta. Antes de ir, o Vorath olha para quem ficou, e abaixa a cabeça
		[S + 10.00, "t", "poe", Vector3(-1.25, 0, 2.7), PI], [S + 10.00, "v", "poe", Vector3(-1.80, 0, 2.7), PI], [S + 10.00, "n", "poe", Vector3(-0.8, 0, 11.0), PI], [S + 10.00, "i", "poe", Vector3(1.0, 0, 11.0), PI], [S + 10.00, "l", "poe", Vector3(1.7, 0, 11.5), PI], [S + 10.00, "m", "poe", Vector3(3.6, 0, 12.0), PI], [S + 10.00, "o", "poe", Vector3(2.8, 0, 12.0), PI], [S + 10.00, "v", "corpo", "g/calm", 0.6, 0.0], [S + 10.00, "t", "corpo", "p/ergue", 1.0, 0.0], [S + 10.00, "t", "cabeca", Vector3(0.15, 0, 0)], [S + 10.00, "t", "olha", ""], [S + 10.00, "t", "cara", "dor", 99.0], [S + 10.00, "v", "olha", "j"], [S + 10.00, "v", "cabeca", Vector3(0, 0.75, 0)], [S + 10.00, "v", "cara", "seca", 99.0], [S + 10.60, "v", "cabeca", Vector3(0.38, 0.70, 0)], [S + 10.60, "v", "cara", "aperta", 4.0],
		[S + 10.00, "v", "ritmo", 1.0], [S + 12.25, "v", "cabeca", Vector3.ZERO], [S + 12.25, "v", "olha", ""], [S + 12.25, "v", "corpo", "Walk_Loop", 0.6, 0.3], [S + 12.25, "t", "corpo", "Walk_Loop", 0.6, 0.3], [S + 12.25, "v", "vai", Vector3(-1.80, 0, 3.9), 1.6], [S + 12.25, "t", "vai", Vector3(-1.25, 0, 3.9), 1.6],
	]
	R["planos"] += [
		{"t": S, "cam": Vector3(X + 0.55, 0.20, 5.7), "cam2": Vector3(X + 0.45, 0.20, 5.2), "alvo": "", "fora": Vector3(X + 0.05, 0.75, 1.0), "foco": "t", "fov": 34.0, "mao": 0.010, "abre": 0.5, "rebate": 0.2},
		{"t": S + 2.05, "de": "tu", "cam": Vector3(0.42, 0.16, 0.46), "cam2": Vector3(0.36, 0.14, 0.40), "alvo": "tu", "fora": Vector3(0.0, -0.02, -0.05), "fov": 34.0, "mao": 0.008, "abre": 0.8, "rebate": 0.2},
		{"t": S + 3.62, "de": "t", "cam": Vector3(0.20, 0.03, 0.98), "cam2": Vector3(0.14, 0.05, 0.74), "alvo": "t", "fora": Vector3(0, -0.02, 0), "fov": 36.0, "mao": 0.003, "abre": 0.8, "rebate": 0.34, "cor": 0.6},
		{"t": S + 5.62, "cam": Vector3(X + 0.42, -0.02, 0.95), "cam2": Vector3(X + 0.34, 0.04, 1.10), "alvo": "", "fora": Vector3(X + 0.30, 0.85, 6.0), "foco": "v", "fov": 40.0, "mao": 0.014, "abre": 0.5, "rebate": 0.30},
		{"t": S + 6.87, "cam": Vector3(X + 1.35, 1.10, 1.55), "cam2": Vector3(X + 1.22, 1.06, 1.60), "alvo": "tu", "fora": Vector3(0, 0.06, 0.04), "fov": 36.0, "mao": 0.004, "abre": 0.6, "rebate": 0.3},
		{"t": S + 7.75, "de": "v", "cam": Vector3(0.16, -0.80, -0.62), "cam2": Vector3(0.12, -0.66, -0.52), "alvo": "v", "fora": Vector3(0, 0.0, 0), "fov": 40.0, "mao": 0.006, "abre": 0.6, "rebate": 0.34},
		{"t": S + 8.95, "de": "t", "cam": Vector3(-0.68, 0.05, 0.30), "cam2": Vector3(-0.60, 0.07, 0.28), "alvo": "t", "fora": Vector3(0, 0, 0), "fov": 34.0, "mao": 0.003, "rebate": 0.34},
		{"t": S + 10.00, "cam": Vector3(0.15, 1.45, 7.9), "cam2": Vector3(0.05, 1.50, 7.2), "alvo": "", "fora": Vector3(-0.85, 1.32, 1.6), "foco": "v", "fov": 34.0, "mao": 0.003, "abre": 0.4, "rebate": 0.30},
	]
	R["planos"].sort_custom(func(a, b): return a["t"] < b["t"])
	return R


func _cx(p: Node3D, at: Vector3, s: Vector3, c: Color, glow := false) -> MeshInstance3D:
	var F = p.get_meta("filme")
	var b: MeshInstance3D = F.main.corte._box(Vector3.ZERO, s, c, glow)
	b.reparent(p, false)
	b.transform = Transform3D(Basis.IDENTITY, at)
	return b


func monta(F) -> void:
	set_n = Node3D.new()
	set_n.set_meta("filme", F)
	F.add_child(set_n)
	var W := Color(0.52, 0.47, 0.50)
	# pátio em lajes, com tons diferentes
	_cx(set_n, Vector3(0, -2.0, 6), Vector3(30, 3.9, 26), Color(0.33, 0.30, 0.33))
	for x in 12:
		for z in 9:
			_cx(set_n, Vector3(-13.2 + x * 2.4, -0.05 + randf_range(-0.012, 0.0), -0.9 + z * 2.4 + (1.2 if x % 2 == 0 else 0.0)), Vector3(2.36, 0.1, 2.36), Color(0.50, 0.46, 0.48).darkened(randf() * 0.22))
	# muralha em blocos
	for sd in [-1.0, 1.0]:
		for r in 8:
			for q in 5:
				_cx(set_n, Vector3(sd * (2.75 + q * 2.05 + (0.5 if r % 2 == 0 else 0.0)), 0.5 + r * 1.0, -0.62), Vector3(2.0, 0.97, 1.25 + randf_range(-0.05, 0.05)), W.darkened(randf() * 0.22))
		_cx(set_n, Vector3(sd * 1.88, 2.4, -0.45), Vector3(0.5, 4.9, 1.2), W.darkened(0.35))
		_cx(set_n, Vector3(sd * 1.95, 2.4, -3.4), Vector3(0.4, 5.0, 5.0), Color(0.16, 0.12, 0.20))
	for r in 4:
		for q in 3:
			_cx(set_n, Vector3(-1.9 + q * 1.95 + (0.3 if r % 2 == 0 else 0.0), 5.2 + r, -0.62), Vector3(1.9, 0.97, 1.2), W.darkened(randf() * 0.22))
	_cx(set_n, Vector3(0, 4.9, -3.4), Vector3(4, 0.3, 5.0), Color(0.14, 0.11, 0.18))
	vao = _cx(set_n, Vector3(0, 2.4, -5.6), Vector3(4, 5, 0.1), Color(0.80, 0.62, 1.0), true)
	for sd in [-1.0, 1.0]:
		var n := Node3D.new()
		n.set_meta("filme", F)
		set_n.add_child(n)
		for q in [[Vector3(0, 2.4, 0), Vector3(1.75, 4.8, 0.28), Color(0.31, 0.22, 0.20)], [Vector3(0, 4.0, 0.16), Vector3(1.75, 0.20, 0.08), Color(0.58, 0.46, 0.26)], [Vector3(0, 0.8, 0.16), Vector3(1.75, 0.20, 0.08), Color(0.58, 0.46, 0.26)], [Vector3(-0.72 * sd, 1.5, 0.22), Vector3(0.09, 0.8, 0.12), Color(0.70, 0.58, 0.32)]]:
			var pc := _cx(n, q[0], q[1], q[2])
			if q[1].x < 0.1 and sd > 0.0:
				solta = pc
		for y in [0.8, 4.0]:
			for x in [-0.6, 0.0, 0.6]:
				_cx(n, Vector3(x, y, 0.22), Vector3(0.10, 0.10, 0.06), Color(0.42, 0.34, 0.20))
		# fendas finas que seguem o veio da madeira, saindo de onde a mão dele aperta
		for q in 26:
			var y0 := 1.45 + randf_range(-0.5, 0.5) * (1.0 + q * 0.10)
			var at := Vector3(sd * (-0.84 + 0.055 * q + randf_range(-0.05, 0.05)), clampf(y0, 0.3, 4.4), 0)
			for w2 in 3:
				var l2 := randf_range(0.10, 0.26)
				var a2 := PI * 0.5 + randf_range(-0.42, 0.42) if randf() < 0.8 else randf_range(-0.5, 0.5)
				var to2 := at + Vector3(cos(a2), sin(a2), 0) * l2 * (1.0 if q % 2 == 0 else -1.0)
				if absf(to2.x) < 0.86 and to2.y > 0.1 and to2.y < 4.7:
					for z2 in [-0.146, 0.146]:
						var rc := _cx(n, (at + to2) * 0.5 + Vector3(0, 0, z2), Vector3(l2 * 1.06, 0.011 - 0.002 * w2, 0.008), Color(1, 1, 1), true)
						rc.rotation.z = atan2(to2.y - at.y, to2.x - at.x)
						rc.visible = false
						racha.append([rc, q * 0.55])
				at = to2
		leaf.append(n)
	# a placa que o Barão nunca limpou
	_cx(leaf[1], Vector3(0.12, 2.35, 0.17), Vector3(0.86, 0.30, 0.04), Color(0.74, 0.68, 0.54))
	var l := Label3D.new()
	l.text = "PUXE"
	l.font_size = 110
	l.pixel_size = 0.0022
	l.modulate = Color(0.16, 0.12, 0.12)
	l.outline_size = 0
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	leaf[1].add_child(l)
	l.position = Vector3(0.12, 2.35, 0.20)
	for q in 5:
		var pb := _lasca(set_n, Vector3(-1.75, 0.32 + q * 0.56, 2.3), Vector3(0.62 - q * 0.03, 0.58, 0.62 - q * 0.03), Color(0.62, 0.57, 0.56).darkened(randf() * 0.15))
		pilar.append([pb, 11.75 + (4 - q) * 0.16, Vector3.ZERO])
	fresta = _cx(set_n, Vector3(0, 2.4, -0.38), Vector3(0.05, 4.8, 0.02), Color(0.85, 0.65, 1.0), true)
	luz = OmniLight3D.new()
	luz.add_to_group("lampada")
	luz.light_color = Color(0.78, 0.58, 1.0)
	luz.omni_range = 9.0
	luz.position = Vector3(0, 2.6, -2.6)
	set_n.add_child(luz)
	for i in 46:
		var s := randf_range(0.015, 0.06)
		var b := _lasca(set_n, Vector3(randf_range(-4, 4), randf_range(0.1, 4), randf_range(0, 9)), Vector3(s, s, s * 1.6), Color(0.45, 0.40, 0.42).darkened(randf() * 0.5))
		b.visible = false
		po.append([b, randf_range(5.0, 11.0)])


# pedra lascada: caixa com os cantos fora do lugar e faces planas
func _lasca(p: Node3D, at: Vector3, s: Vector3, c: Color) -> MeshInstance3D:
	var b := _cx(p, at, s, c)
	var v: Array = []
	for i in 8:
		v.append(Vector3((1.0 if i & 1 else -1.0) * randf_range(0.45, 1.05), (1.0 if i & 2 else -1.0) * randf_range(0.40, 1.05), (1.0 if i & 4 else -1.0) * randf_range(0.45, 1.05)) * s * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in [[0, 1, 3, 2], [5, 4, 6, 7], [4, 0, 2, 6], [1, 5, 7, 3], [2, 3, 7, 6], [4, 5, 1, 0]]:
		for tri in [[f[0], f[1], f[2]], [f[0], f[2], f[3]]]:
			var n: Vector3 = (v[tri[2]] - v[tri[0]]).cross(v[tri[1]] - v[tri[0]]).normalized()
			for q in tri:
				st.set_normal(n)
				st.set_uv(Vector2(v[q].x + v[q].z, v[q].y + v[q].z))
				st.add_vertex(v[q])
	b.mesh = st.commit()
	(b.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return b


func _vez(k: String, at: float) -> bool:
	if agora < at or once.has(k):
		return false
	once[k] = true
	return true


func quadro(F, delta: float) -> void:
	# o relógio desta função é o da cena original; os dois trechos novos seguram ele parado
	var t: float = F.t if F.t < CORTE else maxf(CORTE, F.t - MAIS)
	if t > CORTE2:
		t = maxf(CORTE2, F.t - MAIS - MAIS2)
	if t > CORTE3:
		t = maxf(CORTE3, t - MAIS3)
	agora = t
	var j = F.A["j"]
	var fx = F.main.fx
	# o coração manda em tudo
	bk = maxf(0.0, bk - delta * 2.6)
	while bat < BATE.size() and t >= BATE[bat]:
		bk = 1.0
		var perto := t > 3.3 and t < 6.1 or t > 30.0 and t < 34.0
		fx.sound("an_batida", 1.0 if bat < BATE.size() - 1 else 0.86, 4.0 if perto or bat == BATE.size() - 1 else -3.0)
		F.main.ajustes.buzz(45)
		bat += 1
	# abertura da porta
	if t < 10.9:
		gap = 0.012 + 0.05 * bk * smoothstep(3.0, 9.0, t)
	elif F.t < CORTE + MAIS and F.t > CORTE:
		# ela puxa: a folha cede um palmo e arranca de volta
		var x: float = F.t
		gap = lerpf(gap, 2.20 if x > 15.0 and x < 16.9 else 2.85, 1.0 - exp((-2.2 if x < 16.9 else -14.0) * delta))
	elif t < 12.65:
		gap = lerpf(gap, 2.7, 1.0 - exp(-4.5 * delta))
	elif t < 31.4:
		gap = lerpf(gap, VAO, 1.0 - exp(-8.0 * delta))
	elif t < 42.9:
		gap = lerpf(gap, VAO + (0.16 if t > 31.5 and t < 33.0 else 0.0), 1.0 - exp(-7.0 * delta))
	else:
		gap = lerpf(VAO, 0.0, smoothstep(43.4, 48.6, t))
	var sug := t > 10.9 and t < 48.6
	var some := t >= 54.2
	for i in 2:
		var sd := -1.0 if i == 0 else 1.0
		leaf[i].visible = not some
		leaf[i].position = Vector3(sd * (0.875 + gap * 0.5) + (sin(t * 43.0 + i) * 0.008 if sug else 0.0), 0, -0.52)
	fresta.visible = t < 10.9
	fresta.scale.x = 0.3 + 1.4 * bk
	F.main.corte._tint(fresta, Color(0.42, 0.30, 0.55).lerp(Color(1.0, 0.92, 1.0), bk))
	vao.visible = not some
	luz.light_energy = 0.0 if some else (bk * 0.7 * smoothstep(3.0, 8.0, t) if t < 10.9 else 0.26 + 0.22 * bk)
	fx.loop_sound("suga", sug)
	# o vento abre espaço para quem fala e para o coração
	var falando := false
	for k in F.st:
		falando = falando or F.st[k]["voz"].playing
	var alto: float = -17.0 if falando else (-15.0 if t > 30.0 and t < 34.0 else -26.0 if t > 42.9 else -9.0)
	fx.loops["suga"].volume_db = lerpf(fx.loops["suga"].volume_db, alto, 1.0 - exp(-6.0 * delta))
	for q in po:
		var b: MeshInstance3D = q[0]
		b.visible = sug and gap > 0.25 and b.global_position.distance_to(F.cam.global_position) > 1.4 and (t < 13.2 or absf(b.position.x) > 0.75)
		if sug:
			var v: float = q[1] * (0.3 if t > 39.0 else 1.0)
			b.position += (Vector3(0, 1.7, -2.6) - b.position).normalized() * v * delta
			b.rotation += Vector3(4, 3, 5) * delta
			if b.position.z < -1.6:
				b.position = Vector3(randf_range(-5, 5), randf_range(0.1, 4.5), randf_range(5, 11))
	# o pilar sai do chão pedaço por pedaço e vira pó na passagem
	for q in pilar:
		var b: MeshInstance3D = q[0]
		if F.t > q[1] and b.visible:
			var to := Vector3(0, 1.5, -1.6) - b.position
			q[2] = (q[2] as Vector3) + to.normalized() * 26.0 * delta
			b.position += q[2] * delta
			b.rotation += Vector3(5, 3, 4) * delta
			if b.position.z < -0.9:
				b.visible = false
				fx.flash(b.global_position, Color(0.95, 0.80, 1.0), 2.2)
				for z in 5:
					var p2 := _lasca(set_n, b.position + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), 0), Vector3.ONE * randf_range(0.05, 0.12), Color(0.55, 0.50, 0.55))
					var tw := p2.create_tween()
					tw.tween_property(p2, "position", Vector3(randf_range(-0.4, 0.4), 1.5, -4.8), 0.28)
					tw.tween_callback(p2.queue_free)
	if F.t > 11.1 and F.t < 19.3 and int(F.t * 7.0) != int((F.t - delta) * 7.0):
		# a sola raspa a pedra: ninguém fica parado de graça
		for k in ["n", "m", "t", "o", "v"]:
			fx.dust(F.A[k].global_position, 1, 0.5, Color(0.62, 0.56, 0.56, 0.45))
	# a madeira vai abrindo: mais uma rachadura a cada pouco, todas acendendo na batida
	for q in racha:
		var ab: bool = F.t > 28.6 + q[1] * 1.9 and t < 54.2
		q[0].visible = ab
		if ab:
			F.main.corte._tint(q[0], Color(0.45, 0.25, 0.60).lerp(Color(1.0, 0.95, 1.0), clampf(bk, 0.0, 1.0)))
	if _vez("abre", 10.95):
		F.tranco = 1.4
		F.branco = 0.6
		F.main.ajustes.buzz(300)
	if _vez("pega", 12.68):
		F.tranco = 1.0
	# as mãos dele nas folhas
	if t > 12.6 and t < 49.0:
		var k := smoothstep(12.6, 12.8, t)
		# palma aberta contra a quina das folhas, dedos para cima, cotovelo dobrado: é o corpo que trava a porta
		var y: float = 1.30 * j.model.scale.y
		var e := maxf(gap * 0.5, 0.13) - 0.035
		var frente := t <= CORTE3      # de costas para o pátio; na brecha ele já virou
		var zz := -0.47 if frente else -0.60
		var B0: Basis = F.global_transform.basis
		k *= 1.0 - smoothstep(48.0, 48.5, t)
		var mao := func(sd: float) -> Array:
			return [F.to_global(Vector3(sd * e, y, zz)), k, B0 * Vector3(sd * 0.28, 1.0, -0.12 if frente else 0.12), B0 * Vector3(-sd, 0.28, 0), 0.14, true]
		j.reach = {"l": mao.call(-1.0 if frente else 1.0), "r": mao.call(1.0 if frente else -1.0)}
	elif t < 12.6 and t > 3.5 and t < 11.6:
		j.reach = {"r": [j.bone_at("spine_03") + j.global_transform.basis * Vector3(0.03, -0.05, 0.145), smoothstep(3.5, 4.0, t), null, null, 1.0, true]}
	elif t >= 54.4:
		j.reach.clear()
	# a Luma no puxador
	var lu = F.A["l"]
	var ione = F.A["i"]
	if F.t > 14.75 and F.t < 19.4:
		# uma mão na Ione, a outra na porta
		var B: Basis = F.global_transform.basis
		var h: Vector3 = F.to_global(Vector3(gap * 0.5 + 0.02, 1.38, -0.46))
		var no_ar: Vector3 = ione.bone_at("hand_l").lerp(ione.bone_at("hand_r"), 0.5)
		lu.reach = {"l": [no_ar, smoothstep(14.75, 14.9, F.t), null, null, 0.7]}
		if F.t < 16.9:
			lu.reach["r"] = [h, smoothstep(14.8, 14.95, F.t), null, null, 0.8]
	if F.t > 14.7 and F.t < 19.4:
		var B2: Basis = F.global_transform.basis
		var m: Vector3 = lu.bone_at("spine_03") + B2 * Vector3(-0.46, -0.06, -0.12)
		ione.reach = {"l": [m, smoothstep(14.7, 14.9, F.t), null, null, 0.8], "r": [m + B2 * Vector3(0.03, -0.05, 0.02), smoothstep(14.7, 14.9, F.t), null, null, 0.8]}
	elif F.t < 60.0:
		ione.reach.clear()
	if F.t > 14.75 and F.t < 19.4:
		pass
	elif t > 39.0 and t < 48.9:
		# é ela quem tira a Ione de lá
		lu.reach = {"l": [F.A["i"].bone_at("lowerarm_r"), 0.9, null, null, 0.7]}
	else:
		lu.reach.clear()
	if F.t > 16.9 and solta.visible:
		solta.visible = false
		F.tranco = 1.0
	# trinta anos depois, o Vorath volta
	var vo = F.A["v"]
	var S := CORTE3 + MAIS + MAIS2
	if F.t > S + 6.80 and F.t < S + 10.00:
		vo.reach = {"r": [F.A["t"].bone_at("lowerarm_l").lerp(F.A["t"].bone_at("hand_l"), 0.8), smoothstep(S + 6.87, S + 7.03, F.t), null, null, 0.85, true]}
	elif F.t >= S + 10.00 and t < 51.5:
		vo.reach = {"l": [F.A["t"].bone_at("lowerarm_r").lerp(F.A["t"].bone_at("spine_02"), smoothstep(S + 10.95, S + 11.75, F.t)), 1.0, null, null, 0.6]}
	else:
		vo.reach.clear()
	# a Nox agarrada: os braços fecham no peito dele, depois escorregam
	var n = F.A["n"]
	if t > 21.45 and t < 39.0:
		var c: Vector3 = j.bone_at("spine_02")
		var B: Basis = F.global_transform.basis
		var k := smoothstep(21.45, 21.65, t) * (1.0 - smoothstep(37.35, 37.6, t))      # soltou: a mão cai, não fica no ar
		var slip := smoothstep(36.7, 37.5, t)
		var a := c + B * Vector3(-0.10, 0.02, -0.20)
		var b := c + B * Vector3(0.10, -0.03, -0.20)
		var hand: Vector3 = j.bone_at("lowerarm_r").lerp(j.bone_at("hand_r"), smoothstep(37.4, 38.9, t) * 1.15)
		n.reach = {"l": [a.lerp(hand + B * Vector3(0, 0.03, 0.02), slip), k, null, null, 0.42], "r": [b.lerp(hand + B * Vector3(0.07, -0.03, 0.05), slip), k, null, null, 0.42]}
	else:
		n.reach.clear()
	if t > 37.35 and t < 39.0:
		# uma mão fecha no peito, a outra cai: ela não alcança mais
		var bn: Basis = n.global_transform.basis
		var kk := smoothstep(37.35, 37.6, t)
		n.reach = {"r": [n.bone_at("spine_03") + bn * Vector3(-0.02, -0.02, 0.15), kk, null, null, 1.0, true], "l": [n.bone_at("pelvis") + bn * Vector3(0.24, -0.02, 0.02), kk, null, null, 0.5]}
	# o Tavo puxa pelo braço dela
	var ta = F.A["t"]
	if F.t > S + 5.2 and F.t < S + 10.00:
		# a mão largada, um pouco no alto, é a que o outro alcança
		ta.reach = {"l": [ta.global_position + F.global_transform.basis * Vector3(0.14, 1.56, 0.58), smoothstep(S + 5.2, S + 5.5, F.t), null, null, 0.3], "r": [ta.global_position + F.global_transform.basis * Vector3(-0.24, 0.86, 0.92), 1.0, null, null, 0.35, true]}
	elif F.t > S + 0.95 and F.t <= S + 5.2:
		# as duas mãos ficam no chão: arranham, acham a fresta e escorregam de novo
		var pr: float = smoothstep(S + 2.45, S + 2.52, F.t) * (1.0 - smoothstep(S + 3.45, S + 3.6, F.t))
		ta.reach = {"r": [ta.global_position + F.global_transform.basis * Vector3(-0.24, 0.86, 0.94), smoothstep(S + 0.95, S + 1.15, F.t), null, null, 0.35, true], "l": [ta.global_position + F.global_transform.basis * Vector3(0.18, 0.87, lerpf(0.92, 1.02, pr)), smoothstep(S + 0.95, S + 1.15, F.t), null, null, lerpf(0.35, 0.8, pr), true]}
	elif F.t >= S + 10.00 and t < 51.5:
		# sobe agarrado no braço dele; de pé, passa a mão para o ombro
		ta.reach = {"r": [vo.bone_at("lowerarm_l").lerp(vo.bone_at("upperarm_l") + Vector3(0, 0.10, 0), smoothstep(S + 10.95, S + 11.75, F.t)), 1.0, null, null, 0.6]}
	elif t > 27.4 and t < 39.0:
		ta.reach = {"l": [n.bone_at("upperarm_r").lerp(n.bone_at("lowerarm_r"), 0.5), smoothstep(27.4, 27.8, t)]}
	else:
		ta.reach.clear()
	for q in [S + 0.88, S + 2.5, S + 7.03]:
		if F.t >= q and not once.has("q%d" % int(q * 100)):
			once["q%d" % int(q * 100)] = true
			F.tranco = 0.9
			F.main.ajustes.buzz(80)
			fx.dust(ta.global_position + Vector3(0, 0.85, 0), 5, 1.2, Color(0.62, 0.56, 0.56, 0.5))
	if F.t > S + 1.25 and F.t < S + 6.95 and int(F.t * 6.0) != int((F.t - delta) * 6.0):
		fx.dust(ta.global_position + Vector3(0, 0.85, 0), 1, 0.6, Color(0.62, 0.56, 0.56, 0.4))
	_brasas(F, t, delta, j)
	# sangue
	for q in [31.62, 32.32]:
		if _vez("s%d" % int(q * 100), q):
			F.tranco = 0.45
			var m: Vector3 = F.to_local(j.bone_at("Head")) + Vector3(0, -0.02, -0.17)
			for i in 14:
				var b: MeshInstance3D = fx.main.corte._ball(F, Vector3.ONE * randf_range(0.002, 0.006), m, Color(0.55, 0.02, 0.05)) if "main" in fx else F.main.corte._ball(F, Vector3.ONE * randf_range(0.002, 0.006), m, Color(0.55, 0.02, 0.05))
				b.position = m
				var tw := b.create_tween()
				var to := m + Vector3(randf_range(-0.22, 0.22), randf_range(-0.25, 0.02), randf_range(-0.55, -0.15))
				tw.tween_property(b, "position", to, 0.18)
				tw.tween_property(b, "position", Vector3(to.x, 0.01, to.z - 0.1), 0.36).set_ease(Tween.EASE_IN)
	if _vez("fecha", 48.58):
		F.tranco = 0.8
	# a porta morre com ele
	if _vez("boom", 54.2):
		F.branco = 1.0
		F.branco_v = 0.85
		F.tranco = 2.0
		F.main.ajustes.buzz(700)
		F.R["hora"] = 0.762
		F.R["sol"] = [Vector3(-0.55, -0.62, -0.42), Color(0.80, 0.86, 1.0), 0.50]
		_ruina(F)
	if t > 54.2 and t < 66.0 and int(t * 5.0) != int((t - delta) * 5.0):
		var c := Color(0.55, 0.52, 0.56, 0.42 * (1.0 - smoothstep(55.0, 66.0, t)))
		fx.dust(F.to_global(Vector3(randf_range(-2.5, 3.0), 0.2, randf_range(-1.0, 1.5))), 3, 2.6, c)
	# amanhece: "aí a gente resolve de manhã"
	if t > 65.4:
		F.R["hora"] = lerpf(0.218, 0.272, smoothstep(72.0, 90.0, t))
		var d := smoothstep(74.0, 90.0, t)
		F.R["sol"] = [Vector3(-0.55, -0.62, -0.42).lerp(Vector3(-0.90, -0.30, -0.25), d), Color(0.80, 0.86, 1.0).lerp(Color(1.0, 0.78, 0.56), d), lerpf(0.50, 1.8, d)]
	# na luta a torcida completava a batida que faltava. Agora ninguém completa a deles
	for i in PISA.size():
		if _vez("pisa%d" % i, PISA[i]):
			var quem: Array = ["n", "t", "v", "l", "m", "o"].slice(0, mini(6, 1 + i * 2)) if i < PISA.size() - 1 else ["n"]
			fx.sound("heavy", 0.55, lerpf(-10.0, -2.0, minf(quem.size() / 5.0, 1.0)))
			fx.sound("an_batida", 0.8, -4.0)
			for q in quem:
				fx.ring(F.A[q].global_position + Vector3(0, 0.05, 0), Color(0.9, 0.93, 1.0, 0.5), 2.4, 0.9)
	# o colo: uma mão no rosto dele, a outra no peito
	var io = F.A["i"]
	if t > 65.4:
		var B: Basis = F.global_transform.basis
		var g := 1.0 - 0.75 * smoothstep(72.0, 72.4, t) * (1.0 - smoothstep(74.6, 75.4, t))
		var af := 0.035 * sin(t * 1.7)
		# a direita dela está do lado da cabeça dele; a esquerda, do lado do peito. Trocadas, os braços se cruzavam e um sobrava no ar
		io.reach = {"r": [j.bone_at("Head") + B * Vector3(-0.04 + af, 0.13, 0.06), 1.0, B * Vector3(0.75, -0.25, 0.60), B * Vector3(0.0, 1.0, 0.25), 0.22],
			"l": [j.bone_at("spine_03") + B * Vector3(0.0, 0.135, -0.04), g, B * Vector3(0.35, -0.15, 0.90), B * Vector3(0.0, 1.0, 0.1), 0.18]}
	elif t > 49.0 and t < 54.3:
		# de costas para a porta: uma mão fecha no peito, a outra cai
		var bi: Basis = io.global_transform.basis
		var ki := smoothstep(49.0, 49.9, t)
		io.reach = {"r": [io.bone_at("spine_03") + bi * Vector3(0.02, 0.0, -0.15), ki, null, null, 0.85, true], "l": [io.bone_at("pelvis") + bi * Vector3(-0.20, -0.02, -0.04), ki, null, null, 0.35]}


# o ki dele não some: solta do peito em brasas, a primeira para um instante no rosto da Ione, e todas sobem
var brasas: Array = []
func _brasas(F, t: float, delta: float, j) -> void:
	if t > 74.8 and t < 90.0 and brasas.size() < 130 and int(t * 9.0) != int((t - delta) * 9.0):
		var s0 := randf_range(0.03, 0.085)
		var b := _cx(set_n, F.to_local(j.bone_at("spine_03")) + Vector3(randf_range(-0.25, 0.25), 0.12, randf_range(-0.12, 0.12)), Vector3.ONE * s0, KI.lightened(randf() * 0.4), true)
		brasas.append([b, randf_range(0.55, 1.05), randf() * TAU, 0.0, brasas.is_empty()])
	for q in brasas:
		var b: MeshInstance3D = q[0]
		q[3] += delta
		var x: float = q[3]
		b.rotation += Vector3(1.3, 2.1, 0.7) * delta
		if q[4] and x < 4.2:
			var rosto: Vector3 = F.head("i") + Vector3(-0.17, 0.0, 0.02)
			b.position = b.position.lerp(rosto, 1.0 - exp(-1.8 * delta))
			continue
		b.position += Vector3(sin(x * 1.3 + q[2]) * 0.22 - 0.05, q[1] * (0.35 + 0.30 * minf(x, 4.0)), cos(x * 1.1 + q[2]) * 0.20) * delta


func _ruina(F) -> void:
	var W := Color(0.30, 0.27, 0.32)
	for i in 60:
		var s := randf_range(0.10, 0.75) * (0.35 if i > 34 else 1.0)
		var x := randf_range(-2.6, 2.0)
		var b := _lasca(set_n, Vector3(x, s * 0.25, randf_range(-0.6, 2.6 + randf() * 2.0)), Vector3(s, s * randf_range(0.5, 0.9), s * randf_range(0.6, 1.2)), W.darkened(randf() * 0.4))
		b.rotation = Vector3(randf(), randf(), randf()) * TAU
	for i in 16:
		# tábuas da porta
		var b := _lasca(set_n, Vector3(randf_range(-3.2, 1.7), 0.08 + randf() * 0.12, randf_range(0.2, 5.0)), Vector3(randf_range(0.12, 0.26), 0.09, randf_range(0.7, 1.9)), Color(0.24, 0.17, 0.15).darkened(randf() * 0.4))
		b.rotation = Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.15, 0.15))
	# chamuscado no chão, saindo do vão
	for i in 20:
		var a := randf_range(-1.1, 1.1)
		var l := randf_range(1.5, 4.5)
		var b := _cx(set_n, Vector3(sin(a) * l * 0.5, 0.006, cos(a) * l * 0.5 - 0.2), Vector3(randf_range(0.08, 0.3), 0.008, l), Color(0.10, 0.08, 0.10))
		b.rotation.y = a
