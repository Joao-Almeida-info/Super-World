extends RefCounted
# Aparência: raças, cabelos, rabos e cores.

const RACES := ["Humano", "Áureo", "Cristalino", "Ferino", "Rochoso", "Abissal", "Astral", "Autômato"]
# nome que aparece na tela; a chave antiga continua valendo para os personagens salvos
const RACE_NAME := {"Humano": "Humano", "Áureo": "Hikarijin", "Cristalino": "Kesshojin", "Ferino": "Kemonojin", "Rochoso": "Gansekijin", "Abissal": "Umijin", "Astral": "Hoshijin", "Autômato": "Karakuri"}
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
const HAIRS := ["Curto", "Juba", "Ventania", "Moicano", "Longo", "Rabo de cavalo", "Cristais", "Careca", "Franja", "Ondulado", "Coque", "Tranças", "Chama", "Topete", "Dois rabos", "Raspado", "Relâmpago", "Rebelde", "Leão", "Navalhado", "Fênix", "Samurai", "Trança de guerra"]
const TAILS := ["Sem rabo", "Felino", "Raposa", "Réptil", "Dragão", "Curto", "Dois rabos"]
const EXTRAS := ["Nada", "Orelhas", "Chifres curvos", "Chifres retos", "Barbatanas", "Coroa de pedra"]
const EYES := ["Marcante", "Afiado", "Aceso", "Grande e doce", "Fera", "Frio", "Delicado", "Cansado", "Raposa", "Anel"]
# meia largura, altura de cima, de baixo, inclinação | íris larga, íris alta, pupila, cílio
const EYE_SHAPE := [
	[Vector4(0.0205, 0.0170, 0.0135, 0.14), Vector4(0.0114, 0.0152, 0, 1.0)],
	[Vector4(0.0222, 0.0128, 0.0098, 0.34), Vector4(0.0098, 0.0122, 0, 1.1)],
	[Vector4(0.0212, 0.0150, 0.0112, 0.24), Vector4(0.0105, 0.0135, 0, 1.0)],
	[Vector4(0.0205, 0.0205, 0.0160, 0.02), Vector4(0.0134, 0.0180, 0, 1.0)],
	[Vector4(0.0218, 0.0150, 0.0112, 0.40), Vector4(0.0112, 0.0134, 1, 1.15)],
	[Vector4(0.0225, 0.0106, 0.0092, 0.20), Vector4(0.0092, 0.0112, 0, 1.0)],
	[Vector4(0.0208, 0.0190, 0.0142, 0.16), Vector4(0.0126, 0.0166, 0, 1.55)],
	[Vector4(0.0212, 0.0112, 0.0132, -0.06), Vector4(0.0108, 0.0136, 0, 0.9)],
	[Vector4(0.0236, 0.0118, 0.0090, 0.46), Vector4(0.0098, 0.0118, 1, 1.45)],
	[Vector4(0.0205, 0.0168, 0.0132, 0.18), Vector4(0.0118, 0.0150, 2, 1.0)],
]
const BROWS := ["Natural", "Grossa", "Fina", "Arqueada", "Reta", "Curta", "Pesada"]
# grossura, arco, distância do olho, comprimento
const BROW_SHAPE := [Vector4(0.0038, 0.35, 0.0255, 1.0), Vector4(0.0060, 0.25, 0.0262, 1.02), Vector4(0.0023, 0.7, 0.0268, 1.0), Vector4(0.0034, 0.85, 0.0262, 0.98), Vector4(0.0046, -0.25, 0.0240, 1.05), Vector4(0.0056, 0.2, 0.0262, 0.6), Vector4(0.0070, 0.0, 0.0232, 1.12)]
const NOSES := ["Sutil", "Reto", "Largo", "Anguloso", "Quebrado"]
const MOUTHS := ["Natural", "Lábio cheio", "Pequena", "Larga"]
const SEXES := ["Masculino", "Feminino"]
const BODIES := ["Musculoso", "Esguio", "Miúdo", "Barrigudo", "Cheio", "Idoso"]
# fino, barriga, cheio, idade; tamanho
const BODY_SHAPE := [[Vector4(0, 0, 0, 0), 1.0], [Vector4(0.75, 0, 0, 0), 1.0], [Vector4(1.0, 0, 0, 0), 0.91], [Vector4(0.15, 1.0, 0.45, 0), 1.0], [Vector4(0, 0.45, 1.0, 0), 0.98], [Vector4(0.85, 0.1, 0, 1.0), 0.91]]
const FACES := ["Padrão", "Redondo", "Queixudo", "Magro", "Velho", "Bochechudo", "Fino", "Vovó"]
# bochecha, maxilar, queixo, têmpora (metros) e rugas
const FACE_MOLD := [[Vector4(0, 0, 0, 0), 0.0], [Vector4(0.013, 0.012, -0.005, 0.004), 0.0], [Vector4(-0.004, 0.014, 0.024, 0.0), 0.0], [Vector4(-0.017, -0.006, 0.005, -0.005), 0.0], [Vector4(-0.013, 0.004, 0.004, -0.003), 1.0], [Vector4(0.023, 0.016, -0.005, 0.0), 0.0], [Vector4(-0.007, -0.014, 0.007, -0.003), 0.0], [Vector4(0.013, 0.006, -0.004, 0.002), 0.8]]
const MOODS := ["Sereno", "Confiante", "Bravo", "Alegre", "Frio", "Travesso", "Tímido", "Feroz"]
# pálpebra, aperto, sobrancelha (altura, raiva, uma só), boca (largura, sorriso, abertura, torta), presa, corado
const MOOD := [
	[1.0, 0.0, 0.0, 0.05, 0.0, 1.0, 0.25, 0.0, 0.0, 0.0, 0.0],
	[0.90, 0.15, 0.0, 0.42, 0.75, 1.1, 0.45, 0.0, 0.75, 0.0, 0.0],
	[0.86, 0.25, -0.55, 0.95, 0.0, 1.0, -0.6, 0.0, 0.0, 0.0, 0.0],
	[1.04, 0.2, 0.55, -0.12, 0.0, 1.2, 1.0, 0.55, 0.0, 0.0, 0.25],
	[0.68, 0.0, -0.15, 0.3, 0.0, 0.85, -0.12, 0.0, 0.0, 0.0, 0.0],
	[0.82, 0.35, 0.15, 0.4, 1.0, 1.2, 0.75, 0.0, 1.1, 1.0, 0.0],
	[0.96, 0.0, 0.45, -0.55, 0.0, 0.62, -0.2, 0.0, 0.0, 0.0, 1.0],
	[1.02, 0.15, -0.4, 1.05, 0.0, 1.25, 0.35, 0.5, 0.0, 1.0, 0.0],
]
const IRIS := [Color(0.35, 0.22, 0.12), Color(0.2, 0.45, 0.9), Color(0.25, 0.7, 0.3), Color(0.95, 0.65, 0.12), Color(0.9, 0.15, 0.15), Color(0.6, 0.3, 0.9), Color(0.35, 0.95, 0.95), Color(0.1, 0.1, 0.13), Color(1.0, 0.45, 0.72), Color(1.0, 0.48, 0.10), Color(0.72, 0.78, 0.86), Color(0.72, 1.0, 0.20)]
const MARKS := ["Nenhuma", "Cicatriz no olho", "Listras", "Pintura de guerra", "Sardas", "Símbolo na testa", "Corte no nariz", "Garras na bochecha", "Corte na sobrancelha", "Pinta"]
const SKINS := [Color(0.98, 0.8, 0.67), Color(0.94, 0.7, 0.53), Color(0.82, 0.57, 0.4), Color(0.63, 0.41, 0.28), Color(0.45, 0.29, 0.2), Color(0.3, 0.19, 0.14), Color(0.42, 0.64, 0.85), Color(0.35, 0.68, 0.62), Color(0.76, 0.66, 0.92), Color(0.86, 0.4, 0.36), Color(0.6, 0.6, 0.64), Color(0.93, 0.93, 0.97)]
const HAIRC := [Color(0.1, 0.09, 0.13), Color(0.36, 0.18, 0.1), Color(0.92, 0.75, 0.3), Color(0.9, 0.9, 0.96), Color(0.75, 0.15, 0.16), Color(0.2, 0.42, 0.85), Color(0.25, 0.85, 0.8), Color(0.9, 0.45, 0.7), Color(0.3, 0.65, 0.25), Color(0.5, 0.25, 0.75), Color(0.95, 0.5, 0.15), Color(0.5, 0.5, 0.55), Color(0.98, 0.90, 0.62), Color(0.42, 0.06, 0.14), Color(0.10, 0.18, 0.42), Color(0.60, 0.95, 0.72), Color(0.72, 0.62, 0.98), Color(0.70, 0.95, 0.15)]
const CUTS := ["Malha de faixa", "Colete aberto", "Regata", "Placas leves", "Traje de linhas", "Peito nu", "Túnica cruzada", "Macacão de viagem"]
const CLOTH := [Color(0.08, 0.42, 0.48), Color(0.62, 0.08, 0.14), Color(0.16, 0.2, 0.34), Color(0.93, 0.93, 0.96), Color(0.34, 0.2, 0.5), Color(0.2, 0.42, 0.22), Color(0.12, 0.13, 0.18), Color(0.45, 0.3, 0.2), Color(0.95, 0.75, 0.25), Color(0.85, 0.35, 0.55), Color(0.3, 0.75, 0.85), Color(0.55, 0.57, 0.62), Color(0.78, 0.66, 0.48), Color(0.6, 0.95, 0.4), Color(1.0, 0.45, 0.12), Color(0.95, 0.14, 0.16), Color(0.10, 0.38, 0.95), Color(0.66, 0.55, 0.95), Color(0.50, 0.92, 0.80), Color(1.0, 0.70, 0.60)]
const CLOTHN := ["Petróleo", "Vinho", "Marinho", "Branco", "Roxo", "Mata", "Grafite", "Couro", "Ouro", "Rosa", "Céu", "Aço", "Areia", "Limão", "Laranja", "Vermelho", "Azulão", "Lavanda", "Menta", "Pêssego"]
const ACCS := ["Nada", "Capa curta", "Cachecol", "Ombreiras", "Faixa na testa", "Manto de um ombro", "Mochila"]
const ACESS := ["Nada", "Óculos de piloto", "Colar de contas", "Óculos escuros", "Máscara", "Chapéu de palha", "Brincos", "Pano no rosto", "Fones", "Tiara", "Tapa-olho", "Colar de presas", "Viseira", "Argolas", "Curativo", "Palito na boca"]
const FIGHTS := ["Equilibrado", "Só punhos", "Só pernas", "Pesado"]
const STANDS := ["Solto", "Braços cruzados", "Mão na cintura", "Em guarda", "Flutuando"]
const FLIGHTS := ["Clássico", "Punho na frente", "Braços cruzados", "Deitado de costas"]
const CHEERS := ["Nada", "Braço no alto", "Reverência", "Braços cruzados", "Dança", "Risada", "Medita", "Provoca"]
const BEARDS := ["Sem barba", "Por fazer", "Cavanhaque", "Cheia", "Bigode"]
const HEIGHTS := ["Baixo", "Médio", "Alto"]
const VOICES := ["Grave", "Média", "Aguda"]
const AURAS := [Color(1.0, 0.8, 0.12), Color(0.25, 0.65, 1.0), Color(1.0, 0.25, 0.18), Color(0.3, 1.0, 0.55), Color(0.8, 0.35, 1.0), Color(1.0, 0.48, 0.08), Color(0.92, 0.72, 0.46), Color(1.0, 0.42, 0.75), Color(0.90, 0.95, 1.0), Color(0.15, 0.95, 0.90), Color(0.72, 0.02, 0.10), Color(0.30, 0.22, 0.95)]
const AURA_NAMES := ["Dourada", "Azul", "Vermelha", "Verde", "Roxa", "Brasa", "Areia", "Rosa", "Branca", "Turquesa", "Sangue", "Meia-noite"]
const AURA_KINDS := ["Chama", "Com raios", "Com brasas"]
const DEFAULTS := {
	"Humano": {"build": 1, "height": 1, "hair": 0, "hairc": 1, "skin": 0, "eyes": 0, "iris": 0, "marks": 0, "beard": 0, "extra": 0, "cut": 0, "c1": 0, "c2": 2, "c3": 8, "tail": 0, "acc": 0, "aura": 1, "voice": 1},
	"Áureo": {"build": 2, "height": 1, "hair": 1, "hairc": 3, "skin": 2, "eyes": 1, "iris": 3, "marks": 0, "beard": 0, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "tail": 0, "acc": 0, "aura": 2, "voice": 1},
	"Cristalino": {"build": 1, "height": 1, "hair": 6, "hairc": 6, "skin": 6, "eyes": 2, "iris": 6, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 2, "c2": 10, "c3": 3, "tail": 0, "acc": 0, "aura": 3, "voice": 1},
	"Ferino": {"build": 1, "height": 1, "hair": 2, "hairc": 4, "skin": 3, "eyes": 4, "iris": 2, "marks": 2, "beard": 0, "extra": 1, "cut": 1, "c1": 5, "c2": 7, "c3": 8, "tail": 2, "acc": 0, "aura": 0, "voice": 1},
	"Rochoso": {"build": 3, "height": 2, "hair": 7, "hairc": 11, "skin": 10, "eyes": 5, "iris": 3, "marks": 0, "beard": 0, "extra": 5, "cut": 5, "c1": 7, "c2": 6, "c3": 13, "tail": 0, "acc": 3, "aura": 0, "voice": 0},
	"Abissal": {"build": 1, "height": 1, "hair": 4, "hairc": 5, "skin": 7, "eyes": 3, "iris": 6, "marks": 2, "beard": 0, "extra": 4, "cut": 4, "c1": 0, "c2": 2, "c3": 10, "tail": 3, "acc": 0, "aura": 1, "voice": 1},
	"Astral": {"build": 0, "height": 2, "hair": 12, "hairc": 9, "skin": 8, "eyes": 2, "iris": 5, "marks": 5, "beard": 0, "extra": 2, "cut": 6, "c1": 3, "c2": 4, "c3": 9, "tail": 0, "acc": 1, "aura": 4, "voice": 2},
	"Autômato": {"build": 2, "height": 1, "hair": 15, "hairc": 11, "skin": 11, "eyes": 2, "iris": 4, "marks": 1, "beard": 0, "extra": 0, "cut": 3, "c1": 11, "c2": 6, "c3": 10, "tail": 0, "acc": 0, "aura": 1, "voice": 0},
}
# heróis originais, prontos para jogar
const HEROES := [
	{"name": "Kairo", "bio": "Mensageiro das estradas altas. Rápido, teimoso, ri na hora errada.", "race": "Humano", "brows": 0, "nose": 1, "mouth": 3, "mood": 5, "build": 1, "height": 1, "hair": 13, "hairc": 5, "skin": 2, "eyes": 1, "iris": 1, "marks": 0, "beard": 0, "extra": 0, "cut": 1, "c1": 2, "c2": 6, "c3": 10, "tail": 0, "acc": 4, "aura": 1, "voice": 1},
	{"name": "Nara", "bio": "Rastreadora do deserto de Rubra. Nunca perdeu uma trilha.", "sex": 1, "race": "Ferino", "brows": 3, "nose": 0, "mouth": 1, "mood": 1, "build": 1, "height": 0, "hair": 14, "hairc": 7, "skin": 3, "eyes": 4, "iris": 3, "marks": 3, "beard": 0, "extra": 1, "cut": 2, "c1": 12, "c2": 7, "c3": 8, "tail": 1, "acc": 0, "aura": 2, "voice": 2},
	{"name": "Dorn", "bio": "Pedreiro que derrubou uma avalanche com os ombros.", "race": "Rochoso", "brows": 6, "nose": 2, "mouth": 3, "mood": 3, "build": 3, "height": 2, "hair": 7, "hairc": 11, "skin": 10, "eyes": 3, "iris": 0, "marks": 0, "beard": 0, "extra": 5, "cut": 5, "c1": 7, "c2": 11, "c3": 3, "tail": 0, "acc": 3, "aura": 3, "voice": 0},
	{"name": "Lyss", "bio": "Cartógrafa. Desenha estrelas que ainda não nasceram.", "sex": 1, "race": "Astral", "brows": 2, "nose": 0, "mouth": 1, "mood": 0, "build": 0, "height": 2, "hair": 9, "hairc": 9, "skin": 8, "eyes": 6, "iris": 5, "marks": 9, "beard": 0, "extra": 2, "cut": 6, "c1": 4, "c2": 3, "c3": 8, "tail": 0, "acc": 5, "aura": 4, "voice": 2},
	{"name": "Bento", "bio": "Ferreiro aposentado. Voltou por causa da neta.", "race": "Humano", "brows": 1, "nose": 4, "mouth": 0, "mood": 2, "build": 2, "height": 1, "hair": 3, "hairc": 3, "skin": 4, "eyes": 1, "iris": 3, "marks": 1, "beard": 3, "extra": 0, "cut": 3, "c1": 11, "c2": 7, "c3": 1, "tail": 0, "acc": 0, "aura": 0, "voice": 0},
	{"name": "Iara-7", "bio": "Acordou numa oficina vazia, com uma flor na mão.", "sex": 1, "race": "Autômato", "brows": 5, "nose": 0, "mouth": 2, "mood": 6, "build": 1, "height": 1, "hair": 8, "hairc": 6, "skin": 11, "eyes": 2, "iris": 6, "marks": 1, "beard": 0, "extra": 0, "cut": 4, "c1": 3, "c2": 9, "c3": 6, "tail": 0, "acc": 6, "aura": 1, "voice": 2},
]
const SIZES := {"corpo": 6, "alt": 211, "peso": 181, "luta": 4, "parado": 5, "voo": 4, "festa": 8, "acess": 16, "aura2": 13, "aurat": 3, "iris2": 13, "sex": 2, "face": 8, "build": 4, "height": 3, "hair": 23, "tipc": 19, "hairc": 18, "skin": 12, "eyes": 10, "brows": 7, "nose": 5, "mouth": 4, "mood": 8, "iris": 12, "marks": 10, "beard": 5, "extra": 6, "cut": 8, "c1": 20, "c2": 20, "c3": 20, "tail": 7, "acc": 7, "aura": 12, "voice": 3}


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


# completa o rosto de quem não escolheu cada parte (personagens antigos, moradores, chefes)
# altura em cm e peso em kg; 0 = o natural do porte escolhido
static func cm(d: Dictionary) -> int:
	if int(d.get("alt", 0)) >= 140:
		return int(d["alt"])
	return roundi(180.0 * float(BUILD_SIZE[d["build"]]) * float([0.93, 1.0, 1.07][d["height"]]) * (0.965 if d["sex"] == 1 else 1.0) * float(BODY_SHAPE[d["corpo"]][1]))


static func natural(d: Dictionary) -> int:
	var h := cm(d) / 100.0
	return roundi((21.5 if d["sex"] == 1 else 24.0) * h * h * float([0.90, 1.0, 1.12, 1.25][d["build"]]) * float([1.0, 0.92, 0.84, 1.30, 1.34, 0.92][d["corpo"]]))


static func kg(d: Dictionary) -> int:
	return int(d["peso"]) if int(d.get("peso", 0)) >= 35 else natural(d)


# fino, barriga, cheio, idade: a silhueta mais o que o peso muda
static func shape(d: Dictionary) -> Vector4:
	var s: Vector4 = BODY_SHAPE[d["corpo"]][0]
	var w := float(kg(d)) / float(natural(d)) - 1.0
	if w < 0.0:
		s.x += minf(-w * 2.6, 1.0)
		s.y *= 1.0 + maxf(w * 2.5, -1.0)
		s.z *= 1.0 + maxf(w * 2.5, -1.0)
	else:
		s.x = maxf(s.x - w * 2.0, 0.0)
		s.z += w * 1.9
		s.y += w * (1.0 if d["sex"] == 1 else 1.5)
	return Vector4(clampf(s.x, 0.0, 1.25), clampf(s.y, 0.0, 1.5), clampf(s.z, 0.0, 1.8), s.w)


static func full(d: Dictionary) -> Dictionary:
	var by_race: Dictionary = {"Humano": [0, 1, 0, 0], "Áureo": [1, 3, 0, 1], "Cristalino": [2, 1, 2, 4], "Ferino": [1, 0, 3, 5], "Rochoso": [6, 2, 3, 2], "Abissal": [3, 0, 1, 0], "Astral": [2, 1, 2, 4], "Autômato": [4, 0, 2, 4]}
	var v: Array = by_race.get(d.get("race", "Humano"), [0, 1, 0, 0])
	for k in ["acess", "aura2", "aurat", "iris2", "luta", "parado", "voo", "festa", "corpo", "alt", "peso"]:
		if not d.has(k):
			d[k] = 0
	if not d.has("tipc"):
		d["tipc"] = 0
	if not d.has("sex"):
		d["sex"] = 1 if int(d.get("voice", 1)) == 2 and int(d.get("beard", 0)) == 0 else 0
	if not d.has("face"):
		d["face"] = {"Rochoso": 2, "Cristalino": 6, "Abissal": 1, "Astral": 6}.get(d.get("race", "Humano"), 0)
	for i in 4:
		var k: String = ["brows", "nose", "mouth", "mood"][i]
		if not d.has(k):
			d[k] = v[i]
	return d


static func load_saved() -> Dictionary:
	if FileAccess.file_exists("user://personagem.json"):
		var d = JSON.parse_string(FileAccess.get_file_as_string("user://personagem.json"))
		if d is Dictionary and d.get("race", "") in RACES:
			var out: Dictionary = full(DEFAULTS[d["race"]].duplicate())
			for k in out:
				out[k] = posmod(int(d.get(k, out[k])), int(SIZES[k]))
			if not d.has("sex"):
				out["sex"] = 1 if out["voice"] == 2 and out["beard"] == 0 else 0
			out["race"] = d["race"]
			out["name"] = str(d.get("name", "")).left(14)
			out["typed"] = bool(d.get("typed", false))
			return out
	return preset("Humano")


static func preset(race: String) -> Dictionary:
	var d: Dictionary = DEFAULTS[race].duplicate()
	d["race"] = race
	return full(d)


static func hero(i: int) -> Dictionary:
	var h: Dictionary = HEROES[i].duplicate()
	h.erase("name")
	h.erase("bio")
	return full(h)


static func random() -> Dictionary:
	var d := preset(RACES[randi() % RACES.size()])
	for k in SIZES:
		d[k] = randi() % int(SIZES[k])
	for k in ["acess", "aura2", "iris2", "aurat"]:
		if randf() < 0.75:
			d[k] = 0
	d["alt"] = 0
	d["peso"] = 0
	if randf() < 0.5:
		d["corpo"] = 0
	if d["sex"] == 1:
		d["beard"] = 0
		d["voice"] = 1 + randi() % 2
	return d


static func save(d: Dictionary) -> void:
	var f := FileAccess.open("user://personagem.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
