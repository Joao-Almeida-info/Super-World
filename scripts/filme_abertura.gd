extends RefCounted
# Cena 1: o prato. Roteiro técnico: planos, falas, rostos, corpos e objetos no mesmo relógio.
static func roteiro(joao: Dictionary, ione: Dictionary) -> Dictionary:
	return {
		"boca": "res://filmes/abertura.json", "dura": 48.6,
		"nomes": {"j": [joao.get("name", "Você"), Color(1.0, 0.82, 0.36)], "i": ["Ione", Color(0.80, 0.72, 1.0)]},
		"texto": {
			"j1": "Mestra... antes de tudo: o prato já tava quebrado.", "i1": "Quebrado onde?", "j2": "No chão.", "i2": "E antes do chão?",
			"j3": "Antes do chão ele tava inteiro.", "j4": "Mas eu senti... que ele não queria mais.",
			"i3": "Prato número dois mil trezentos e catorze. A porta do seu Ariovaldo.\nO telhado do seu Ariovaldo...", "j5": "O telhado foi porque a PORTA tava fechada!",
			"i4": "A CAMA do seu Ariovaldo.", "j6": "Mas ele me perdoou!", "i5": "Ele mudou de planeta.", "j7": "Quanto falta pra eu acabar de pagar?",
			"i6": "Cento e doze anos.", "j8": "Ah, tá! Então dá tempo!"},
		"gente": {"j": [joao, Vector3(-0.60, 0, 0.0), -PI * 0.5, 0.4], "i": [ione, Vector3(0.60, 0, 0.0), PI * 0.5, 3.1]},
		"fatos": [
			[0.0, "x", "musica", "silencio"], [45.0, "x", "musica", "graca"], [0.0, "j", "pega", "cacos"], [0.0, "j", "olha", "cj"], [0.0, "j", "cara", "culpa", 99.0], [0.0, "i", "olha", "j"], [0.0, "i", "cara", "seca", 99.0],
			[0.0, "j", "cabeca", Vector3(0.20, 0, 0.05)], [0.0, "i", "corpo", "p/hip_l", 1.0, 0.0],
			# "Mestra... antes de tudo: o prato já tava quebrado."
			[1.90, "j", "fala", "j1"], [3.05, "j", "olha", "i"], [3.0, "j", "cabeca", Vector3(0.02, 0, 0.08)], [4.2, "j", "cara", "amarelo", 5.0], [5.2, "j", "olha", "longe"], [6.1, "j", "olha", "i"],
			# "Quebrado onde?"
			[6.35, "i", "cara", "desconfia", 9.0], [6.45, "i", "cabeca", Vector3(-0.02, 0.05, -0.10)], [6.62, "i", "fala", "i1"],
			# "No chão."
			[8.30, "j", "olha", "chao"], [8.30, "j", "cara", "culpa", 8.0], [8.85, "j", "fala", "j2"], [9.05, "j", "cabeca", Vector3(0.16, 0.05, 0.0)], [9.75, "j", "olha", "i"], [9.8, "j", "cara", "engole", 9.0],
			# "E antes do chão?"
			[10.1, "i", "cara", "seca", 6.0], [10.2, "i", "cabeca", Vector3(0.06, 0, 0.03)], [10.55, "i", "fala", "i2"], [11.5, "i", "pisca"], [11.4, "i", "cara", "desconfia", 7.0],
			# "Antes do chão ele tava inteiro. Mas eu senti... que ele não queria mais."
			[12.2, "j", "corpo", "g/g_fala1", 0.9, 0.5], [12.2, "j", "cara", "amarelo", 6.0], [12.3, "j", "cabeca", Vector3(-0.02, 0, -0.05)], [12.45, "j", "fala", "j3"], [15.2, "j", "corpo", "g/calm", 1.0, 0.7],
			[14.55, "j", "olha", "cj"], [14.55, "j", "cara", "terno", 5.0], [14.6, "j", "cabeca", Vector3(0.22, 0, 0.10)], [14.95, "j", "fala", "j4"], [17.35, "j", "olha", "i"], [17.4, "j", "cabeca", Vector3(0.04, 0, 0.12)], [17.46, "j", "pisca"],
			# reação seca, e o caderno sobe
			[18.0, "i", "cara", "seca", 99.0], [18.0, "i", "cabeca", Vector3(0.02, 0, 0)], [18.95, "i", "pisca"], [19.25, "i", "corpo", "g/calm", 1.0, 0.5], [19.3, "i", "pega", "caderno", true], [19.3, "x", "som", "pano", 1.3, -8.0], [19.5, "i", "olha", "ci"], [19.5, "i", "cara", "le", 6.0], [19.55, "i", "cabeca", Vector3(0.12, 0, 0)],
			[19.75, "i", "fala", "i3"],
			[22.7, "j", "cabeca", Vector3(-0.03, 0, 0.02)], [23.6, "j", "olha", "longe"], [24.5, "j", "olha", "i"], [25.5, "j", "pisca"], [26.3, "j", "cabeca", Vector3(0.05, 0.04, 0.09)],
			# "O telhado foi porque a PORTA tava fechada!" — e os cacos vão junto
			[27.15, "j", "corpo", "g/a_abre", 1.12, 0.25], [27.22, "j", "larga", true], [27.2, "j", "cabeca", Vector3(-0.10, 0, 0)], [27.25, "j", "fala", "j5"],
			[27.72, "x", "som", "moeda", 1.9, -5.0], [27.80, "x", "som", "moeda", 2.3, -8.0], [27.95, "x", "som", "moeda", 1.6, -9.0], [28.12, "x", "som", "moeda", 2.6, -12.0],
			[29.8, "j", "corpo", "g/calm", 1.0, 0.6], [30.0, "j", "olha", "chao"],
			# "A CAMA do seu Ariovaldo."
			[30.25, "i", "olha", "chao"], [30.2, "i", "cara", "seca", 99.0], [31.0, "i", "olha", "j"], [31.05, "i", "pisca"], [31.35, "i", "fala", "i4"], [31.3, "i", "cabeca", Vector3(0.10, 0, 0)],
			# "Mas ele me perdoou!"
			[33.3, "j", "olha", "i"], [33.4, "j", "cabeca", Vector3(-0.04, 0, 0.10)], [33.65, "j", "fala", "j6"],
			# "Ele mudou de planeta."
			[35.75, "i", "fala", "i5", 1.5], [35.2, "x", "som", "vento", 1.0, -16.0],
			# "Quanto falta pra eu acabar de pagar?"
			[37.9, "j", "olha", "chao"], [37.9, "j", "cabeca", Vector3(0.14, 0, 0.0)], [38.5, "j", "olha", "i"], [38.6, "j", "cabeca", Vector3(0.0, 0, 0.08)], [38.75, "j", "fala", "j7"],
			# "Cento e doze anos."
			[40.9, "i", "cara", "seca", 99.0], [40.9, "i", "olha", "ci"], [41.45, "i", "olha", "j"], [41.3, "i", "larga"], [41.3, "x", "som", "pano", 1.6, -5.0], [41.75, "i", "fala", "i6"], [41.7, "i", "cabeca", Vector3(0.04, 0, 0)], [43.1, "i", "pisca"],
			# a conta. "Ah, tá! Então dá tempo!"
			[43.4, "j", "cara", "conta", 16.0], [43.4, "j", "olha", "alto"], [43.4, "j", "cabeca", Vector3(-0.08, 0.06, 0.12)], [44.75, "j", "pisca"], [44.9, "j", "olha", "i"], [45.0, "j", "cabeca", Vector3(-0.05, 0, 0.0)], [45.1, "j", "fala", "j8"], [45.0, "j", "corpo", "g/a_ombros", 0.9, 0.35],
			# ---- anime: cada sinal na hora da piada
			[5.0, "j", "sinal", "gota", 1.0], [5.0, "x", "som", "bipe", 1.7, -12.0],
			[6.4, "i", "efeito", {"iris": 0.86}],
			[9.8, "j", "efeito", {"iris": 0.55, "pavor": 0.35}], [9.85, "j", "sinal", "gota", -1.0], [9.8, "j", "estalo"],
			[12.2, "j", "efeito", {}],
			[17.42, "j", "cara", "pidao", 9.0], [17.42, "j", "efeito", {"iris": 1.26, "vida": 2.0, "corado": 1.0}], [17.45, "j", "sinal", "brilho"], [17.45, "x", "som", "moeda", 2.4, -10.0],
			[18.05, "j", "efeito", {}],
			[18.15, "i", "cara", "morta", 99.0], [18.1, "i", "efeito", {"iris": 0.48, "vida": 0.0}], [19.5, "i", "efeito", {}],
			[22.75, "j", "cara", "susto", 14.0], [22.75, "j", "efeito", {"iris": 0.62}], [22.75, "j", "estalo"], [22.75, "x", "som", "block", 1.4, -12.0],
			[23.65, "j", "sinal", "gota", 1.0], [23.6, "j", "efeito", {"iris": 0.55, "pavor": 0.45}],
			[25.45, "j", "efeito", {"iris": 0.38, "pavor": 1.0, "vida": 0.3}], [25.45, "j", "estalo"], [25.45, "x", "som", "block", 1.0, -9.0], [25.9, "j", "sinal", "gotona", -1.0],
			[27.18, "j", "cara", "berro", 24.0], [27.18, "j", "efeito", {"iris": 0.42}], [27.18, "j", "estalo"], [27.18, "x", "raios", 1.0], [27.16, "x", "clarao", 0.75], [27.18, "x", "som", "whoosh", 1.3, -6.0],
			[28.7, "x", "raios", 0.0], [29.9, "j", "efeito", {}],
			[30.2, "i", "cara", "seca", 99.0], [31.02, "i", "cara", "furia", 12.0], [31.0, "i", "efeito", {"iris": 0.72, "pavor": 0.55}], [31.1, "i", "sinal", "veia", -1.0], [31.1, "x", "som", "crack", 1.9, -9.0], [31.05, "i", "estalo"],
			[33.2, "i", "efeito", {}],
			[33.35, "j", "cara", "pidao", 10.0], [33.35, "j", "efeito", {"iris": 1.28, "vida": 2.0, "corado": 1.0}], [33.5, "j", "sinal", "brilho"],
			[37.85, "j", "cara", "susto", 99.0], [37.85, "j", "efeito", {"iris": 0.40, "pavor": 1.0, "vida": 0.0}], [38.55, "j", "cara", "culpa", 6.0],
			[40.85, "i", "cara", "morta", 99.0], [40.85, "i", "efeito", {"iris": 0.52, "vida": 0.0}],
			[43.38, "j", "efeito", {"iris": 0.80}], [43.5, "j", "sinal", "contas"],
			[44.92, "j", "cara", "arco", 18.0], [44.92, "j", "efeito", {"arco": 1.0, "corado": 1.0}], [44.92, "j", "estalo"], [44.95, "j", "sinal", "flores"], [44.92, "x", "clarao", 0.35], [44.92, "x", "som", "quest", 1.3, -10.0],
			[46.85, "i", "efeito", {"vida": 0.3}], [47.15, "i", "sinal", "suspiro"], [47.0, "i", "sinal", "gotona", 1.0],
			# ela suspira
			[46.9, "i", "cara", "cansada", 5.0], [46.9, "i", "olha", "longe"], [47.0, "i", "cabeca", Vector3(0.10, 0.10, 0.0)], [47.1, "i", "fala", "i7", 4.0], [47.1, "j", "corpo", "g/calm", 1.0, 0.6],
		],
		"planos": [
			# detalhe dos cacos; a lente sobe e o foco vai para o rosto dele
			{"t": 0.0, "de": "cj", "cam": Vector3(0.62, 0.20, 0.72), "cam2": Vector3(0.66, 0.36, 0.80), "alvo": "cj", "alvo2": "j", "fora2": Vector3(0.06, -0.04, 0), "vira": [1.5, 3.1], "fov": 24.0, "foco": "cj", "foco2": "j", "puxa": [1.9, 2.8], "abre": 1.6},
			{"t": 4.25, "de": "j", "cam": Vector3(1.02, -0.02, 0.86), "cam2": Vector3(0.95, -0.02, 0.80), "alvo": "j", "fora": Vector3(0.02, -0.03, 0.05), "fov": 27.0, "abre": 1.3},
			# por cima do ombro dele: ela, pequena e dona da cena
			{"t": 6.3, "de": "j", "cam": Vector3(-0.40, 0.20, 0.62), "alvo": "i", "fora": Vector3(-0.16, -0.02, 0), "fov": 25.0, "abre": 1.2},
			{"t": 8.25, "de": "j", "cam": Vector3(1.00, -0.24, 0.56), "alvo": "j", "fora": Vector3(0.0, 0.02, 0.05), "fov": 24.0, "abre": 1.3},
			{"t": 10.05, "de": "i", "cam": Vector3(-1.05, 0.22, 0.52), "cam2": Vector3(-0.97, 0.20, 0.47), "alvo": "i", "fora": Vector3(-0.02, 0.0, 0.05), "fov": 23.0, "abre": 1.3},
			# os dois de perfil contra o sol
			{"t": 12.1, "de": "", "cam": Vector3(-0.25, 1.30, 3.30), "cam2": Vector3(0.05, 1.30, 3.20), "alvo": "", "fora": Vector3(0.0, 1.36, 0), "fov": 31.0, "foco": "j", "abre": 0.8, "rebate": 0.30},
			{"t": 14.6, "de": "j", "cam": Vector3(1.14, -0.24, 0.42), "cam2": Vector3(1.02, -0.20, 0.38), "alvo": "j", "fora": Vector3(0.02, 0.0, 0.04), "fov": 22.0, "abre": 1.5},
			{"t": 18.15, "de": "i", "cam": Vector3(-1.08, 0.20, 0.58), "alvo": "i", "fora": Vector3(-0.02, -0.02, 0.05), "fov": 23.0, "abre": 1.2, "mao": 0.0008},
			# o caderno por cima do ombro dela
			{"t": 21.0, "de": "i", "cam": Vector3(0.20, 0.22, 0.34), "cam2": Vector3(0.18, 0.21, 0.32), "alvo": "ci", "fora": Vector3(0, 0.02, 0), "fov": 34.0, "foco": "ci", "abre": 0.7},
			{"t": 22.7, "de": "j", "cam": Vector3(1.04, -0.04, 0.80), "cam2": Vector3(0.90, -0.03, 0.68), "alvo": "j", "fora": Vector3(0.02, 0.0, 0.05), "fov": 25.0, "abre": 1.4},
			{"t": 27.12, "de": "j", "cam": Vector3(1.10, -0.28, 1.70), "alvo": "j", "fora": Vector3(0.10, -0.20, 0), "fov": 37.0, "abre": 0.9, "mao": 0.010},
			# só os olhos por cima do caderno
			{"t": 30.15, "de": "i", "cam": Vector3(-0.98, 0.0, 0.46), "alvo": "i", "fora": Vector3(0, 0.02, 0.03), "fov": 20.0, "abre": 1.5, "mao": 0.0006},
			{"t": 33.3, "de": "j", "cam": Vector3(1.02, -0.10, 0.74), "cam2": Vector3(0.98, -0.10, 0.70), "alvo": "j", "fora": Vector3(0.02, 0.01, 0.05), "fov": 24.0, "abre": 1.4},
			# plano aberto: dois pinguinhos numa praça enorme
			{"t": 35.05, "de": "", "cam": Vector3(-0.6, 0.55, 7.6), "cam2": Vector3(-0.4, 0.55, 7.9), "alvo": "", "fora": Vector3(0.0, 3.1, 0), "fov": 48.0, "foco": "j", "abre": 0.3, "rebate": 0.0, "mao": 0.0},
			{"t": 37.9, "de": "j", "cam": Vector3(1.00, 0.22, 0.72), "alvo": "j", "fora": Vector3(0.02, 0.01, 0.05), "fov": 25.0, "abre": 1.4},
			{"t": 40.85, "de": "i", "cam": Vector3(-1.06, 0.20, 0.50), "cam2": Vector3(-0.98, 0.18, 0.45), "alvo": "i", "fora": Vector3(-0.02, 0.0, 0.05), "fov": 23.0, "abre": 1.4, "mao": 0.0006},
			{"t": 43.35, "de": "j", "cam": Vector3(1.08, -0.10, 0.92), "cam2": Vector3(0.94, -0.08, 0.78), "alvo": "j", "fora": Vector3(0.02, 0.0, 0.05), "fov": 26.0, "abre": 1.3},
			{"t": 46.85, "de": "", "cam": Vector3(0.0, 1.22, 3.7), "cam2": Vector3(0.0, 1.30, 4.4), "alvo": "", "fora": Vector3(0.0, 1.32, 0), "fov": 31.0, "foco": "i", "abre": 0.7, "rebate": 0.30},
		],
	}
