extends RefCounted
# História original do Super World: "A Copa Estrondo". Um capítulo por planeta. "@" no começo = fala do protagonista.
# Passos: 0 falar com quem ajuda, 1 vencer os Cobradores, 2 usar uma fonte, 3 vencer o campeão, 4 voltar.

const STEPS := ["Fale com %s", "Bote os Cobradores para correr", "Recarregue em uma fonte de ki", "Desafie %s", "Volte até %s"]
const CH := [
	{
		"title": "Capítulo 1: Entrega Especial", "mentor": "Mestra Ione", "boss": "Brann, o Padeiro de Pedra",
		"look": {"race": "Rochoso", "build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 2, "iris": 3, "marks": 0, "extra": 5, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Assina aqui.", "@O que é isso?", "Reclamação de cliente. Assina.", "@...Tá. Pronto.", "Parabéns. Você acabou de entrar na Copa Estrondo.", "@QUÊ?", "O resto eu já preenchi. 'Experiência em luta: foi separar uma briga de casal.'", "@E eu separei, não separei?!", "#hospital", "Apanhou dos dois e ainda ficou todo enfaixado.", "@Mmf mm mmmf, mmf mmmf?!", "#", "@'Contato de emergência: Ione. Não ligar depois das nove'?!", "Eu durmo cedo.", "@E se eu morrer às dez?", "Aí a gente resolve de manhã.", "A primeira luta é o Brann, da padaria. Os Cobradores fecharam a estrada, então passa por cima deles. Marquei no mapa."],
		"camp": ["O chefe deles foge gritando que isso vai constar em ata. Volta. Esqueceu a ata. Foge de novo."],
		"shrine": ["A placa diz 'água quentinha'. A placa mente. Você solta um grito que a vila inteira vai comentar no jantar."],
		"pre": ["Senha?", "@Que senha? Eu vim lutar com você.", "Ali na maquininha.", "@...Quarenta e dois.", "Tá no trinta e nove. TRINTA E NOVE!", "@Não tem mais ninguém aqui.", "QUARENTA!", "@Brann. Só tem eu.", "QUARENTA E UM! ...Ninguém? QUARENTA E DOIS!", "@EU!", "Boa tarde! Em que posso ajudar?", "@...Lutar.", "Opa! Demorou, hein?"],
		"spare": ["Brann, no chão, estica a mão. Você estica a sua. Ele queria a senha. 'Tenho que dar baixa', diz."],
		"absorb": ["Para a revanche, ele faz você pegar outra senha. É a quarenta e três. Você espera. No fim, ele ensina como põe o peso no soco."],
		"end": ["E aí?", "@Ganhei do Brann.", "Hm.", "@A senhora tá chorando?", "É cebola.", "@Não tem cebola aqui.", "Eu tô lembrando de uma.", "@...Mestra.", "Vai logo para Rubra, antes que eu fique com vergonha. Procura o Tavo. Ele tem uma panela minha."],
	},
	{
		"title": "Capítulo 2: Quem Chegar Primeiro", "mentor": "Tavo", "boss": "Sahra, a Mais Rápida de Todas",
		"look": {"race": "Ferino", "build": 1, "hair": 14, "hairc": 10, "skin": 4, "eyes": 4, "iris": 4, "marks": 3, "extra": 1, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 1, "acc": 1, "aura": 2},
		"mlook": {"race": "Humano", "build": 2, "hair": 13, "hairc": 11, "skin": 3, "eyes": 5, "iris": 0, "marks": 1, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 2},
		"intro": ["Panela? Que panela?", "@Essa na sua mão.", "Isso é um capacete.", "@Tem sopa dentro.", "Eu suo muito.", "@Tá escrito 'Ione' embaixo.", "Minha mãe também se chama Ione.", "@E 'devolve, Tavo'?", "...Ela era brava.", "Bom! A Sahra só luta com quem consegue acompanhar ela correndo. Eu conseguia.", "@E parou por quê?", "Joelho.", "Os Cobradores encheram a pista de armadilha. Limpa lá para mim? Eu ia junto, mas...", "@Joelho.", "Joelho."],
		"camp": ["No meio da sucata tem um cartaz com o seu rosto. 'Procura-se: coração barulhento. Paga-se bem. Barão Vorath.' Alguém desenhou um bigode. Ficou melhor."],
		"shrine": ["A água está pelando. Você entra fazendo 'ai, ai, ai' a cada dez centímetros. Um sapo assiste sem piscar."],
		"pre": ["Oi! Então é você que...", "...Voltei. Que veio lutar comigo?", "@Onde você foi?", "Beber água. No mar.", "Continuando. Eu só luto com quem...", "...Voltei.", "@Para de fazer isso!", "Peguei um para você.", "@Um o quê?", "Não deu para ver, eu tava correndo.", "@Sahra. Isso é um bebê.", "...", "...Devolvi. A mãe nem percebeu. Vamos?"],
		"spare": ["Sahra cai sentada e fica olhando a linha de chegada. 'Então perder é assim.' Ela pensa um pouco. 'Demora, né?'"],
		"absorb": ["Sahra pede outra. Enquanto você diz 'me dá um minuto', ela já foi, voltou e lanchou. Ensina a arrancada dela para ver se você termina as frases mais rápido."],
		"end": ["Eu vi a corrida inteira daqui.", "@Durou três segundos.", "Eu espirrei no meio, mas vi.", "@E esse cartaz? O que o Barão quer com um coração barulhento?", "Ele tem uma porta que não abre. Faz trinta anos que ele empurra.", "@Alguém já tentou puxar?", "...Olha. É capaz de ninguém ter tentado.", "Procura a Mirel, em Glacius. Ela abre qualquer porta. A minha ela abriu ontem, e eu nem conheço ela.", "E leva a panela.", "@O capacete?", "Respeita."],
	},
	{
		"title": "Capítulo 3: O Grande Roubo do Gelo", "mentor": "Mirel", "boss": "Oskar, o Dorminhoco",
		"look": {"race": "Cristalino", "build": 2, "hair": 6, "hairc": 5, "skin": 11, "eyes": 2, "iris": 6, "marks": 2, "extra": 3, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 1},
		"mlook": {"race": "Astral", "build": 0, "hair": 4, "hairc": 9, "skin": 8, "eyes": 3, "iris": 5, "marks": 4, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 4},
		"intro": ["Fala baixo. O convite da final está no cofre do Barão. Eu tenho um plano de trinta e sete passos.", "Passo um: você bate nos Cobradores.", "@Fácil.", "Passo dois: a gente entra com fantasia de queijo.", "@De quê?", "Já comprei. Não tem troca.", "@E o passo três?", "Fugir dos ratos.", "@Mas por que a gente vai de queijo?!", "Por isso que tem o passo três.", "Do quatro ao trinta e seis é pânico. No trinta e sete a gente pega o convite. Quem toma conta é o Oskar, que luta dormindo.", "@E se der errado?", "Volta pro quatro."],
		"camp": ["Debaixo da neve tem uma nave quebrada. Mirel abraça a nave. Cai uma asa. 'Ela é tímida', diz Mirel."],
		"shrine": ["O gelo devolve o som do seu coração, com uma batida a menos. Você dá dois tapas no peito, como quem bate em controle remoto. Volta ao normal."],
		"pre": ["Zzz... não, vó... eu já comi...", "@Oskar? Eu vim lutar.", "Zzz... só mais um pedacinho, então...", "@Eu não sou a sua vó.", "Zzz... a senhora tá tão magrinha, vó...", "@...A vó tá comendo direitinho, meu filho.", "Zzz... mas a vó morreu faz dez anos...", "@...Eita. Agora *fudeu*."],
		"spare": ["Oskar acorda e fica um tempo sentado, pensando. 'Sonhei com a minha vó', ele diz. 'Ela me deu uma surra.'"],
		"absorb": ["Na revanche ele ronca mais alto. Você aprende a respirar no mesmo ritmo e quase dorme também. Mirel bate palma para acordar os dois. Só funciona com você."],
		"end": ["Passo trinta e sete! O convite! Viu? Deu tudo certo!", "@Eu ainda tô de queijo.", "E ficou ótimo. Ó, isso aqui tava junto.", "@'Remetente: Umbra. Frágil, não chacoalhar.' ...Tem um desenho de bebê.", "É você?", "@Acho que sou eu.", "...", "Olha aqui no cantinho. 'Não deixar no frio. Gosta de música.'", "Quem manda embora não escreve isso.", "@...", "A Luma, de Viridia, morou em Umbra. Ela deve conhecer essa letra.", "E pode ficar com o queijo."],
	},
	{
		"title": "Capítulo 4: A Floresta que Anda", "mentor": "Luma", "boss": "Nhara, a Rainha do Mato",
		"look": {"race": "Abissal", "build": 2, "hair": 11, "hairc": 8, "skin": 7, "eyes": 2, "iris": 2, "marks": 3, "extra": 4, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 0, "aura": 3},
		"mlook": {"race": "Abissal", "build": 1, "hair": 9, "hairc": 7, "skin": 7, "eyes": 3, "iris": 6, "marks": 4, "extra": 4, "cut": 3, "c1": 2, "c2": 10, "c3": 3, "height": 1, "beard": 0, "voice": 0, "tail": 3, "acc": 0, "aura": 3},
		"intro": ["Oi! Cuidado onde pisa, que a ilha anda.", "@Quem quebrou essa árvore?", "O vento.", "@E aquela pedra?", "O vento também.", "@Tem a marca de uma mão nela.", "...O vento daqui tem mão.", "Mudando de assunto! Os Cobradores amarraram a ilha para levar embora. Você solta ela? Eu já fui lá pedir com educação.", "@E aí?", "Ventou.", "@...", "Mas ainda sobrou a metade deles.", "Depois procura a Nhara. Ela treina quem vai para a final."],
		"camp": ["A corda arrebenta e a ilha sai correndo de alegria. A vila inteira vai junto, segurando a louça, com a calma de quem passa por isso toda terça."],
		"shrine": ["A água treme junto com o seu peito. Uma batida falha e falta ar por um segundo. Do outro lado da fonte, Luma para de falar no meio da frase."],
		"pre": ["Três.", "@Três o quê?", "De dez. A sua chegada.", "@Eu só andei até aqui!", "Dois.", "@Calma, eu tô falando com você!", "Falar também conta. Um e meio.", "@...", "Isso. Em silêncio foi cinco.", "@Obaaa!", "Perdeu o cinco."],
		"spare": ["Nhara levanta, bate a poeira e olha você de cima a baixo. 'Seis.' Luma derruba a xícara. Ninguém nunca tirou seis."],
		"absorb": ["Na revanche você tira seis e meio. Nhara arredonda para seis."],
		"end": ["Deixa eu ver a etiqueta.", "...É a letra da Nox. O braço direito do Barão.", "@Você conhece ela?", "Conhecia.", "Escuta. Chegou recado da sua vila. Ela levou a Ione hoje cedo.", "@...", "Já pus as coisas na nave. Vamos.", "@Luma. Tem um buraco na parede da nave.", "Tem.", "@Foi o vento?", "Não. Dessa vez fui eu."],
	},
	{
		"title": "Capítulo 5: O Grande Estrondo", "mentor": "Mestra Ione", "boss": "Barão Vorath",
		"look": {"race": "Astral", "build": 3, "hair": 12, "hairc": 4, "skin": 5, "eyes": 2, "iris": 4, "marks": 3, "extra": 2, "cut": 4, "c1": 4, "c2": 6, "c3": 13, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 1, "aura": 4},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Senta. Come.", "@Mestra! Eu vim salvar a senhora!", "Fala baixo, que o guarda dormiu.", "@A senhora derrubou o guarda?!", "Eu fiz feijoada.", "@Mestra, são quarenta guardas no chão.", "Eu fiz bastante.", "...Escuta. A Nox é sua irmã. Eu ia contar no caminho, mas não teve caminho.", "Foi ela que pôs você naquela caixa, para o Barão não usar o seu coração na porta.", "@Frágil, não chacoalhar.", "Não era frescura. Cada estrondo gasta esse coração um pouco. Eu conto as batidas que faltam desde que você era bebê.", "@Eu também conto.", "Eu sei que conta.", "Desliga as máquinas e vai buscar a sua irmã. O Vorath eu conheço. Nós dois perdemos a mesma final. Eu fui para casa. Ele não."],
		"camp": ["As máquinas param. O visor da Capitã Nox apaga, e ela não sabe onde pôr as mãos. 'Você cresceu', ela diz. E depois: 'É claro que cresceu. Desculpa. Eu tinha ensaiado outra coisa.'"],
		"shrine": ["Seu coração falha uma batida. A arquibancada, lá em cima, bate o pé e completa a que faltou."],
		"pre": ["Bem-vindos à grande final! O juiz é meu primo e o placar é meu tio.", "@E a torcida?", "Comprada.", "@Eles tão gritando o meu nome.", "...Eu paguei adiantado.", "Ela ainda faz aquela sopa?", "@Faz.", "Com gengibre demais?", "@Demais.", "...Trinta anos que eu não perco. Sabe o que acontece quando ninguém ganha de você? Param de vir.", "@Eu vim."],
		"spare": ["Vorath olha para o placar. O tio dele pensa muito e vira o número a seu favor. 'Até você, tio?' Aí Vorath começa a rir, e demora para parar."],
		"absorb": ["Você levanta a taça. É mais leve do que parece. 'É oca', diz Vorath. 'Sempre foi. Eu nunca contei para ninguém.'"],
		"end": ["Ganhou.", "@Ganhei.", "Deixa eu ver essa mão. Isso vai inchar.", "@Mestra, a porta tá tremendo.", "Eu vi. Tem uma placa nela.", "@...'Puxe.'", "Trinta anos. Ele construiu uma máquina de empurrar.", "@...", "Não ri, que eu tô emocionada."],
	},
]
# a cena final completa (ele segura a porta) entra com as cutscenes; até lá a versão curta para no gancho
const FINAL := ["A taça ainda está quente na sua mão quando o chão treme. Desta vez não é o seu coração.", "A máquina que o Barão construiu para forçar a porta não desliga. As luzes da arena apagam, uma fileira por vez.", "Trombeta para de narrar. Ninguém nunca tinha ouvido o Trombeta calado.", "A Mestra Ione olha para a porta. Depois olha para você. Ela já entendeu, e você também.", "@Guarda o meu prato, Mestra. Eu já volto.", "CONTINUA."]
# conversa no meio da luta de chefe: [segundo da música, falas]
const FIGHT := [
	[[5, ["Espera! Tá cheirando queimado?", "@É o meu cabelo!", "Ah, bom. Achei que era o pão."]], [18, ["Vai querer mais alguma coisa?", "@Respirar!", "Tá em falta."]], [31, ["PAUSA! O pão!", "@Sério?!", "...Faltam dois minutos. Continua."]], [43, ["@Quanto tá o quilo?", "Do soco?", "@Do pão!", "Ah. Doze."]], [54, ["Se eu cair, você tira a fornada das seis!", "@Eu não sei fazer isso!", "Então não me derruba!"]]],
	[[5, ["Você pisca muito.", "@É poeira! Que VOCÊ levantou!"]], [17, ["Volto já.", "@Não, não, n...", "Voltei. O que você ia falar?", "@Esqueci!"]], [30, ["@Fica quieta um segundo!", "Um.", "...Pronto. Fiquei."]], [42, ["Já cansou?", "@Não!", "Sua perna tá tremendo.", "@É frio!", "Aqui faz cinquenta graus."]], [54, ["Ninguém nunca durou tanto comigo.", "@Quanto deu?", "Um minuto.", "@SÓ?!"]]],
	[[5, ["Zzz... vó... a senhora tá batendo forte...", "@Desculpa, meu filho!"]], [17, ["Zzz... mas a vó não sabia voar...", "@A vó fez um curso."]], [29, ["Zzz... vó... cadê o vô?", "@...Tá estacionando."]], [41, ["Zzz... canta aquela música, vó...", "@Qual?!", "Zzz... a senhora esqueceu?...", "@Canta você primeiro!"]], [53, ["Zzz... te amo, vó...", "@Ah, não. Agora eu não consigo bater nele."]]],
	[[5, ["Quatro.", "@Não dá nota durante!", "Três."]], [17, ["Esse soco foi oito.", "@OITO?!", "De vinte."]], [30, ["Respira pelo nariz.", "@Tá entupido!", "Então pela boca. Eu tenho que falar tudo?"]], [42, ["Agora sim. Dez.", "@Sério?!", "O meu. Você não viu?"]], [54, ["Tá melhorando.", "@A senhora me elogiou?", "Eu estava falando com a ilha."]]],
	[[5, ["Juiz! Falta!", "@Eu nem encostei!", "Falta de respeito!"]], [16, ["Primo! Quanto tempo falta?", "@Não tem tempo na final!", "Então por que ele tá olhando o relógio?"]], [28, ["Tio, quanto tá o jogo?", "@Ele virou o placar de costas.", "...Tio?"]], [40, ["@Ela guarda o seu prato.", "Mentira.", "@Toda noite, Vorath."]], [52, ["Eu não sei perder.", "@É fácil. Dói e depois passa."]]],
]
# quando o chefe acerta um golpe forte
const FIGHT_HIT := [["Acompanha café?", "Esse é por conta da casa.", "Próximo!"], ["Devagar, hein?", "Esse eu dei ontem. Chegou agora.", "Dormiu?"], ["Zzz... desculpa, vó...", "Zzz... foi sem querer...", "Zzz... pênalti..."], ["Zero.", "Essa aula eu cobro depois.", "Eu avisei do ombro."], ["Trinta anos!", "Primo, anota essa!", "Doeu? Em mim também dói."]]
const MOB_HELLO := ["Boa tarde! Tem um minutinho para falar da sua dívida?", "Dá para parcelar em até três socos.", "Aviso logo que eu não ganho hora extra.", "Pode assinar aqui antes? É só para constar.", "Meu chefe tá olhando. Finge que tá doendo.", "Eu era padeiro, sabia? Eu era feliz."]
const MOB_BYE := ["Eu vou... pedir demissão...", "Anota aí... acidente de trabalho...", "Ainda bem... que hoje é sexta...", "Avisa minha mãe... que eu não vou almoçar..."]
const NAMES := ["Aro", "Bela", "Ciro", "Dalva", "Enzo", "Flora", "Gael", "Hilda", "Ivo", "Jurema", "Kito", "Lena", "Murilo", "Nadir", "Odete", "Pilar", "Quim", "Rosa", "Saulo", "Tina", "Ugo", "Vera", "Zeca", "Yara"]
const TALK_GOOD := ["É você da Copa! Meu filho pulou do telhado te imitando e caiu em cima do irmão. Os dois estão bem e com raiva de você.", "Fica para o jantar! Só não repete na frente da minha sogra, que ela anota.", "Eu sempre acreditei em você. Não pergunta para ninguém em quem eu apostei."]
const TALK_MID := ["Você que voa: tem uma pipa no telhado do templo desde março. É do monge. Ele finge que não é.", "Tem baú naquelas ruínas. Meu primo foi buscar em agosto. Se encontrar com ele, avisa que o almoço esfriou.", "A água da fonte cura tudo, mas não é para beber. Tá vendo aquele homem latindo? Então.", "Quando o outro brilhar vermelho, sai de perto! Meu cunhado ficou para ver o que era. Ele viu.", "Tremeu tudo ontem e caiu o quadro da minha sogra. Se foi você, muito obrigado."]
const TALK_BAD := ["Ah, não. Esconde a louça, Marta!", "Você quebrou a minha cerca. Aí voltou para pedir desculpa e quebrou a outra.", "Estavam falando mal de você, mas eu defendi. Falei que você quebra as coisas de todo mundo por igual."]
const MENTOR := ["Você não tinha que estar em outro lugar?", "Olha quem apareceu! Já comeu? Não importa, vai comer de novo.", "Ainda falta coisa. Tá marcado no mapa, com uma estrela enorme. Não tem como errar. Eu sei que você vai errar."]
const JOB := {"bando": "Os Cobradores levaram a minha vaca e deixaram recibo. 'Uma vaca, usada.' Traz ela de volta?", "reliquia": "Meu avô enterrou um tesouro numa ruína e fez um mapa para a gente achar. Aí enterrou o mapa junto. Dá uma olhada lá? O que tiver é seu.", "entrega": "Leva essa carta de amor para a outra vila? E não lê! ...Tá, lê, e me fala se 'seus olhos parecem dois olhos' ficou bom."}
const JOB_TALK := ["Entregou? Riu ou chorou? ...As duas coisas? Isso é bom?", "Termina o que você já pegou, vai. Eu tenho três cercas pela metade, eu entendo. Mas termina.", "Hoje não tem nada. Da última vez que eu falei isso, levaram a vaca. Então volta amanhã."]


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
