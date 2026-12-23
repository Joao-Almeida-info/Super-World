extends RefCounted
# História original do Super World: "A Copa Estrondo". Um capítulo por planeta. "@" no começo = fala do protagonista.
# Passos: 0 falar com quem ajuda, 1 vencer os Cobradores, 2 usar uma fonte, 3 vencer o campeão, 4 voltar.

const STEPS := ["Fale com %s", "Bote os Cobradores para correr", "Recarregue em uma fonte de ki", "Desafie %s", "Volte até %s"]
const CH := [
	{
		"title": "Capítulo 1: Entrega Especial", "mentor": "Mestra Ione", "boss": "Brann, o Padeiro de Pedra",
		"look": {"race": "Rochoso", "build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 2, "iris": 3, "marks": 0, "extra": 5, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Quarenta minutos.", "@Peguei trânsito.", "Você voa.", "@...Tinha passarinho.", "Três clientes reclamaram. Um chorou. Do teto eu nem vou falar, porque se eu começar, eu não paro.", "Senta. Come. Eu inscrevi você na Copa Estrondo.", "@Quê? A senhora podia ter falado comigo antes.", "Se eu falasse, você ia querer treinar primeiro. Aí não ia nunca.", "A primeira luta é com o Brann, da padaria. Só que os Cobradores fecharam a estrada e estão cobrando de quem passa. Vê isso para mim. Marquei no mapa."],
		"camp": ["O chefe deles para de correr, volta, pega a bota que caiu e corre de novo. Ninguém comenta."],
		"shrine": ["A água é gelada demais. Você finge que não, mesmo sem ninguém olhando."],
		"pre": ["É você que entrega a sopa.", "@Sou eu.", "A minha veio fria, terça.", "@...Foi mal.", "Tudo bem, eu comi. Vamos logo, que eu deixei pão no forno."],
		"spare": ["Brann levanta, vai olhar o forno e volta com cara de velório. Queimou. 'Leva esse. Por dentro tá bom.' Estava bom mesmo."],
		"absorb": ["Na revanche ele fala menos e bate mais. Perde de novo. Depois mostra como põe o peso no soco. Mostra duas vezes, porque na primeira você não prestou atenção."],
		"end": ["E aí?", "@Ganhei.", "Do Brann?", "@Do Brann, Mestra.", "Hm. Tá. Que bom.", "@A senhora tá chorando?", "É cebola. Vai para Rubra, procura o Tavo. E cobra a minha panela."],
	},
	{
		"title": "Capítulo 2: Quem Chegar Primeiro", "mentor": "Tavo", "boss": "Sahra, a Mais Rápida de Todas",
		"look": {"race": "Ferino", "build": 1, "hair": 14, "hairc": 10, "skin": 4, "eyes": 4, "iris": 4, "marks": 3, "extra": 1, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 1, "acc": 1, "aura": 2},
		"mlook": {"race": "Humano", "build": 2, "hair": 13, "hairc": 11, "skin": 3, "eyes": 5, "iris": 0, "marks": 1, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 2},
		"intro": ["Foi a Ione que mandou?", "@Ela falou de uma panela.", "Que panela?", "@Aquela ali atrás do senhor.", "...É parecida.", "Olha, a Sahra não luta com qualquer um. Primeiro tem que acompanhar ela correndo. Eu acompanhava.", "@E parou por quê?", "Joelho.", "Os Cobradores encheram a pista de armadilha e agora vendem peça para quem quebra. Limpa lá para mim. Eu ia junto, mas... joelho."],
		"camp": ["No meio da sucata tem um cartaz com o seu rosto. 'Procura-se: coração barulhento. Paga-se bem. Barão Vorath.' O nariz está errado."],
		"shrine": ["A água está pelando. Você entra aos poucos, reclamando, igual todo mundo."],
		"pre": ["Demorou, hein. Eu quase fui embora.", "@Eu tô correndo atrás de você faz vinte minutos!", "Eu sei. Eu tava vendo.", "Respira. Eu espero.", "...Pronto? Não? Tá."],
		"spare": ["Sahra senta no chão e fica um tempo olhando a linha de chegada. 'Faz três anos que não tem ninguém aqui quando eu chego.' Ela não diz como elogio, mas é."],
		"absorb": ["Sahra pede outra. E outra. Na quarta você não sente mais as pernas, e ela resolve ensinar a arrancada, só para não acabar tão rápido."],
		"end": ["Eu vi daqui. Ficou bonito.", "@O senhor podia voltar a correr.", "Podia.", "@E esse cartaz? O que o Barão quer com um coração barulhento?", "Ele tem uma porta que não abre. Dizem que é por causa disso. Eu não sei, eu conserto carroça.", "Em Glacius tem uma moça que entende de porta. Mirel. Entende até demais.", "E leva a panela."],
	},
	{
		"title": "Capítulo 3: O Grande Roubo do Gelo", "mentor": "Mirel", "boss": "Oskar, o Dorminhoco",
		"look": {"race": "Cristalino", "build": 2, "hair": 6, "hairc": 5, "skin": 11, "eyes": 2, "iris": 6, "marks": 2, "extra": 3, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 1},
		"mlook": {"race": "Astral", "build": 0, "hair": 4, "hairc": 9, "skin": 8, "eyes": 3, "iris": 5, "marks": 4, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 4},
		"intro": ["Fecha a porta. Fecha. Pronto. Alguém te seguiu?", "@Não.", "Você olhou?", "@...Não.", "Meu Deus. Tá.", "O convite da final está no cofre do Barão. Quem toma conta é o Oskar. Ele dorme em serviço, só que ele luta dormindo, e até hoje ninguém ganhou.", "O plano tem trinta e sete passos. Não olha assim. Vinte são 'ficar quieto'.", "O passo um é tirar os Cobradores da frente. Esse é com você."],
		"camp": ["Debaixo da neve tem uma nave quebrada. Mirel olha o motor por um tempão e diz que dá para consertar. Pelo jeito que ela diz, não dá."],
		"shrine": ["O gelo devolve o som do seu coração, com uma batida a menos. Você dá dois tapas no peito, como quem bate em rádio velho. Volta ao normal."],
		"pre": ["Zzz...", "@Licença. Eu vim lutar.", "Zzz... deixa na mesa...", "@Moço, é a luta.", "Zzz... ah... então vem..."],
		"spare": ["Oskar acorda e olha em volta. 'Acabou?' Acabou. 'Ganhei?' Não. Ele pensa um pouco. 'Justo.' E vira para o outro lado."],
		"absorb": ["Na revanche ele nem acorda. Mesmo assim dá para aprender: ele só faz força na hora do soco. No resto do tempo, descansa. Mirel anota."],
		"end": ["O convite. Toma. E... isso aqui estava junto.", "@O que é?", "Etiqueta de encomenda. Tem um desenho de bebê. Eu acho que é você.", "@'Remetente: Umbra. Frágil, não chacoalhar.'", "Eu pensei numa piada e achei melhor não falar.", "@Valeu.", "A Luma, de Viridia, já morou em Umbra. Talvez ela conheça a letra."],
	},
	{
		"title": "Capítulo 4: A Floresta que Anda", "mentor": "Luma", "boss": "Nhara, a Rainha do Mato",
		"look": {"race": "Abissal", "build": 2, "hair": 11, "hairc": 8, "skin": 7, "eyes": 2, "iris": 2, "marks": 3, "extra": 4, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 0, "aura": 3},
		"mlook": {"race": "Abissal", "build": 1, "hair": 9, "hairc": 7, "skin": 7, "eyes": 3, "iris": 6, "marks": 4, "extra": 4, "cut": 3, "c1": 2, "c2": 10, "c3": 3, "height": 1, "beard": 0, "voice": 0, "tail": 3, "acc": 0, "aura": 3},
		"intro": ["Veio por causa da Nhara? Senta. Segura nisso aqui.", "@Por quê?", "A ilha vai levantar.", "@Como assim, levan...", "Segura.", "Pronto. Toda manhã é isso. Você acostuma. Eu derrubei café por dois anos.", "Os Cobradores amarraram ela. Querem levar para o Barão, de enfeite. Eu soltaria, mas da última vez eu me irritei, e o pessoal pediu para eu não me irritar mais.", "A Nhara treina quem vai para a final. Ela vai falar do seu cabelo. Não discute."],
		"camp": ["A corda arrebenta. A ilha demora um pouco para entender. Dá um passo. Depois outro. Lá em cima alguém grita que a sopa caiu."],
		"shrine": ["A água treme junto com o seu peito. Uma batida falha e falta ar por um segundo. Do outro lado da fonte, Luma para de falar no meio da frase."],
		"pre": ["Postura. Ombro. E esse cabelo.", "@A Luma falou para eu não discutir.", "A Luma é esperta. Vem."],
		"spare": ["Nhara arruma a sua gola, como quem manda criança para a escola. Percebe o que está fazendo e para. 'Na final eu vou estar lá. Não é por você. Eu já ia.'"],
		"absorb": ["Nhara manda repetir o mesmo golpe até escurecer. No fim ela olha e diz: 'É.' Luma explica depois que isso foi um elogio enorme."],
		"end": ["Deixa eu ver a etiqueta.", "...Essa letra é da Nox. Ela é o braço direito do Barão.", "@Você conhece ela?", "Conhecia.", "Escuta. Chegou recado da sua vila. Ela levou a Ione hoje cedo.", "@Levou para onde?", "Umbra. Já pus as coisas na nave. Vamos."],
	},
	{
		"title": "Capítulo 5: O Grande Estrondo", "mentor": "Mestra Ione", "boss": "Barão Vorath",
		"look": {"race": "Astral", "build": 3, "hair": 12, "hairc": 4, "skin": 5, "eyes": 2, "iris": 4, "marks": 3, "extra": 2, "cut": 4, "c1": 4, "c2": 6, "c3": 13, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 1, "aura": 4},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Você emagreceu.", "@Mestra! A senhora não tava presa?", "Estava. O guarda foi olhar a panela e esqueceu a porta aberta. Come, está quente.", "@Agora?", "Agora.", "A Nox é sua irmã. Eu ia contar no caminho, mas não teve caminho.", "@...", "Foi ela que pôs você na caixa, para o Barão não usar o seu coração na porta.", "@Frágil, não chacoalhar.", "Não era frescura. Cada estrondo gasta esse coração um pouco. Eu conto as batidas que faltam desde que você era bebê.", "@Eu também conto.", "Eu sei que conta.", "Desliga as máquinas e vai buscar a sua irmã. O Vorath eu conheço. Nós dois perdemos a mesma final. Eu fui para casa. Ele não."],
		"camp": ["As máquinas param. O visor da Capitã Nox apaga, e ela não sabe onde pôr as mãos. 'Você cresceu', ela diz. E depois: 'É claro que cresceu. Desculpa. Eu tinha ensaiado outra coisa.'"],
		"shrine": ["Seu coração falha uma batida. A arquibancada, lá em cima, bate o pé e completa a que faltou."],
		"pre": ["Ela ainda faz aquela sopa?", "@Faz.", "Com gengibre demais?", "@Demais.", "...Trinta anos que eu não perco. Sabe o que acontece quando ninguém ganha de você? Param de vir.", "@Eu vim."],
		"spare": ["Vorath fica sentado no meio da arena, sem ar. O pessoal dele não sabe se pode entrar. 'Que horas são?', ele pergunta. Ninguém responde. Ele começa a rir e demora para parar."],
		"absorb": ["Você levanta a taça. É mais leve do que parece. 'É oca', diz Vorath. 'Sempre foi. Eu nunca contei para ninguém.'"],
		"end": ["Ganhou.", "@Ganhei.", "Deixa eu ver essa mão. Isso vai inchar.", "@Mestra, a porta tá tremendo.", "Eu vi. Eu estava fingindo que não."],
	},
]
# a cena final completa (ele segura a porta) entra com as cutscenes; até lá a versão curta para no gancho
const FINAL := ["A taça ainda está quente na sua mão quando o chão treme. Desta vez não é o seu coração.", "A máquina que o Barão construiu para forçar a porta não desliga. As luzes da arena apagam, uma fileira por vez.", "Trombeta para de narrar. Ninguém nunca tinha ouvido o Trombeta calado.", "A Mestra Ione olha para a porta. Depois olha para você. Ela já entendeu, e você também.", "@Guarda o meu prato, Mestra. Eu já volto.", "CONTINUA."]
const NAMES := ["Aro", "Bela", "Ciro", "Dalva", "Enzo", "Flora", "Gael", "Hilda", "Ivo", "Jurema", "Kito", "Lena", "Murilo", "Nadir", "Odete", "Pilar", "Quim", "Rosa", "Saulo", "Tina", "Ugo", "Vera", "Zeca", "Yara"]
const TALK_GOOD := ["É você da Copa, né? Meu filho pulou do telhado. Tá bem, engessou. Só não acena para ele agora.", "Hoje você come aqui. Não, não paga. Se a minha mulher perguntar, pagou.", "Apostei em você. Pouco. Da próxima eu aposto direito."]
const TALK_MID := ["Se for subir, cuidado com o telhado de trás. É novo.", "Tem baú naquelas ruínas. Eu não vou porque tem gente lá.", "A água da fonte é para entrar, não é para beber. Todo ano alguém bebe.", "Quando o outro brilhar vermelho, sai de perto. Meu cunhado achou que dava para segurar.", "Você sentiu tremer ontem? Minha mãe jura que foi caminhão. Aqui nem tem caminhão."]
const TALK_BAD := ["Ah. Oi. ...Eu ainda tô pagando aquela cerca.", "Falaram de você na feira. Eu defendi. Mais ou menos.", "Se for brigar, é lá na arena. Aqui tem louça."]
const MENTOR := ["Você não tinha que estar em outro lugar?", "Olha quem apareceu. Já comeu?", "Ainda não terminou, né? Dá para ver na sua cara. Tá marcado no mapa."]
const JOB := {"bando": "Os Cobradores levaram minha vaca. Disseram que era taxa. Eu perguntei de quê, e eles ficaram se olhando. Traz ela de volta?", "reliquia": "Meu avô falava que enterrou um tesouro numa ruína. A família inteira diz que é mentira. Vai lá ver? Pode ficar com o que achar. Eu só quero chegar no almoço de domingo e falar.", "entrega": "Leva essa carta para a outra vila? Não precisa dizer quem mandou. ...Se perguntarem, diz que fui eu."}
const JOB_TALK := ["Entregou? E... fez alguma cara?", "Termina o que você já pegou, vai. Depois a gente vê.", "Hoje não tem nada. Eu sei, eu também estranhei."]


# de quem é a voz: nome do elenco usado no arquivo de áudio
static func cast(who: String, line: String, voice := 1) -> String:
	if line.begins_with("@"):
		return "voce_f" if voice == 2 else "voce_m"
	if who == "":
		return "locutor"
	for c in ["Ione", "Tavo", "Mirel", "Luma", "Brann", "Sahra", "Oskar", "Nhara", "Vorath"]:
		if who.contains(c):
			return c.to_lower()
	return "morador_f" if who.ends_with("a") or who in ["Odete", "Pilar", "Nadir"] else "morador_m"


# língua inventada: escolhe frases gravadas até cobrir o tamanho do texto; a última segue a pontuação
static func babble(who: String, line: String, voice := 1) -> Array:
	if who.begins_with("Fonte"):
		return []   # menu, não é pessoa
	var c := cast(who, line, voice)
	var secs := clampf(line.length() / 17.0, 0.8, 7.5)
	var h := absi(line.hash())
	var last := "p" if line.ends_with("?") else ("e" if line.ends_with("!") else "")
	var out: Array = []
	var room := secs - (1.0 if last != "" else 0.0)
	while room > 0.35 and out.size() < 5:
		var k := "l" if room > 3.2 else ("m" if room > 1.5 else "c")
		var n: int = {"l": 3, "m": 4, "c": 4}[k]
		out.append("%s_%s%d" % [c, k, (h + out.size() * 2) % n])
		h = h / 7 + 3
		room -= {"l": 3.0, "m": 1.9, "c": 1.0}[k]
	if last != "":
		out.append("%s_%s%d" % [c, last, h % 3])
	return out
