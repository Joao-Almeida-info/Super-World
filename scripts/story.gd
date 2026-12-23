extends RefCounted
# História original do Super World: "A Copa Estrondo". Um capítulo por planeta. "@" no começo = fala do protagonista.
# Passos: 0 falar com quem ajuda, 1 vencer os Cobradores, 2 usar uma fonte, 3 vencer o campeão, 4 voltar.

const STEPS := ["Fale com %s", "Bote os Cobradores para correr", "Recarregue em uma fonte de ki", "Desafie %s", "Volte até %s"]
const CH := [
	{
		"title": "Capítulo 1: Entrega Especial", "mentor": "Mestra Ione", "boss": "Brann, o Padeiro de Pedra",
		"look": {"race": "Rochoso", "build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 2, "iris": 3, "marks": 0, "extra": 5, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Atrasou de novo! Tem três encomendas esfriando e um buraco novo no meu teto.", "@O teto que ficou no meu caminho, Mestra.", "Esse seu coração bate tão alto que racha parede. Por isso eu inscrevi você na Copa Estrondo. Cinco mundos, cinco campeões, uma final.", "@A senhora me inscreveu em uma briga sem perguntar?", "Perguntei para a sopa. Ela não reclamou, Faísca.", "O primeiro campeão é o Brann, o padeiro. Ele amassa pão e amassa gente, com o mesmo carinho.", "Só que os Cobradores do Barão estão bloqueando a estrada e cobrando pedágio de quem quer lutar. Mostra para eles o troco. Marquei no mapa."],
		"camp": ["O chefe do bando sai correndo e grita: 'O Barão vai saber disso! Qual é o nome? Para eu pôr na conta!'"],
		"shrine": ["Você mergulha a cara na fonte e sai soltando faísca pelo cabelo. Os Cobradores ao longe perguntam se vai chover."],
		"pre": ["Chegou na hora! O pão sai em cinco minutos. Dá tempo de eu amassar você.", "@Dá tempo de eu ganhar e ainda comer quentinho.", "Hahaha! Gostei! Então vem com fome!"],
		"spare": ["Brann ri tão alto que derruba duas prateleiras. 'Que coração barulhento! Quando a final chegar, eu levo o pão e a porrada!'"],
		"absorb": ["Brann aceita a revanche na hora, perde de novo e entrega a receita secreta do soco dele. Os vizinhos pedem silêncio."],
		"end": ["Ganhou do Brann? Do Brann? Ele me venceu em noventa e oito! Roubando no peso, mas venceu.", "@Então a senhora já lutou na Copa?", "Comi muita poeira nela, isso sim. Próxima parada, Rubra. Procure o Tavo, ele me deve um favor e uma panela."],
	},
	{
		"title": "Capítulo 2: Quem Chegar Primeiro", "mentor": "Tavo", "boss": "Sahra, a Mais Rápida de Todas",
		"look": {"race": "Ferino", "build": 1, "hair": 14, "hairc": 10, "skin": 4, "eyes": 4, "iris": 4, "marks": 3, "extra": 1, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 1, "acc": 1, "aura": 2},
		"mlook": {"race": "Humano", "build": 2, "hair": 13, "hairc": 11, "skin": 3, "eyes": 5, "iris": 0, "marks": 1, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 2},
		"intro": ["A Ione mandou você cobrar a panela? Diz que eu perdi.", "@Ela disse que o senhor ia dizer isso.", "Aqui em Rubra ninguém luta parado. A Sahra só aceita desafio de quem ela não consegue despistar.", "Ela já deu a volta no planeta hoje. Duas vezes. Na segunda, foi buscar o chinelo.", "Os Cobradores puseram armadilha na pista para roubar a corrida. Limpa a pista, que eu cuido da torcida."],
		"camp": ["No meio da sucata dos Cobradores tem um cartaz: 'Procura-se coração barulhento. Paga-se bem. Assinado, Barão Vorath.'"],
		"shrine": ["A água está pelando. Você sai mais rápido do que entrou, e aprende um passo novo sem querer."],
		"pre": ["Demorou! Eu já almocei, já dormi e já ganhei de você na minha cabeça.", "@Então agora ganha aqui fora.", "Se eu piscar e você ainda estiver aí, a gente conversa."],
		"spare": ["Sahra cai sentada e gargalha. 'Alguém me alcançou! Finalmente! Você não faz ideia de como é chato ganhar sozinha.'"],
		"absorb": ["Sahra exige revanche, revanche da revanche e mais uma. No fim ensina o arranque dela, só para ter com quem correr."],
		"end": ["Eu guiei a Sahra quando ela era deste tamanho. Já me atropelava.", "@Por que o Barão quer um coração barulhento?", "Porque ele tem uma porta trancada e acha que você é a chave. Vai para Glacius e procura a Mirel. Ela arromba qualquer coisa."],
	},
	{
		"title": "Capítulo 3: O Grande Roubo do Gelo", "mentor": "Mirel", "boss": "Oskar, o Dorminhoco",
		"look": {"race": "Cristalino", "build": 2, "hair": 6, "hairc": 5, "skin": 11, "eyes": 2, "iris": 6, "marks": 2, "extra": 3, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 1},
		"mlook": {"race": "Astral", "build": 0, "hair": 4, "hairc": 9, "skin": 8, "eyes": 3, "iris": 5, "marks": 4, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 4},
		"intro": ["Shhh. Fala baixo. Primeira regra do assalto: não acordar o dono do cofre.", "@Assalto? Eu vim para a Copa.", "É a mesma coisa! O convite da final está no cofre do Barão. E quem vigia o cofre é o Oskar, campeão de Glacius.", "Ele luta dormindo. É sério. Ninguém nunca viu esse homem acordado, e ninguém nunca ganhou dele.", "Eu tenho um plano de trinta e sete passos. O passo um é você bater nos Cobradores. Os outros trinta e seis eu invento no caminho."],
		"camp": ["Debaixo da neve havia uma nave quebrada. Mirel já está abraçada com ela. 'Passo dois', ela diz. 'Temos uma nave.'"],
		"shrine": ["O gelo da fonte devolve o som do seu coração. Lá no fundo, bem longe, outro coração responde no mesmo ritmo."],
		"pre": ["Zzz... fregueses... só amanhã... zzz...", "@Ele está mesmo dormindo?", "Zzz... guarda... aberta... do lado esquerdo... zzz."],
		"spare": ["Oskar abre um olho só. 'Boa luta. Cinco minutinhos e eu ajudo vocês.' Ele cumpre. Foram seis horas."],
		"absorb": ["Oskar luta a revanche inteira roncando e ensina a respirar sem perceber. Mirel anota tudo."],
		"end": ["Passo trinta e sete: abrir o cofre! Olha aí o convite da final. E isto aqui é uma etiqueta de encomenda. Com o seu desenho de bebê.", "@Remetente: Umbra. Frágil, não chacoalhar.", "Alguém despachou você pelo correio. Que maneiro! Quer dizer, que triste. Quer dizer... a Luma, de Viridia, conhece essa letra."],
	},
	{
		"title": "Capítulo 4: A Floresta que Anda", "mentor": "Luma", "boss": "Nhara, a Rainha do Mato",
		"look": {"race": "Abissal", "build": 2, "hair": 11, "hairc": 8, "skin": 7, "eyes": 2, "iris": 2, "marks": 3, "extra": 4, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 0, "aura": 3},
		"mlook": {"race": "Abissal", "build": 1, "hair": 9, "hairc": 7, "skin": 7, "eyes": 3, "iris": 6, "marks": 4, "extra": 4, "cut": 3, "c1": 2, "c2": 10, "c3": 3, "height": 1, "beard": 0, "voice": 0, "tail": 3, "acc": 0, "aura": 3},
		"intro": ["Cuidado onde pisa! A ilha acordou de mau humor, ela andou a noite toda.", "@A ilha anda?", "Anda, espirra e tem ciúme. E a Nhara é a única que ela obedece. Se quer lutar na final, treina com a Nhara. Todo campeão passou por ela, até o Barão.", "Os Cobradores amarraram a ilha para levar embora. Solta ela para mim? Eu soltaria, mas estou de unha feita. E da última vez sobrou só o buraco."],
		"camp": ["A corda arrebenta e a ilha sai correndo de alegria, com você, Luma e uma vila inteira em cima."],
		"shrine": ["A água brilha verde. O outro coração está mais perto agora, e está batendo rápido, como quem pede pressa."],
		"pre": ["Ombro torto, pé preguiçoso, cabelo discutível. Vou ter trabalho com você.", "@O cabelo fica.", "Ha! Então me convença. Sem pena, que eu não vou ter nenhuma!"],
		"spare": ["Nhara limpa a poeira do seu ombro. 'Agora sim, alguém para dar trabalho ao Barão. Na final, eu e a ilha vamos juntas.'"],
		"absorb": ["Nhara dobra o treino, triplica a gritaria e só libera você quando a árvore pede desculpas."],
		"end": ["A letra da etiqueta é da Capitã Nox, o braço direito do Barão. E tem mais. Ela levou a Ione hoje cedo.", "@Levou a Mestra? Então a Copa acabou de virar assunto de família.", "Vai para Umbra. A gente junta o resto da turma e chega fazendo barulho."],
	},
	{
		"title": "Capítulo 5: O Grande Estrondo", "mentor": "Mestra Ione", "boss": "Barão Vorath",
		"look": {"race": "Astral", "build": 3, "hair": 12, "hairc": 4, "skin": 5, "eyes": 2, "iris": 4, "marks": 3, "extra": 2, "cut": 4, "c1": 4, "c2": 6, "c3": 13, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 1, "aura": 4},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Demorou! Fugi sozinha faz duas horas. O guarda dormiu depois da sopa.", "@A senhora veio presa e abriu um restaurante?", "Deu fila! Agora escuta. A Capitã Nox é a sua irmã. Ela pôs você naquela caixa para o Barão não usar o seu coração na porta.", "E o Barão já foi meu parceiro de Copa. Perdemos uma final, e ele nunca mais quis perder nada. Desliga as máquinas dele e vai buscar a sua irmã."],
		"camp": ["As máquinas param. O visor da Capitã Nox apaga, e ela fala baixinho: 'Você cresceu. A caixa era deste tamanho.'"],
		"shrine": ["Dois corações batem no mesmo ritmo. Depois cinco. Depois a arquibancada inteira batendo o pé."],
		"pre": ["Boa noite e boa final! Ingressos esgotados, regras minhas, juiz comprado.", "@Pode ficar com o juiz. Eu trouxe a torcida.", "Eu não perco há trinta anos! Eu sou o dono da Copa!", "@Então faz trinta anos que você não se diverte."],
		"spare": ["Vorath olha para o teto da arena, sem ar, e começa a rir. 'Perdi. Que coisa... eu tinha esquecido como é querer uma revanche.'"],
		"absorb": ["Você leva a taça, o cinturão e a chave da porta. Vorath fica com a conta do conserto."],
		"end": ["Cinco campeões, um coração barulhento, e a porta do sexto mundo bem ali. O Super World. Ninguém pisa lá faz mil anos.", "@E o que tem do outro lado?", "Ninguém sabe. Não é a melhor notícia do dia?"],
	},
]
const FINAL := {
	"unir": ["A porta abre inteira, para os cinco mundos de uma vez. Padeiro, corredora, dorminhoco e uma ilha andando: todo mundo passa junto.", "O céu do sexto mundo é laranja, tem cheiro de chuva e ninguém deu nome a nada ainda.", "A Mestra Ione monta a barraca de macarrão na primeira pedra que acha. Já tem fila.", "FIM. Quer dizer, da primeira Copa. O mundo continua aberto!"],
	"guardar": ["Você tranca a porta e guarda a chave no bolso. 'Quem quiser passar, ganha de mim na Copa.'", "No ano seguinte aparecem dez mil inscritos. Vorath é o primeiro da fila, com um número no peito e um sorriso no rosto.", "E você entrega macarrão entre uma luta e outra. Agora, sempre na hora. Quase sempre.", "FIM. Quer dizer, da primeira Copa. O mundo continua aberto!"],
}
const NAMES := ["Aro", "Bela", "Ciro", "Dalva", "Enzo", "Flora", "Gael", "Hilda", "Ivo", "Jurema", "Kito", "Lena", "Murilo", "Nadir", "Odete", "Pilar", "Quim", "Rosa", "Saulo", "Tina", "Ugo", "Vera", "Zeca", "Yara"]
const TALK_GOOD := ["É você! Meu filho pulou do telhado imitando o seu voo. Ele está bem, o telhado não.", "Fica para o jantar! Campeão aqui não paga. Lava a louça, mas não paga.", "Apostei em você e troquei de carroça. Valeu demais!"]
const TALK_MID := ["Se for voar, sobe devagar. O telhado é novo.", "Tem baú nas ruínas ali na frente. E dono de baú também.", "As fontes de ki são ótimas. Só não bebe, que o gato da vizinha bebeu e agora ele flutua.", "Quando o golpe brilhar vermelho, não segura. Sai da frente!", "Ontem o chão tremeu. Era você ou era a fome da minha sogra?"]
const TALK_BAD := ["Você de novo? Ainda estou consertando a cerca da última visita.", "Dizem que você ganha feio. Ganhar feio também é ganhar, mas é feio.", "Olha, a briga é ali na arena. Aqui é a feira."]
const MENTOR := ["Está com tempo sobrando? Então vai treinar!", "Olha quem voltou! Senta, conta tudo, e não pula a parte da pancadaria.", "Ainda falta coisa. Segue a estrela no mapa."]
const JOB := {"bando": "Os Cobradores levaram a minha vaca como pagamento! Eu nem devia nada, e a vaca muito menos. Traz ela de volta?", "reliquia": "Meu avô enterrou um tesouro numa ruína e esqueceu qual. Acha o baú e fica com o que tiver. Eu só quero ganhar a aposta.", "entrega": "Escrevi uma carta de amor para a pessoa da outra vila. Leva para mim? E não lê! Tudo bem, lê, mas me diz se está boa."}
const JOB_TALK := ["Chegou inteira! E você leu, não leu?", "Calma! Termina primeiro o que você já prometeu.", "Hoje está tudo calmo. Que estranho. Aproveita!"]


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
