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
const HAIRS := ["Curto", "Juba", "Ventania", "Moicano", "Longo", "Rabo de cavalo", "Cristais", "Careca", "Franja", "Ondulado", "Coque", "Tranças", "Chama", "Topete", "Dois rabos", "Raspado", "Relâmpago", "Rebelde", "Leão", "Navalhado", "Fênix", "Samurai", "Trança de guerra", "Chanel", "Liso longo", "Desfiado", "Gatinha", "Repicado", "Maria-chiquinha", "Rabo alto", "Rabo alto solto", "Longo repicado", "Mullet", "Joãozinho", "Ondas", "Arrepiado", "Espetos", "Dois coques", "Trança única", "De lado", "Médio"]
const TAILS := ["Sem rabo", "Comprido", "Raposa", "Réptil", "Dragão", "Curto", "Dois rabos"]
# só o Hikarijin (Áureo) tem rabo, e é o dele: fino e comprido, ou cortado curto
static func rabo(d: Dictionary) -> int:
	if d.get("race", "") != "Áureo":
		return 0
	var r := int(d.get("tail", 1))
	return r if r in [0, 1, 5] else 1
const EXTRAS := ["Nada", "Orelhas", "Chifres curvos", "Chifres retos", "Barbatanas", "Coroa de pedra", "Orelhas de coelho", "Orelhas caídas", "Auréola", "Chifre único", "Antenas", "Chifres de carneiro", "Folhinha", "Coroa de flores", "Chifrinhos"]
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
const BROWS := ["Natural", "Grossa", "Fina", "Arqueada", "Reta", "Curta", "Pesada", "Reta grossa", "Reta fina", "Espada", "Cortada", "Arco alto", "Caída", "Brava", "Raio", "Farpada", "Redonda", "Sem sobrancelha"]
# desenho de cada uma: jeito do traço, [começo, fim, inclinação, arco] e [topo do arco, meia grossura no começo, meio e ponta], em milímetros
const BROW_TRACO := [[], [1, 15, 60, 5, 3.0, 0.62, 2.0, 2.3, 0.9], [1, 16, 60, 5, 3.2, 0.62, 0.55, 0.75, 0.3], [1, 15, 61, 3, 7.0, 0.66, 1.0, 1.45, 0.4], [1, 14, 60, 0, 0.0, 0.5, 1.6, 1.6, 1.2], [1, 15, 38, 2, 1.0, 0.5, 1.8, 2.0, 1.2], [1, 12, 62, -1, 1.0, 0.5, 3.0, 3.1, 1.7],
	[1, 13, 61, 0, 0.0, 0.5, 2.5, 2.5, 2.0], [1, 15, 61, 0, 0.0, 0.5, 0.85, 0.85, 0.6], [1, 13, 64, 13, 0.5, 0.7, 0.7, 2.3, 0.2], [2, 14, 60, 4, 2.0, 0.6, 1.6, 1.7, 0.7], [1, 17, 60, 1, 11.0, 0.52, 0.8, 1.2, 0.4], [1, 14, 60, -9, 2.0, 0.4, 1.2, 1.6, 0.6], [1, 11, 60, 12, 0.0, 0.5, 2.2, 1.7, 0.5],
	[3, 14, 61, 6, 0.0, 0.5, 1.2, 1.3, 0.5], [4, 14, 61, 7, 1.5, 0.6, 1.9, 2.4, 1.0], [5, 22, 42, 0, 0.0, 0.5, 4.2, 4.2, 4.2], [6, 14, 60, 0, 0.0, 0.5, 1.0, 1.0, 1.0]]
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
const FACE_MOLD := [[Vector4(0, 0, 0, 0), 0.0], [Vector4(0.013, 0.012, -0.005, 0.004), 0.0], [Vector4(-0.004, 0.014, 0.024, 0.0), 0.0], [Vector4(-0.010, -0.004, 0.003, -0.003), 0.0], [Vector4(-0.013, 0.004, 0.004, -0.003), 1.0], [Vector4(0.023, 0.016, -0.005, 0.0), 0.0], [Vector4(-0.003, 0.0035, -0.001, -0.001), 0.0], [Vector4(0.013, 0.006, -0.004, 0.002), 0.8]]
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
const IRIS := [Color(0.35, 0.22, 0.12), Color(0.2, 0.45, 0.9), Color(0.25, 0.7, 0.3), Color(0.95, 0.65, 0.12), Color(0.9, 0.15, 0.15), Color(0.6, 0.3, 0.9), Color(0.35, 0.95, 0.95), Color(0.1, 0.1, 0.13), Color(1.0, 0.45, 0.72), Color(1.0, 0.48, 0.10), Color(0.72, 0.78, 0.86), Color(0.72, 1.0, 0.20), Color(0.55, 0.36, 0.16), Color(0.10, 0.62, 0.62), Color(0.05, 0.22, 0.60), Color(0.62, 0.05, 0.22), Color(0.95, 0.90, 0.55), Color(0.50, 0.62, 0.42), Color(0.92, 0.92, 0.98), Color(0.32, 0.10, 0.45)]
const MARKS := ["Nenhuma", "Cicatriz no olho", "Listras", "Pintura de guerra", "Sardas", "Símbolo na testa", "Corte no nariz", "Garras na bochecha", "Corte na sobrancelha", "Pinta", "Trilha de lágrima", "Olho pintado", "Meia máscara", "Faixa na testa", "Flor no rosto"]
const SKINS := [Color(0.98, 0.8, 0.67), Color(0.94, 0.7, 0.53), Color(0.82, 0.57, 0.4), Color(0.63, 0.41, 0.28), Color(0.45, 0.29, 0.2), Color(0.3, 0.19, 0.14), Color(0.42, 0.64, 0.85), Color(0.35, 0.68, 0.62), Color(0.76, 0.66, 0.92), Color(0.86, 0.4, 0.36), Color(0.6, 0.6, 0.64), Color(0.93, 0.93, 0.97), Color(1.0, 0.88, 0.80), Color(0.99, 0.84, 0.74), Color(0.88, 0.64, 0.46), Color(0.74, 0.48, 0.32), Color(0.54, 0.34, 0.24), Color(0.22, 0.14, 0.12), Color(0.55, 0.80, 0.55), Color(0.95, 0.72, 0.80), Color(0.98, 0.82, 0.40), Color(0.30, 0.34, 0.52)]
const HAIRC := [Color(0.1, 0.09, 0.13), Color(0.36, 0.18, 0.1), Color(0.92, 0.75, 0.3), Color(0.9, 0.9, 0.96), Color(0.75, 0.15, 0.16), Color(0.2, 0.42, 0.85), Color(0.25, 0.85, 0.8), Color(0.9, 0.45, 0.7), Color(0.3, 0.65, 0.25), Color(0.5, 0.25, 0.75), Color(0.95, 0.5, 0.15), Color(0.5, 0.5, 0.55), Color(0.98, 0.90, 0.62), Color(0.42, 0.06, 0.14), Color(0.10, 0.18, 0.42), Color(0.60, 0.95, 0.72), Color(0.72, 0.62, 0.98), Color(0.70, 0.95, 0.15), Color(0.22, 0.13, 0.09), Color(0.55, 0.32, 0.16), Color(0.72, 0.50, 0.26), Color(0.80, 0.36, 0.16), Color(0.30, 0.30, 0.34), Color(0.98, 0.72, 0.80), Color(0.05, 0.32, 0.30), Color(0.96, 0.96, 0.90), Color(0.62, 0.10, 0.36), Color(0.24, 0.10, 0.34), Color(0.55, 0.78, 0.95), Color(1.0, 0.62, 0.42)]
const CUTS := ["Malha de faixa", "Colete aberto", "Regata", "Placas leves", "Traje de linhas", "Peito nu", "Túnica cruzada", "Macacão de viagem"]
const CLOTH := [Color(0.08, 0.42, 0.48), Color(0.62, 0.08, 0.14), Color(0.16, 0.2, 0.34), Color(0.93, 0.93, 0.96), Color(0.34, 0.2, 0.5), Color(0.2, 0.42, 0.22), Color(0.12, 0.13, 0.18), Color(0.45, 0.3, 0.2), Color(0.95, 0.75, 0.25), Color(0.85, 0.35, 0.55), Color(0.3, 0.75, 0.85), Color(0.55, 0.57, 0.62), Color(0.78, 0.66, 0.48), Color(0.6, 0.95, 0.4), Color(1.0, 0.45, 0.12), Color(0.95, 0.14, 0.16), Color(0.10, 0.38, 0.95), Color(0.66, 0.55, 0.95), Color(0.50, 0.92, 0.80), Color(1.0, 0.70, 0.60), Color(0.36, 0.38, 0.22), Color(0.80, 0.60, 0.20), Color(0.68, 0.34, 0.22), Color(0.40, 0.52, 0.64), Color(0.95, 0.90, 0.78), Color(0.24, 0.25, 0.28), Color(0.36, 0.10, 0.14), Color(0.14, 0.26, 0.20), Color(0.82, 0.74, 0.62), Color(0.30, 0.36, 0.44), Color(0.44, 0.24, 0.36), Color(0.58, 0.28, 0.14), Color(0.10, 0.28, 0.32), Color(0.58, 0.54, 0.38), Color(0.70, 0.80, 0.86), Color(0.62, 0.70, 0.56), Color(0.86, 0.66, 0.68), Color(0.05, 0.05, 0.07), Color(0.28, 0.20, 0.16), Color(0.75, 0.55, 0.40)]
const CLOTHN := ["Petróleo", "Vinho", "Marinho", "Branco", "Roxo", "Mata", "Grafite", "Couro", "Ouro", "Rosa", "Céu", "Aço", "Areia", "Limão", "Laranja", "Vermelho", "Azulão", "Lavanda", "Menta", "Pêssego", "Oliva", "Mostarda", "Terracota", "Jeans claro", "Creme", "Chumbo", "Bordô", "Pinheiro", "Linho", "Ardósia", "Ameixa", "Ferrugem", "Lagoa", "Cáqui", "Gelo", "Sálvia", "Rosa antigo", "Preto", "Café", "Camelo"]
const ACCS := ["Nada", "Capa curta", "Cachecol", "Ombreiras", "Faixa na testa", "Manto de um ombro", "Mochila", "Capa longa", "Asas de pena", "Asas de morcego", "Espada nas costas", "Laço nas costas", "Bandeira nas costas", "Cachecol longo"]
const ACESS := ["Nada", "Óculos de piloto", "Colar de contas", "Óculos escuros", "Máscara", "Chapéu de palha", "Brincos", "Pano no rosto", "Fones", "Tiara", "Tapa-olho", "Colar de presas", "Viseira", "Argolas", "Curativo", "Palito na boca", "Chapéu de bruxo", "Boina", "Coroa", "Máscara de raposa", "Monóculo", "Flor no cabelo", "Fita no cabelo", "Gorro", "Boné", "Óculos redondos", "Óculos de grau", "Piercing", "Capuz"]
const FIGHTS := ["Equilibrado", "Só punhos", "Só pernas", "Pesado"]
const STANDS := ["Solto", "Braços cruzados", "Mão na cintura", "Em guarda", "Flutuando"]
const FLIGHTS := ["Clássico", "Punho na frente", "Braços cruzados", "Deitado de costas"]
const QUEDAS := ["Paraquedista", "Braços cruzados", "Relaxando", "Mergulho", "Pernas cruzadas", "Largado", "Cambalhota", "Soneca", "Trono", "Pião", "Sorteio"]
const CHEERS := ["Nada", "Braço no alto", "Reverência", "Braços cruzados", "Dança", "Risada", "Medita", "Provoca"]
const BEARDS := ["Sem barba", "Por fazer", "Cavanhaque", "Cheia", "Bigode"]
const HEIGHTS := ["Baixo", "Médio", "Alto"]
const VOICES := ["Grave", "Média", "Aguda"]
const AURAS := [Color(1.0, 0.8, 0.12), Color(0.25, 0.65, 1.0), Color(1.0, 0.25, 0.18), Color(0.3, 1.0, 0.55), Color(0.8, 0.35, 1.0), Color(1.0, 0.48, 0.08), Color(0.92, 0.72, 0.46), Color(1.0, 0.42, 0.75), Color(0.90, 0.95, 1.0), Color(0.15, 0.95, 0.90), Color(0.72, 0.02, 0.10), Color(0.30, 0.22, 0.95), Color(0.55, 1.0, 0.10), Color(1.0, 0.62, 0.62), Color(0.45, 0.85, 1.0), Color(0.98, 0.95, 0.62), Color(0.55, 0.10, 0.75), Color(0.20, 0.55, 0.45)]
const AURA_NAMES := ["Dourada", "Azul", "Vermelha", "Verde", "Roxa", "Brasa", "Areia", "Rosa", "Branca", "Turquesa", "Sangue", "Meia-noite", "Limão", "Coral", "Gelo", "Luar", "Uva", "Musgo"]
const AURA_KINDS := ["Chama", "Com raios", "Com brasas"]
const DEFAULTS := {
	"Humano": {"build": 1, "height": 1, "hair": 0, "hairc": 1, "skin": 0, "eyes": 0, "iris": 0, "marks": 0, "beard": 0, "extra": 0, "cut": 0, "c1": 0, "c2": 2, "c3": 8, "tail": 0, "acc": 0, "aura": 1, "voice": 1},
	"Áureo": {"build": 2, "height": 1, "hair": 1, "hairc": 3, "skin": 2, "eyes": 1, "iris": 3, "marks": 0, "beard": 0, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "tail": 1, "acc": 0, "aura": 2, "voice": 1},
	"Cristalino": {"build": 1, "height": 1, "hair": 6, "hairc": 6, "skin": 6, "eyes": 2, "iris": 6, "marks": 0, "beard": 0, "extra": 0, "cut": 4, "c1": 2, "c2": 10, "c3": 3, "tail": 0, "acc": 0, "aura": 3, "voice": 1},
	"Ferino": {"build": 1, "height": 1, "hair": 2, "hairc": 4, "skin": 3, "eyes": 4, "iris": 2, "marks": 2, "beard": 0, "extra": 1, "cut": 1, "c1": 5, "c2": 7, "c3": 8, "tail": 0, "acc": 0, "aura": 0, "voice": 1},
	"Rochoso": {"build": 3, "height": 2, "hair": 7, "hairc": 11, "skin": 10, "eyes": 5, "iris": 3, "marks": 0, "beard": 0, "extra": 0, "cut": 5, "c1": 7, "c2": 6, "c3": 13, "tail": 0, "acc": 3, "aura": 0, "voice": 0},
	"Abissal": {"build": 1, "height": 1, "hair": 4, "hairc": 5, "skin": 7, "eyes": 3, "iris": 6, "marks": 2, "beard": 0, "extra": 4, "cut": 4, "c1": 0, "c2": 2, "c3": 10, "tail": 0, "acc": 0, "aura": 1, "voice": 1},
	"Astral": {"build": 0, "height": 2, "hair": 12, "hairc": 9, "skin": 8, "eyes": 2, "iris": 5, "marks": 5, "beard": 0, "extra": 2, "cut": 6, "c1": 3, "c2": 4, "c3": 9, "tail": 0, "acc": 1, "aura": 4, "voice": 2},
	"Autômato": {"build": 2, "height": 1, "hair": 15, "hairc": 11, "skin": 11, "eyes": 2, "iris": 4, "marks": 1, "beard": 0, "extra": 0, "cut": 3, "c1": 11, "c2": 6, "c3": 10, "tail": 0, "acc": 0, "aura": 1, "voice": 0},
}
# heróis originais, prontos para jogar
const HEROES := [
	{"name": "Kairo", "bio": "Mensageiro das estradas altas. Rápido, teimoso, ri na hora errada.", "race": "Humano", "brows": 0, "nose": 1, "mouth": 3, "mood": 5, "build": 1, "height": 1, "hair": 13, "hairc": 5, "skin": 2, "eyes": 1, "iris": 1, "marks": 0, "beard": 0, "extra": 0, "cut": 1, "c1": 2, "c2": 6, "c3": 10, "tail": 0, "acc": 4, "aura": 1, "voice": 1},
	{"name": "Nara", "bio": "Rastreadora do deserto de Rubra. Nunca perdeu uma trilha.", "sex": 1, "race": "Ferino", "brows": 3, "nose": 0, "mouth": 1, "mood": 1, "build": 1, "height": 0, "hair": 14, "hairc": 7, "skin": 3, "eyes": 4, "iris": 3, "marks": 3, "beard": 0, "extra": 1, "cut": 2, "c1": 12, "c2": 7, "c3": 8, "tail": 0, "acc": 0, "aura": 2, "voice": 2},
	{"name": "Dorn", "bio": "Pedreiro que derrubou uma avalanche com os ombros.", "race": "Rochoso", "brows": 6, "nose": 2, "mouth": 3, "mood": 3, "build": 3, "height": 2, "hair": 7, "hairc": 11, "skin": 10, "eyes": 3, "iris": 0, "marks": 0, "beard": 0, "extra": 0, "cut": 5, "c1": 7, "c2": 11, "c3": 3, "tail": 0, "acc": 3, "aura": 3, "voice": 0},
	{"name": "Lyss", "bio": "Cartógrafa. Desenha estrelas que ainda não nasceram.", "sex": 1, "race": "Astral", "brows": 2, "nose": 0, "mouth": 1, "mood": 0, "build": 0, "height": 2, "hair": 9, "hairc": 9, "skin": 8, "eyes": 6, "iris": 5, "marks": 9, "beard": 0, "extra": 2, "cut": 6, "c1": 4, "c2": 3, "c3": 8, "tail": 0, "acc": 5, "aura": 4, "voice": 2},
	{"name": "Bento", "bio": "Ferreiro aposentado. Voltou por causa da neta.", "race": "Humano", "brows": 1, "nose": 4, "mouth": 0, "mood": 2, "build": 2, "height": 1, "hair": 3, "hairc": 3, "skin": 4, "eyes": 1, "iris": 3, "marks": 1, "beard": 3, "extra": 0, "cut": 3, "c1": 11, "c2": 7, "c3": 1, "tail": 0, "acc": 0, "aura": 0, "voice": 0},
	{"name": "Iara-7", "bio": "Acordou numa oficina vazia, com uma flor na mão.", "sex": 1, "race": "Autômato", "brows": 5, "nose": 0, "mouth": 2, "mood": 6, "build": 1, "height": 1, "hair": 8, "hairc": 6, "skin": 11, "eyes": 2, "iris": 6, "marks": 1, "beard": 0, "extra": 0, "cut": 4, "c1": 3, "c2": 9, "c3": 6, "tail": 0, "acc": 6, "aura": 1, "voice": 2},
	{"name": "Akemi", "bio": "Entrega cartas que ninguém teve coragem de mandar.", "race": "Humano", "sex": 1, "voice": 2, "base": 1, "rosto": 0, "face": 6, "corpo": 1, "build": 1, "height": 1, "hair": 24, "hairc": 13, "tipc": 5, "skin": 12, "eyes": 6, "iris": 3, "brows": 3, "nose": 0, "mouth": 2, "mood": 0, "marks": 9, "beard": 0, "extra": 0, "acess": 21, "acc": 0, "tail": 0, "cut": 0, "cima": 11, "est": 2, "baixo": 4, "pes": 1, "aba": 2, "cinto": 2, "c1": 26, "c2": 24, "c3": 21, "b1": 38, "s1": 38, "batom": 2, "aura": 2},
	{"name": "Raiko", "bio": "Perdeu todas as lutas até os doze anos. Contou cada uma.", "race": "Áureo", "sex": 0, "voice": 1, "base": 1, "rosto": 1, "face": 3, "corpo": 0, "build": 2, "height": 2, "hair": 35, "hairc": 12, "tipc": 11, "skin": 13, "eyes": 1, "iris": 6, "brows": 6, "nose": 1, "mouth": 3, "mood": 1, "marks": 8, "beard": 0, "extra": 0, "acess": 0, "acc": 13, "tail": 1, "cut": 0, "cima": 15, "est": 8, "baixo": 4, "pes": 0, "cinto": 2, "luva": 4, "luvac": 25, "c1": 37, "c2": 21, "c3": 24, "b1": 26, "s1": 38, "aura": 0},
	{"name": "Mochi", "bio": "Pequena, educada, e já derrubou uma ponte sem querer.", "race": "Ferino", "sex": 1, "voice": 2, "base": 1, "rosto": 1, "face": 5, "corpo": 2, "build": 0, "height": 0, "hair": 37, "hairc": 23, "tipc": 26, "skin": 0, "eyes": 3, "iris": 8, "brows": 5, "nose": 0, "mouth": 2, "mood": 6, "marks": 0, "beard": 0, "extra": 6, "acess": 0, "acc": 11, "tail": 0, "cut": 0, "cima": 4, "est": 0, "baixo": 3, "pes": 2, "c1": 24, "c2": 36, "c3": 36, "b1": 31, "s1": 25, "luva": 0, "batom": 3, "pupila": 6, "aura": 7},
	{"name": "Caetano", "bio": "Pescador. Diz que o mar deve dinheiro a ele.", "race": "Humano", "sex": 0, "voice": 0, "base": 1, "rosto": 0, "face": 2, "corpo": 0, "build": 2, "height": 2, "hair": 32, "hairc": 18, "skin": 16, "eyes": 7, "iris": 12, "brows": 1, "nose": 2, "mouth": 3, "mood": 3, "marks": 0, "beard": 3, "extra": 0, "acess": 5, "acc": 0, "tail": 0, "cut": 0, "cima": 15, "est": 4, "baixo": 2, "pes": 3, "cinto": 2, "luva": 4, "luvac": 29, "c1": 24, "c2": 32, "c3": 22, "b1": 34, "aura": 9},
	{"name": "Selka", "bio": "Guarda da neve. Fala pouco, mas já corrigiu um mapa inteiro.", "race": "Cristalino", "sex": 1, "voice": 1, "base": 1, "rosto": 2, "face": 3, "corpo": 1, "build": 1, "height": 2, "hair": 38, "hairc": 28, "tipc": 4, "skin": 11, "eyes": 5, "iris": 18, "brows": 2, "nose": 1, "mouth": 0, "mood": 4, "marks": 10, "beard": 0, "extra": 0, "acess": 0, "acc": 7, "tail": 0, "cut": 0, "cima": 16, "est": 13, "baixo": 5, "pes": 0, "aba": 2, "cinto": 1, "luva": 1, "luvac": 35, "c1": 29, "c2": 34, "c3": 24, "b1": 26, "s1": 25, "batom": 8, "aura": 14},
	{"name": "Zeca Trovão", "bio": "Roadie de uma banda que não existe mais. Continua carregando a caixa.", "race": "Humano", "sex": 0, "voice": 1, "base": 1, "rosto": 1, "face": 0, "corpo": 1, "build": 1, "height": 1, "hair": 34, "hairc": 24, "tipc": 7, "skin": 15, "eyes": 8, "iris": 9, "brows": 3, "nose": 3, "mouth": 1, "mood": 5, "marks": 0, "beard": 2, "extra": 0, "acess": 8, "acc": 0, "tail": 0, "cut": 0, "cima": 4, "est": 17, "baixo": 0, "pes": 2, "c1": 25, "c2": 31, "c3": 21, "b1": 24, "s1": 22, "aura": 5},
	{"name": "Vesna", "bio": "Costura asas. As dela foram as primeiras que deram certo.", "race": "Astral", "sex": 1, "voice": 2, "base": 1, "rosto": 0, "face": 0, "corpo": 0, "build": 1, "height": 1, "hair": 33, "hairc": 25, "tipc": 17, "skin": 13, "eyes": 0, "iris": 5, "brows": 0, "nose": 0, "mouth": 1, "mood": 1, "marks": 14, "beard": 0, "extra": 8, "acess": 0, "acc": 8, "tail": 0, "cut": 0, "cima": 9, "est": 7, "baixo": 1, "pes": 1, "luva": 5, "luvac": 25, "c1": 14, "c2": 34, "c3": 24, "b1": 35, "b2": 25, "s1": 25, "est2": 7, "batom": 1, "aura": 15},
	{"name": "Kuro", "bio": "Ladrão de guarda-chuva. Devolve quando para de chover.", "race": "Humano", "sex": 0, "voice": 1, "base": 1, "rosto": 0, "face": 6, "corpo": 1, "build": 1, "height": 1, "hair": 40, "hairc": 0, "mechas": 4, "skin": 12, "eyes": 5, "iris": 4, "brows": 2, "nose": 0, "mouth": 0, "mood": 4, "marks": 0, "beard": 0, "extra": 0, "acess": 4, "acc": 10, "tail": 0, "cut": 0, "cima": 14, "est": 0, "baixo": 0, "pes": 1, "aba": 2, "cinto": 3, "luva": 2, "luvac": 38, "c1": 37, "c2": 26, "c3": 15, "b1": 26, "s1": 38, "pupila": 1, "aura": 10},
]
const DESENHOS := ["Círculo", "Anel", "Quadrado", "Losango", "Triângulo", "Escudo", "Estrela", "Estrela do norte", "Sol", "Lua", "Raio", "Chama", "Gota", "Onda", "Montanha", "Nuvem", "Cerejeira", "Folha", "Bambu", "Lótus", "Asa", "Asas", "Pena", "Garra", "Olho", "Caveira", "Espada", "Espadas", "Tridente", "Âncora", "Coroa", "Chave", "Dragão", "Serpente", "Lobo", "Raposa", "Gato", "Garça", "Carpa", "Borboleta", "Tribal", "Tribal largo", "Tribal de sol", "Espiral", "Selo", "Circuito", "Teia", "Rosa dos ventos", "Faixa", "Faixas finas", "Zigue-zague", "Corrente", "Pontos", "Escamas", "Espinhos", "Trança", "Cicatriz", "Cicatriz em X", "Marca de garra", "Costura", "Queimadura", "Furo de bala", "Rachadura", "Raio na pele"]
const LUGARES := ["Peito esquerdo", "Peito direito", "Peito inteiro", "Barriga", "Costas", "Lombar", "Ombro esquerdo", "Ombro direito", "Braço esquerdo", "Braço direito", "Antebraço esquerdo", "Antebraço direito", "Nuca", "Perna esquerda", "Perna direita"]
const EMBLUG := ["Sem emblema", "Peito esquerdo", "Peito inteiro", "Costas", "Ombros", "Peito e costas"]
const TATUS := 5         # tatuagens e cicatrizes ao mesmo tempo
const EMBS := 3          # camadas do emblema
const MEDIDA := ["b_b", "b_p", "b_c", "b_n", "b_o", "b_m", "tom"]     # braço, peito, cintura, perna, ombro, mão, tom da voz
# as chaves de cada tatuagem (t1..t5) e de cada camada do emblema (e1..e3): desenho, lugar, cor, tamanho, giro
static func _tinta_chaves() -> Dictionary:
	var r := {"el": 6, "acess2": 28, "sob_v": 2}
	for i in TATUS:
		r.merge({"t%d" % (i + 1): 65, "t%dl" % (i + 1): 15, "t%dc" % (i + 1): 41, "t%dt" % (i + 1): 11, "t%dg" % (i + 1): 25})
	for i in EMBS:
		r.merge({"e%d" % (i + 1): 65, "e%dc" % (i + 1): 41, "e%dt" % (i + 1): 11, "e%dg" % (i + 1): 25})
	for k in MEDIDA:
		r[k] = 11
	return r
static var TINTA: Dictionary = _tinta_chaves()
static func tinta_padrao(k: String) -> int:
	if k in MEDIDA or k.length() == 3 and k.ends_with("t"):
		return 5
	return 12 if k.length() == 3 and k.ends_with("g") else 0
const AJUSTE := ["o_l", "o_a", "o_g", "o_d", "o_y", "r_b", "r_m", "r_q", "r_l", "n_l", "n_c", "n_p", "b_l", "b_a", "s_g", "s_a", "s_i"]      # 0 a 10, 5 no meio
const BATOM := [Color(0.80, 0.40, 0.40), Color(0.85, 0.20, 0.26), Color(0.90, 0.42, 0.55), Color(0.55, 0.10, 0.22), Color(0.72, 0.36, 0.26), Color(0.45, 0.16, 0.50), Color(0.12, 0.10, 0.16), Color(0.20, 0.45, 0.80), Color(0.95, 0.70, 0.30)]
const SIZES := {"corpo": 6, "alt": 211, "peso": 181, "luta": 4, "parado": 5, "voo": 4, "queda": 11, "festa": 8, "acess": 29, "aura2": 19, "aurat": 3, "iris2": 21, "sex": 2, "face": 8, "build": 4, "height": 3, "hair": 41, "tipc": 31, "hairc": 30, "skin": 22, "eyes": 10, "brows": 18, "nose": 5, "mouth": 4, "mood": 8, "iris": 20, "marks": 15, "beard": 5, "extra": 15, "cut": 8, "c1": 40, "c2": 40, "c3": 40, "tail": 7, "acc": 14, "aura": 18, "voice": 3, "base": 2, "rosto": 6, "cabeca": 4, "faixa": 2, "aba": 3, "luva": 6, "luvac": 41, "cinto": 4, "orelha": 3, "o_l": 11, "o_a": 11, "o_g": 11, "o_d": 11, "o_y": 11, "r_b": 11, "r_m": 11, "r_q": 11, "r_l": 11, "n_l": 11, "n_c": 11, "n_p": 11, "b_l": 11, "b_a": 11, "s_g": 11, "s_a": 11, "s_i": 11, "cima": 18, "baixo": 9, "pes": 4, "pescoco": 3, "est": 18, "est2": 18, "b1": 41, "b2": 41, "s1": 41, "sobcor": 31, "mechas": 31, "pupila": 8, "batom": 9, "sombra": 9}


# nomes das peças do criador
const SKINN := ["Clara", "Bege", "Morena", "Parda", "Marrom", "Negra", "Azul", "Verde-água", "Lilás", "Vermelha", "Pedra", "Branca", "Porcelana", "Pêssego", "Mel", "Canela", "Cacau", "Noite", "Verde", "Rosa", "Dourada", "Índigo"]
const HAIRCN := ["Preto", "Castanho", "Loiro", "Prata", "Vermelho", "Azul", "Turquesa", "Rosa", "Verde", "Roxo", "Laranja", "Cinza", "Platina", "Vinho", "Marinho", "Menta", "Lavanda", "Limão", "Café", "Avelã", "Mel", "Ruivo", "Grafite", "Rosa-bebê", "Petróleo", "Marfim", "Amora", "Uva", "Gelo", "Coral"]
const IRISN := ["Castanho", "Azul", "Verde", "Dourado", "Vermelho", "Violeta", "Ciano", "Preto", "Rosa", "Laranja", "Prata", "Limão", "Avelã", "Petróleo", "Marinho", "Rubi", "Creme", "Musgo", "Branco", "Uva"]
const BATOMN := ["Nenhum", "Vermelho", "Rosa", "Vinho", "Terra", "Roxo", "Preto", "Azul", "Dourado"]
const ROSTOS := ["Traço 1", "Traço 2", "Traço 3"]
const CABECAS := ["Pequena", "Normal", "Grande", "Cabeçuda"]
const CIMAS := ["Sem camisa", "Blusa comprida", "Vestido", "Colete e camisa", "Moletom", "Blusa curta", "Decotada", "Ombro de fora", "Colete aberto", "Vestido de alça", "Blusa curtinha", "Camisa comprida", "Camisa dobrada", "Camiseta", "Gola V comprida", "Gola V larga", "Malha colada", "Faixa no peito"]
const BAIXOS := ["Calça", "Saia", "Bermuda", "Saia curta", "Calça dobrada", "Malha colada", "Short colado", "Calça bufante", "Bermuda bufante"]
const PESN := ["Bota", "Sapatilha", "Tênis", "Descalço"]
const PESCOCOS := ["Nada", "Laço", "Gravata"]
const ESTAMPAS := ["Lisa", "Barrado", "Quimono", "Metade e metade", "Listras deitadas", "Listras em pé", "Xadrez", "Degradê", "Labareda", "Bolinhas", "Faixa cruzada", "Faixa no meio", "Escamas de onda", "Losangos", "Estrelas e flores", "Camuflada", "Quadriculada", "Ziguezague"]
const PUPILAS := ["Do olho", "Fenda", "Anel", "Estrela", "Cruz", "Sem pupila", "Coração", "Espiral"]
const ABAS := ["Nada", "Fechada", "Aberta na frente"]
const LUVAS := ["Nada", "Luva inteira", "Sem dedos", "Braçadeira", "Faixas no braço", "Luva comprida"]
const CINTOS := ["Nada", "Fivela", "Faixa larga", "Com bolsas"]
const ORELHAS := ["Normal", "Pontuda", "De elfo"]
const SIMNAO := ["Não", "Sim"]
const SO_ANTIGO := ["Chama", "Fênix", "Cristais", "Moicano", "Tranças", "Trança de guerra", "Curto", "Juba", "Ventania", "Longo", "Rabo de cavalo", "Franja", "Ondulado", "Dois rabos", "Rebelde", "Relâmpago", "Navalhado", "Leão", "Samurai", "Topete"]
# conjunto pronto: veste tudo de uma vez, sem mexer no rosto
const CONJUNTOS := [
	{"n": "Viajante", "cima": 12, "est": 11, "baixo": 4, "pes": 0, "cinto": 3, "luva": 4, "c1": 24, "c2": 27, "c3": 21, "b1": 39, "s1": 39, "luvac": 40},
	{"n": "Quimono de treino", "cima": 11, "est": 2, "baixo": 7, "pes": 3, "cinto": 2, "luva": 4, "c1": 3, "c2": 2, "c3": 1, "b1": 3, "luvac": 4},
	{"n": "Mestre da montanha", "cima": 11, "est": 2, "baixo": 0, "pes": 1, "aba": 1, "cinto": 2, "c1": 25, "c2": 37, "c3": 21, "b1": 38, "s1": 38},
	{"n": "Escolar", "cima": 3, "est": 0, "baixo": 0, "pes": 0, "pescoco": 2, "c1": 2, "c2": 24, "c3": 26, "b1": 26, "s1": 39},
	{"n": "Escolar de saia", "cima": 3, "est": 0, "baixo": 1, "est2": 16, "pes": 0, "pescoco": 1, "c1": 2, "c2": 24, "c3": 26, "b1": 3, "b2": 27, "s1": 39},
	{"n": "Rua", "cima": 4, "est": 0, "baixo": 0, "pes": 2, "c1": 25, "c2": 5, "c3": 24, "b1": 24, "s1": 25},
	{"n": "Rua colorida", "cima": 4, "est": 3, "baixo": 2, "pes": 2, "c1": 21, "c2": 29, "c3": 24, "b1": 26, "s1": 22},
	{"n": "Atleta", "cima": 13, "est": 10, "baixo": 2, "est2": 1, "pes": 2, "luva": 3, "c1": 1, "c2": 24, "c3": 21, "b1": 26, "b2": 25, "s1": 25, "luvac": 25},
	{"n": "Sombra", "cima": 16, "est": 0, "baixo": 5, "pes": 1, "cinto": 3, "luva": 2, "acc": 13, "c1": 37, "c2": 26, "c3": 25, "b1": 38, "s1": 38, "luvac": 26},
	{"n": "Lutador livre", "cima": 0, "est": 0, "baixo": 7, "est2": 0, "pes": 3, "cinto": 2, "luva": 4, "c1": 15, "c2": 21, "c3": 24, "b1": 38, "b2": 16, "luvac": 25},
	{"n": "Festa da vila", "cima": 2, "est": 14, "baixo": 1, "pes": 1, "pescoco": 1, "c1": 26, "c2": 36, "c3": 21, "b1": 27, "s1": 27},
	{"n": "Casaco longo", "cima": 11, "est": 1, "baixo": 0, "pes": 0, "aba": 2, "cinto": 1, "luva": 1, "c1": 25, "c2": 29, "c3": 21, "b1": 38, "s1": 38, "luvac": 38},
	{"n": "Marinheiro", "cima": 13, "est": 4, "baixo": 4, "pes": 1, "pescoco": 1, "c1": 24, "c2": 2, "c3": 1, "b1": 3, "s1": 3},
	{"n": "Oficina", "cima": 14, "est": 0, "baixo": 0, "pes": 0, "cinto": 3, "luva": 5, "c1": 23, "c2": 25, "c3": 31, "b1": 26, "s1": 39, "luvac": 40},
	{"n": "Inverno", "cima": 4, "est": 13, "baixo": 0, "pes": 0, "luva": 1, "acc": 2, "c1": 26, "c2": 24, "c3": 24, "b1": 26, "s1": 39, "luvac": 25},
	{"n": "Verão", "cima": 15, "est": 14, "baixo": 2, "pes": 1, "c1": 32, "c2": 34, "c3": 21, "b1": 25, "s1": 39},
	{"n": "Dançarina", "cima": 17, "est": 0, "baixo": 1, "est2": 7, "pes": 3, "luva": 5, "c1": 30, "c2": 36, "c3": 21, "b1": 31, "b2": 37, "luvac": 31},
	{"n": "Nobre", "cima": 11, "est": 11, "baixo": 0, "pes": 0, "aba": 2, "cinto": 2, "acc": 5, "c1": 26, "c2": 24, "c3": 21, "b1": 25, "s1": 38},
	{"n": "Areia", "cima": 6, "est": 0, "baixo": 4, "pes": 1, "cinto": 2, "luva": 4, "acc": 2, "c1": 28, "c2": 22, "c3": 22, "b1": 34, "s1": 39, "luvac": 29},
	{"n": "Onda do mar", "cima": 11, "est": 12, "baixo": 4, "pes": 1, "cinto": 2, "c1": 32, "c2": 34, "c3": 24, "b1": 33, "s1": 39},
]
# combinação de cor que conversa: principal, segunda, detalhe, de baixo, sapato
const PALETAS := [[24, 27, 21, 38, 39], [28, 22, 31, 39, 39], [35, 24, 20, 34, 39], [29, 24, 22, 26, 38], [26, 28, 21, 39, 38], [27, 33, 21, 26, 39], [23, 24, 26, 3, 39], [30, 36, 24, 26, 39], [33, 38, 22, 40, 39], [32, 28, 21, 26, 38], [21, 38, 24, 3, 39], [22, 24, 32, 26, 39], [36, 24, 30, 31, 39], [34, 2, 22, 3, 26], [20, 28, 22, 40, 39], [25, 21, 24, 38, 38], [39, 35, 24, 33, 38], [2, 24, 1, 26, 39]]
static func pinta(d: Dictionary, h: int) -> void:
	var p: Array = PALETAS[absi(h) % PALETAS.size()]
	d["c1"] = p[0]
	d["c2"] = p[1]
	d["c3"] = p[2]
	d["b1"] = p[3]
	d["b2"] = p[1] + 1
	d["s1"] = p[4]


static func conjunto(d: Dictionary, i: int) -> void:
	var c: Dictionary = CONJUNTOS[posmod(i, CONJUNTOS.size())]
	for k in ["cima", "baixo", "pes", "est", "est2", "aba", "cinto", "luva", "luvac", "pescoco", "faixa", "b1", "b2", "s1", "c1", "c2", "c3"]:
		d[k] = int(c.get(k, 0))
		d.erase(k + "_x")
	if c.has("acc"):
		d["acc"] = c["acc"]
	if int(d.get("sex", 0)) == 1 and d["cima"] == 0:
		d["cima"] = 17


# cor livre: a pessoa mistura a sua, e ela vale mais que a da lista
const CORES := {"skin": 0, "hairc": 1, "tipc": 2, "mechas": 2, "sobcor": 2, "iris": 3, "iris2": 4, "c1": 5, "c2": 5, "c3": 5, "b1": 6, "b2": 6, "s1": 6, "luvac": 6, "batom": 7, "sombra": 7}
static func lista(k: String) -> Array:
	if not CORES.has(k):
		return CLOTH      # cores da tinta e do emblema
	return [SKINS, HAIRC, HAIRC, IRIS, IRIS, CLOTH, CLOTH, BATOM][CORES[k]]


# verdadeiro quando a cor foi escolhida (nas que podem ficar no automático)
static func tem(d: Dictionary, k: String) -> bool:
	return d.has(k + "_x") or int(d.get(k, 0)) > 0 or CORES[k] in [0, 1, 3, 5]


static func cor(d: Dictionary, k: String, senao := Color.BLACK) -> Color:
	if d.has(k + "_x"):
		return Color.html(str(d[k + "_x"]))
	var i: int = int(d.get(k, 0))
	if not CORES.has(k) or CORES[k] in [2, 4, 6]:
		if i == 0:
			return senao
		i -= 1
	var l := lista(k)
	return l[posmod(i, l.size())]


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
	if int(d.get("alt", 0)) >= (140 if not d.has("kid") else 100):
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


# veste quem ainda só tinha a roupa antiga: a mesma pessoa cai sempre com a mesma roupa
static func traje(d: Dictionary) -> void:
	d.erase("auto")
	d["base"] = 1
	var h: int = absi(hash("%d,%d,%d,%d,%d" % [d.get("hair", 0), d.get("hairc", 0), d.get("skin", 0), d.get("c1", 0), d.get("eyes", 0)]))
	var fem: bool = int(d["sex"]) == 1
	var pk := func(l: Array, k: int): return l[(h / k) % l.size()]
	var cut: int = int(d.get("cut", 0))
	d["rosto"] = h % 6
	d["est"] = 0
	d["est2"] = 0
	match cut:
		0:
			d["cima"] = 12 if not fem else pk.call([5, 12, 10], 7)
			d["est"] = pk.call([0, 4, 11, 1], 11)
		1:
			d["cima"] = 14 if not fem else 6
			d["est"] = pk.call([0, 1], 11)
		2:
			d["cima"] = 13 if not fem else 5
			d["est"] = pk.call([0, 1, 11, 10], 11)
		3:
			d["cima"] = 3 if h % 2 == 0 else 11
			d["cinto"] = 2
			d["luva"] = 3
			d["est"] = 0
		4:
			d["cima"] = 16
			d["est"] = pk.call([1, 13, 10], 11)
			d["luva"] = 1
		5:
			d["cima"] = 0 if not fem else 17
			d["cinto"] = 1
		6:
			d["cima"] = 11 if not fem else 1
			d["est"] = 2
			d["faixa"] = 1 if h % 3 == 0 else 0
		_:
			d["cima"] = 8 if h % 2 == 0 else 4
			d["est"] = pk.call([0, 7, 16], 11)
			d["cinto"] = 3
	d["baixo"] = pk.call([0, 0, 2, 4] if not fem else [0, 1, 1, 3, 4, 2], 13)
	if cut == 5:
		d["baixo"] = 7 if not fem else 8
		d["luva"] = 4
		d["luvac"] = 25
		d["cinto"] = 2
		d["faixa"] = 1
		d["b1"] = 8
	if fem and cut in [6, 7] and h % 3 == 1:
		d["cima"] = 2
	if int(d["cima"]) in [2, 9] and int(d["baixo"]) in [0, 4]:
		d["baixo"] = 5
	d["pes"] = pk.call([0, 2, 2, 1] if not fem else [0, 1, 2], 17)
	if cut == 5 and not fem:
		d["pes"] = 3
	d["b1"] = int(d.get("c2", 0)) + 1 if cut != 5 else 8
	d["b2"] = int(d.get("c3", 0)) + 1
	d["s1"] = [7, 8, 4, 0][(h / 19) % 4]
	# penteado antigo que não assenta na cabeça nova vira o parente mais próximo
	var troca := {"Curto": ["Repicado", "Joãozinho"], "Juba": ["Longo repicado", "Ondas"], "Ventania": ["Desfiado", "Ondas"], "Longo": ["Longo repicado", "Liso longo"], "Rabo de cavalo": ["Rabo alto solto", "Rabo alto"], "Franja": ["Médio", "Chanel"], "Ondulado": ["Mullet", "Ondas"], "Dois rabos": ["De lado", "Maria-chiquinha"], "Rebelde": ["Arrepiado", "Joãozinho"], "Relâmpago": ["Espetos", "Desfiado"], "Navalhado": ["De lado", "Chanel"], "Leão": ["Mullet", "Ondas"], "Samurai": ["Rabo alto solto", "Rabo alto"], "Chama": ["Arrepiado", "Maria-chiquinha"], "Fênix": ["Espetos", "Ondas"], "Cristais": ["Desfiado", "Dois coques"], "Moicano": ["Mullet", "Rabo alto"], "Tranças": ["Longo repicado", "Trança única"], "Trança de guerra": ["Rabo alto solto", "Trança única"], "Topete": ["Arrepiado", "Joãozinho"]}
	var hn: String = HAIRS[int(d.get("hair", 0))]
	if troca.has(hn):
		d["hair"] = HAIRS.find(troca[hn][1 if fem else 0])
	d["cabeca"] = 2 if d.has("kid") else 1
	if int(d.get("beard", 0)) == 0 and not fem and h % 7 == 3 and not d.has("kid"):
		d["beard"] = 1


static func full(d: Dictionary) -> Dictionary:
	if not d.has("base"):
		d["base"] = 1
		d["auto"] = 1
	var by_race: Dictionary = {"Humano": [0, 1, 0, 0], "Áureo": [1, 3, 0, 1], "Cristalino": [2, 1, 2, 4], "Ferino": [1, 0, 3, 5], "Rochoso": [6, 2, 3, 2], "Abissal": [3, 0, 1, 0], "Astral": [2, 1, 2, 4], "Autômato": [4, 0, 2, 4]}
	var v: Array = by_race.get(d.get("race", "Humano"), [0, 1, 0, 0])
	for k in ["acess", "aura2", "aurat", "iris2", "luta", "parado", "voo", "queda", "festa", "corpo", "alt", "peso", "base", "rosto", "cima", "baixo", "pes", "pescoco", "est", "est2", "b1", "b2", "s1", "sobcor", "mechas", "pupila", "batom", "sombra", "faixa", "aba", "luva", "luvac", "cinto", "orelha"]:
		if not d.has(k):
			d[k] = 0
	for k in AJUSTE:
		if not d.has(k):
			d[k] = 5
	for k in TINTA:
		if not d.has(k):
			d[k] = tinta_padrao(k)
	if not d.has("cabeca"):
		d["cabeca"] = 1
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
		var cru = JSON.parse_string(FileAccess.get_file_as_string("user://personagem.json"))
		var out := limpo(cru)
		if not out.is_empty():
			if not cru.has("sob_v"):
				out["brows"] = 4      # pedido dele: o personagem que já existia passa para a sobrancelha reta, uma vez só
			out["sob_v"] = 1
			return out
	return preset("Humano")


# só existe o estilo anime: herói salvo no traço antigo vira ele mesmo no novo (raça, cores, rosto, barba e marcas ficam)
static func moderniza(d: Dictionary) -> void:
	var era := d.duplicate()
	traje(d)
	if int(era["cima"]) > 0 or int(era["b1"]) > 0 or int(era["s1"]) > 0:      # já tinha escolhido roupa nova: fica a dele
		for k in ["rosto", "cima", "baixo", "pes", "b1", "b2", "s1", "est"]:
			d[k] = era[k]
	for k in ["marks", "beard", "c1", "c2", "c3", "hairc", "skin"]:
		if era.has(k):
			d[k] = era[k]
	if HAIRS[int(d["hair"])] in SO_ANTIGO:
		d["hair"] = 8


# confere um visual que veio de arquivo; vazio se não presta
static func limpo(d) -> Dictionary:
		if d is Dictionary and d.get("race", "") in RACES:
			var out: Dictionary = full(DEFAULTS[d["race"]].duplicate())
			out.erase("auto")
			out["base"] = 0      # quem já tinha herói continua com ele do jeito que está
			for k in out:
				out[k] = posmod(int(d.get(k, out[k])), int(TINTA[k] if TINTA.has(k) else SIZES[k]))
			if not d.has("sex"):
				out["sex"] = 1 if out["voice"] == 2 and out["beard"] == 0 else 0
			for k in CORES.keys() + TINTA.keys().filter(func(q): return q.length() == 3 and q.ends_with("c")):
				var x := str(d.get(k + "_x", ""))
				if x.length() == 6 and x.is_valid_html_color():
					out[k + "_x"] = x
			out["race"] = d["race"]
			out["name"] = str(d.get("name", "")).left(14)
			out["typed"] = bool(d.get("typed", false))
			if d.get("nasceu", "") in RACES:
				out["nasceu"] = d["nasceu"]
				out["sorte"] = clampi(int(d.get("sorte", 0)), 0, 3)
			out["tail"] = rabo(out)
			if out["base"] == 0:
				moderniza(out)
			return out
		return {}


# guarda-roupa: visuais inteiros guardados pelo jogador
const GUARDA := "user://guarda_roupa.json"
static func guardados() -> Array:
	var l := []
	if FileAccess.file_exists(GUARDA):
		var a = JSON.parse_string(FileAccess.get_file_as_string(GUARDA))
		if a is Array:
			for x in a:
				l.append(limpo(x))
	while l.size() < 8:
		l.append({})
	return l.slice(0, 8)


static func guarda(l: Array) -> void:
	var f := FileAccess.open(GUARDA, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(l))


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
	if d["acess"] == ACESS.size() - 1:
		d["acess"] = 0      # capuz não é de morador
	d.erase("auto")
	d["base"] = 1
	for k in AJUSTE:
		d[k] = 5 + int(randfn(0.0, 1.8))
	for k in ["acess", "aura2", "iris2", "aurat", "luva", "cinto", "faixa", "aba", "pescoco", "mechas", "sobcor", "orelha", "pupila", "batom", "sombra", "est", "est2", "acc", "extra", "tail"]:
		if randf() < 0.62:
			d[k] = 0
	if randf() < 0.35:
		for i in 1 + randi() % 3:
			d["t%d" % (i + 1)] = 1 + randi() % 64
			d["t%dl" % (i + 1)] = randi() % 15
	if randf() < 0.3:
		d["e1"] = 1 + randi() % 6
		d["e2"] = 9 + randi() % 32
		d["e1c"] = 1 + randi() % 40
		d["e2c"] = 1 + randi() % 40
		d["e2t"] = 3
		d["el"] = 1 + randi() % 5
	for k in ["b_b", "b_p", "b_c", "b_n", "b_o"]:
		d[k] = clampi(5 + int(randfn(0.0, 1.6)), 0, 10)
	d["alt"] = 0
	d["peso"] = 0
	if randf() < 0.5:
		d["corpo"] = 0
	if d["sex"] == 1:
		d["beard"] = 0
		d["voice"] = 1 + randi() % 2
	# roupa: metade das vezes um conjunto pronto; sempre com cores que combinam
	d["hair"] = 23 + randi() % (HAIRS.size() - 23) if randf() < 0.85 else [7, 10, 15][randi() % 3]
	if randf() < 0.55:
		conjunto(d, randi())
	if randf() < 0.7:
		pinta(d, randi())
	if randf() < 0.7:
		d["skin"] = [0, 1, 2, 3, 4, 5, 12, 13, 14, 15, 16, 17][randi() % 12]
		d["race"] = "Humano"
	if randf() < 0.6:
		d["marks"] = 0
	if d["sex"] == 0 and int(d["baixo"]) in [1, 3]:
		d["baixo"] = 0
	if d["sex"] == 0 and int(d["cima"]) in [2, 9, 10, 17]:
		d["cima"] = 12
	if d["cima"] == 0 and d["sex"] == 1:
		d["cima"] = 17
	return d


static func save(d: Dictionary) -> void:
	var f := FileAccess.open("user://personagem.json", FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
