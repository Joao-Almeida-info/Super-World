extends RefCounted
# História original do Super World: "A Copa Estrondo". Um capítulo por planeta. "@" no começo = fala do protagonista.
# Passos: 0 falar com quem ajuda, 1 vencer os Cobradores, 2 usar uma fonte, 3 vencer o campeão, 4 voltar.

const STEPS := ["Fale com %s", "Bote os Cobradores para correr", "Recarregue em uma fonte de ki", "Desafie %s", "Volte até %s"]
const CH := [
	{
		"title": "Capítulo 1: Entrega Especial", "mentor": "Mestra Ione", "boss": "Brann, o Padeiro de Pedra",
		"look": {"sex": 0, "face": 2, "race": "Rochoso", "build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 2, "iris": 3, "marks": 0, "extra": 5, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"mlook": {"corpo": 5, "sex": 1, "face": 4, "race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 6, "c1": 3, "c2": 2, "c3": 1, "height": 0, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"intro": ["%ele:formulario", "<oferece+perto|recua>Assina aqui.", "%ele:", "%eu:formulario:le", "<pensa>@O que é isso?", "<braços>Reclamação de cliente. Assina.", "%eu:formulario=assinado:le", "<assina|sim>@...Tá. Pronto.", "%foco", "<aponta|susto>Parabéns. Você acabou de entrar na Copa Estrondo.", "<susto+longe|braços>@QUÊ?", "<conta>O resto eu já preenchi. 'Experiência em luta: foi separar uma briga de casal.'", "<abre|nao>@E eu separei, não separei?!", "#hospital", "<ri>Apanhou dos dois e ainda ficou todo enfaixado.", "@Mmf mm mmmf, mmf mmmf?!", "#", "%foco", "<nada>@'Contato de emergência: Ione. Não ligar depois das nove'?!", "<ombros>Eu durmo cedo.", "<abre>@E se eu morrer às dez?", "<ombros>Aí a gente resolve de manhã.", "<pensa>@...E o que eu ganho?", "<conta>Uma luta com o dono da Copa.", "@E se eu ganhar dele?", "#silencio", "<lado>Manda ele vir jantar.", "%eu:", "%ele:mapa", "%foco", "<aponta|sim>A primeira luta é o Brann, da padaria. Os Cobradores fecharam a estrada, então passa por cima deles. Marquei no mapa."],
		"camp": ["O chefe deles foge gritando que isso vai constar em ata. Volta. Esqueceu a ata. Foge de novo."],
		"shrine": ["A placa diz 'água quentinha'. A placa mente. Você solta um grito que a vila inteira vai comentar no jantar."],
		"pre": ["#graca", "%cena:maquininha:-1.5:1.1", "<oferece>Senha?", "<olha>@Que senha?", "%foco", "<aponta>Ali na maquininha.", "%eu:senha=42", "%foco", "<nada>@...Quarenta e dois.", "%ele:placa=39", "<grita|recua>Tá no trinta e nove. TRINTA E NOVE!", "<olha>@Trinta e nove o que-", "%ele:placa=40", "<grita|susto>QUARENTA!", "<olha>@Ma-ma-mas só tem eu aqui?!!", "%ele:placa=41", "<olha>QUARENTA E UM! ...Ninguém?", "%ele:placa=42", "%foco", "<grita>QUARENTA E DOIS!", "<grita|recua>@EU!", "%ele:", "<abre>Boa tarde! Em que posso ajudar?", "<coca>@Opa! Demorou, hein? ...Lutar."],
		"spare": ["%eu:senha=42", "Brann, no chão, estica a mão. Você estica a sua. Ele queria a senha. 'Tenho que dar baixa', diz."],
		"absorb": ["%eu:senha=43", "%foco", "Para a revanche, ele faz você pegar outra senha. É a quarenta e três. Você espera. No fim, ele ensina como põe o peso no soco."],
		"depois_by": "Brann, o Padeiro de Pedra", "depois": ["<aponta>Ih. Ligaram o telão.", "#telao", "[Barão Vorath]Parabéns ao classificado... Primo, quem escreveu isso aqui?", "[Barão Vorath]Isso é um nome?", "#silencio", "#fase2", "[Barão Vorath]...", "[Barão Vorath]Faz de novo.", "#", "<peito>@...Fazer o quê?", "<oferece>Leva um pão. Tá do seu tamanho."],
		"end": ["%ele:cebolinha", "<lado>E aí?", "<abre>@Ganhei do Brann.", "<lado>Hm. Então agora é Rubra. Procura o Tavo, que ele tem uma panela minha.", "<inclina+perto|costas>@...A senhora tá chorando?", "#graca", "%foco", "<costas>É cebolinha.", "<explica>@Mas cebolinha não faz chorar. Quem faz chorar é a cebo-", "<frente+grita|susto+longe>CAI FORA DAQUI, {MOLEQUE|MOLECA}!"],
	},
	{
		"title": "Capítulo 2: Quem Chegar Primeiro", "mentor": "Tavo", "boss": "Sahra, a Mais Rápida de Todas",
		"look": {"corpo": 1, "sex": 1, "face": 6, "race": "Ferino", "build": 1, "hair": 14, "hairc": 10, "skin": 4, "eyes": 4, "iris": 4, "marks": 3, "extra": 1, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 1, "acc": 1, "aura": 2},
		"mlook": {"corpo": 3, "sex": 0, "face": 3, "race": "Humano", "build": 2, "hair": 13, "hairc": 11, "skin": 3, "eyes": 5, "iris": 0, "marks": 1, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 2},
		"intro": ["#graca", "%ele:panela", "<susto>Panela? Que panela?", "%foco", "<aponta>@Essa na sua mão.", "%ele:capacete", "<cintura>Isso é um capacete.", "<aponta>@Tem sopa dentro.", "<ombros>Eu suo muito.", "%foco", "<inclina+perto|recua>@Tá escrito 'Ione' embaixo.", "<peito>Minha mãe também se chama Ione.", "#silencio", "%foco", "<braços>@E 'devolve, Tavo'?", "<triste>...Ela era brava.", "<frente+abre>Bom! A Sahra só luta com quem consegue acompanhar ela correndo. Eu conseguia.", "<ombros>@E parou por quê?", "<joelho>Joelho.", "<aponta>Os Cobradores encheram a pista de armadilha. Limpa lá para mim? Eu ia junto, mas...", "<braços>@Joelho.", "<joelho|testa>Joelho."],
		"camp": ["%eu:cartaz:le", "%foco", "No meio da sucata tem um cartaz com o seu rosto. 'Procura-se: coração barulhento. Paga-se bem. Barão Vorath.' Alguém desenhou um bigode. Ficou melhor."],
		"shrine": ["A água está pelando. Você entra fazendo 'ai, ai, ai' a cada dez centímetros. Um sapo assiste sem piscar."],
		"pre": ["#graca", "<abre>Oi! Então é você que-", "#some", "#volta", "<cintura|susto>...Voltei.", "<olha>@Onde você foi?", "<aponta|coca>Beber água. No mar. Continuando, eu-", "#some", "#bebe", "Voltei! Peguei um para você.", "@Um o quê?", "Não deu para ver, eu tava correndo.", "#silencio", "@...Sahra. Isso é um bebê.", "Foi mal kkkkk", "#some", "#volta"],
		"spare": ["Sahra cai sentada e fica olhando a linha de chegada. 'Então perder é assim.' Ela pensa um pouco. 'Demora, né?'"],
		"absorb": ["Sahra pede outra. Enquanto você diz 'me dá um minuto', ela já foi, voltou e lanchou. Ensina a arrancada dela para ver se você termina as frases mais rápido."],
		"depois_by": "???", "depois": ["#silencio", "<braços>Sai da Copa.", "<olha>@Quem é voc-", "#soco", "<nada|caido>Fica no chão.", "<inclina+perto|caido>...", "<inclina+perto|caido>Continua alto.", "<caido>@...Hã?", "<peito|caido>...Você tá comendo direito?", "<caido|costas>@Você acabou de me dar um SOCO!", "<costas|levanta>Come direito."],
		"end": ["%ele:panela", "<abre>Eu vi a corrida inteira daqui.", "<braços>@Durou três segundos.", "<ombros>Eu espirrei no meio, mas vi.", "<pensa>@O que o Barão quer com um coração barulhento?", "<explica|pensa>Ele tem uma porta que não abre. Faz trinta anos que ele empurra.", "<ombros>@Alguém já tentou puxar?", "<pensa>...", "<testa>...Rapaz.", "<aponta>@Foi ele? No joelho?", "<nega>Não. Eu caí correndo atrás dele.", "@E ele?", "Olhou para trás.", "@E voltou?", "#silencio", "<joelho>...Joelho.", "<aponta|sim>Vai lá em Glacius e fala com a Mirel, que ela entende de porta.", "<aponta>@Tá. E a panela?", "<costas>Que panela?", "@A moça do ingresso guardou o seu lugar.", "#silencio", "...", "<frente+triste>Ela ainda tá lá?", "<sim>@Tá. E o joelho?", "<abre>Que joelho?"],
	},
	{
		"title": "Capítulo 3: O Grande Roubo do Gelo", "mentor": "Mirel", "boss": "Oskar, o Dorminhoco",
		"look": {"corpo": 4, "sex": 0, "face": 6, "race": "Cristalino", "build": 2, "hair": 6, "hairc": 5, "skin": 11, "eyes": 2, "iris": 6, "marks": 2, "extra": 3, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 1},
		"mlook": {"corpo": 2, "sex": 1, "face": 1, "race": "Astral", "build": 0, "hair": 4, "hairc": 9, "skin": 8, "eyes": 3, "iris": 5, "marks": 4, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 4},
		"intro": ["<braços>@Eu ganhei duas lutas e não veio convite nenhum!", "<ombros>Trancaram o seu. Foi uma de visor.", "<olha>Tá no cofre do Barão. Quem vigia é o Oskar, que luta dormindo.", "%ele:plano", "%foco", "<inclina+perto>Fala baixo, que eu tenho um plano. São trinta e sete passos.", "#graca", "<grita>@TRINTA E SETE?!", "<inclina|recua>Fala BAIXO!", "<conta>Passo um: você bate nos Cobradores.", "<sim>@Tá, esse eu sei.", "<conta>Passo dois: a gente vai entrar de disfarce.", "<braços>@De quê?", "<lado>...ijo.", "#queijo", "@...E o passo três?", "Fugir dos ratos.", "@Mas por que a gente veio de quei-", "PASSO QUATRO! PASSO QUATRO!", "#"],
		"camp": ["Debaixo da neve tem uma nave quebrada. Mirel abraça a nave. Cai uma asa. 'Ela é tímida', diz Mirel."],
		"shrine": ["O gelo devolve o som do seu coração, com uma batida a menos. Você dá dois tapas no peito, como quem bate em controle remoto. Volta ao normal."],
		"pre": ["#graca", "%ele:travesseiro", "<dorme>Zzz... não, vó... eu já comi...", "<cutuca>@Oskar? Eu vim lutar.", "<dorme>Zzz... só mais um pedacinho, então...", "<ombros>@Eu não sou a sua vó.", "<dorme|olha>Zzz... a senhora tá tão magrinha, vó...", "<coca>@...A vó tá comendo direitinho, meu filho.", "#silencio", "<dorme|susto>Zzz... mas a vó morreu faz dez anos...", "<longe+testa>@...Eita. Agora *fudeu*."],
		"spare": ["Oskar acorda e fica um tempo sentado, pensando. 'Sonhei com a minha vó', ele diz. 'Ela me deu uma surra.'"],
		"absorb": ["Na revanche ele ronca mais alto. Você aprende a respirar no mesmo ritmo e quase dorme também. Mirel bate palma para acordar os dois. Só funciona com você."],
		"depois_by": "Oskar, o Dorminhoco", "depois": ["%ele:travesseiro", "<triste>@Oskar. Por que você dorme tanto?", "Minha vó contava história até eu dormir.", "Um dia eu acordei e ela não.", "#silencio", "@...", "Aí eu durmo. Vai que ela continua.", "<perto>@E ela continua?", "<olha>Hoje ela me deu um soco.", "<testa>@...Desculpa.", "<nega>Não.", "<peito>Foi bom ver ela."],
		"end": ["#graca", "%eu:queijo", "%ele:convite", "%foco", "<abre>O convite! Viu? Deu tudo certo!", "<triste>@Eu ainda tô de queijo.", "%ele:etiqueta", "<oferece>Ó, isso aqui tava junto.", "%foco", "<pensa>@'Remetente: Umbra. Frágil, não chacoalhar.'", "#silencio", "%foco", "<triste>@...Tem um desenho de bebê.", "<inclina+perto>É você?", "<triste>@Acho que sou eu.", "...", "%foco", "<aponta>Olha aqui no cantinho. 'Não deixar no frio. Gosta de música.'", "<peito|triste>Quem manda embora não escreve isso.", "@...", "<aponta|nada>A Luma, lá de Viridia, já morou em Umbra. Ela deve conhecer essa letra.", "<ri>Pode ficar com o queijo."],
	},
	{
		"title": "Capítulo 4: A Floresta que Anda", "mentor": "Luma", "boss": "Nhara, a Rainha do Mato",
		"look": {"sex": 1, "face": 2, "race": "Abissal", "build": 2, "hair": 11, "hairc": 8, "skin": 7, "eyes": 2, "iris": 2, "marks": 3, "extra": 4, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 0, "aura": 3},
		"mlook": {"corpo": 1, "sex": 1, "face": 0, "race": "Abissal", "build": 1, "hair": 9, "hairc": 7, "skin": 7, "eyes": 3, "iris": 6, "marks": 4, "extra": 4, "cut": 3, "c1": 2, "c2": 10, "c3": 3, "height": 1, "beard": 0, "voice": 0, "tail": 3, "acc": 0, "aura": 3},
		"intro": ["#graca", "%cena:arvore:-3.4:0.6", "%cena:pedra:2.6:0.8", "<abre>Oi! Cuidado onde pisa, que a ilha anda.", "%foco:arvore", "<aponta>@Quem quebrou essa árvore?", "<ombros>O vento.", "%foco:pedra", "<aponta>@E aquela pedra?", "<ombros>O vento também.", "%foco:pedra", "<inclina|lado>@Tem a marca de uma mão nela.", "<coca>...", "<lado>Ventou forte.", "<conta|frente>@Tem cinco ded-", "<grita|susto+longe>VENTOU FORTE.", "<abre|sim>Mudando de assunto! Os Cobradores amarraram a ilha. Eu fui lá pedir com educação.", "<pensa>@E aí?", "#plantados", "Ventou.", "#", "<conta>Ainda sobrou a metade deles. Solta a ilha para mim? Depois procura a Nhara, que ela treina quem vai para a final."],
		"camp": ["A corda arrebenta e a ilha sai correndo de alegria. A vila inteira vai junto, segurando a louça, com a calma de quem passa por isso toda terça."],
		"shrine": ["A água treme junto com o seu peito. Uma batida falha e falta ar por um segundo. Do outro lado da fonte, Luma para de falar no meio da frase."],
		"pre": ["Quer treinar? Segura isso aqui.", "@Isso o qu-", "#pedra", "Já volto.", "#fase2", "#fase3", "#fase4", "KKKKKKKKKKKKK!", "@...", "#fase5", "#", "#ataca"],
		"spare": ["Nhara, sentada no chão, olha para a sua testa e começa a rir de novo. 'Na final eu vou estar lá', ela diz, enxugando o olho. 'Leva um chapéu.'"],
		"absorb": ["Você pede revanche. Nhara vai buscar outra pedra. Você sai correndo. Ela chama isso de treino de velocidade."],
		"end": ["%eu:etiqueta", "<oferece+perto>Deixa eu ver a etiqueta.", "%eu:", "%ele:etiqueta:le", "%foco", "<longe>...É a letra da Nox. O braço direito do Barão.", "<ombros>@Você conhece ela?", "<costas>Conhecia.", "@A da luva?", "...", "#silencio", "%ele:recado", "%foco", "<frente+triste|susto>Chegou recado da sua vila. Levaram a Ione.", "#vazia", "#fase1", "#fase2", "#", "#silencio", "%eu:foto=escrita:le", "%foco", "@'Vorath, primeira luta. Perdeu e riu.'", "<triste>@...Ela não errava a conta.", "%eu:", "@Luma. Tem um buraco na parede da nave.", "Tem.", "@Foi o vento?", "Não.", "Dessa vez fui eu.", "#despertar", "#fase1", "@Ela cobriu o prato.", "#fase2", "@Ela sabia que eu ia demorar... e cobriu o prato.", "#fase3", "#fase4", "@Cadê a nave?", "#"],
	},
	{
		"title": "Capítulo 5: O Grande Estrondo", "mentor": "Mestra Ione", "boss": "Barão Vorath",
		"look": {"sex": 0, "face": 2, "race": "Astral", "build": 3, "hair": 12, "hairc": 4, "skin": 5, "eyes": 2, "iris": 4, "marks": 3, "extra": 2, "cut": 4, "c1": 4, "c2": 6, "c3": 13, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 1, "aura": 4},
		"mlook": {"corpo": 5, "sex": 1, "face": 4, "race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 6, "c1": 3, "c2": 2, "c3": 1, "height": 0, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"intro": ["#graca", "<grita+perto|susto>@MESTRA! EU VIM TE SALV-", "<inclina>Shhhh! Eles dormiram agora.", "<olha>@Eles quem?", "#guardas", "<susto>@...A senhora fez isso?!", "<ombros>Fiz feijoada.", "<conta>@Mas são quarenta guard-", "<cintura>Repetiram.", "#silencio", "#", "<peito>Senta. Eu preciso te contar uma coisa.", "<triste|susto>A Nox é sua irmã.", "@...", "<triste>Foi ela que te pôs naquela caixa. Para o Barão não usar o seu coração na porta.", "%eu:etiqueta:le", "%foco", "<peito>@'Frágil, não chacoalhar.'", "%eu:", "<peito|triste>Não era frescura. Cada estrondo gasta um pouco dele. Eu conto as batidas que faltam desde que você era bebê.", "<triste>@...Eu também conto.", "<perto>Eu sei.", "@E me inscreveu mesmo assim?", "<nega>Coração guardado na caixa não quebra.", "Também não serve para nada.", "@...", "<triste>@Eu não tava dormindo aquele dia.", "<ombros>Eu sei. Você ronca.", "%eu:bilhete=:le", "%foco", "<olha>@O bilhete da marmita tá em branco.", "<lado>Acabou a caneta.", "%eu:", "%ele:feijoada", "%foco", "<oferece>Come primeiro."],
		"camp_by": "Capitã Nox", "camp": ["#silencio", "#nox", "#fase2", "@Oi.", "Você cresceu.", "...É claro que cresceu. Desculpa. Eu tinha ensaiado outra coisa.", "@Ensaia desde quando?", "Desde a caixa.", "@'Não deixar no frio. Gosta de música.'", "...Você não parava de chorar. Eu cantava, e você dormia.", "@Que música era?", "#ninar", "#fase3", "#silencio", "#fase4", "Quantas faltam?", "@Dá para hoje.", "#"],
		"shrine": ["Seu coração falha uma batida. A arquibancada, lá em cima, bate o pé e completa a que faltou."],
		"pre": ["#graca", "%cena:placar:-3.2:-1.5", "%ele:microfone", "<abre>Bem-vindos à grande final! O juiz é meu primo e o placar é meu tio.", "%foco:placar", "<olha>@E a torcida?", "<cintura>Comprada.", "<aponta>@Eles tão gritando o meu nome.", "<coca>...Comprei fiado.", "#silencio", "%ele:", "<lado>Ela ainda faz aquela sopa?", "<sim>@Faz.", "<ri>Com gengibre demais?", "<sim>@Demais.", "<triste>...", "<oferece>@Tem um prato seu lá.", "<costas>Trinta anos. Já esfriou.", "<perto>@Ela esquenta.", "<triste>...", "<frente+aponta|recua>Tarde demais, {moleque|moleca}."],
		"spare": ["Vorath olha para o placar. O tio dele pensa muito e vira o número a seu favor. 'Até você, tio?' Aí Vorath começa a rir, e demora para parar."],
		"absorb": ["%eu:taca", "%foco", "Você levanta a taça. É mais leve do que parece. 'É oca', diz Vorath. 'Sempre foi. Eu nunca contei para ninguém.'"],
		"end": ["#silencio", "#porta", "Ganhou.", "@Ganhei.", "Deixa eu ver essa mão. Isso vai inchar.", "@Mestra... tem uma placa na porta.", "#fase2", "'Puxe.'", "#fase3", "[Barão Vorath]...Tava suja. Não dava para ler.", "#fase4", "@Quanto tempo para todo mundo sair?", "[Nox]Tá maluco?! Você não pode fazer iss-", "@QUANTO TEMPO?!", "[Nox]No... no máximo uns dez minutos...!", "#fase5", "@Vai. Todo mundo.", "#fase6", "[Mirel]Eu tenho um plano! São trinta e sete passos. Passo um... passo um...", "[Tavo]Toma. É a panela da Ione. Eu devolvo.", "@Que panela?", "#fase7", "[Oskar]...Tchau, vó.", "#fase8", "[Nox]Eu acabei de te achar.", "@Canta aquela.", "#ninar", "#fase9", "#silencio", "#fase10", "#ninar", "#fase11", "@~A senhora... tá chorando?", "É cebolinha.", "@~Mas cebolinha... não faz... chorar.", "...", "@~Guarda... o meu prato.", "{nome}...", "@~Cai... fora daqui... mestr-", "#fase12", "#fase13", "#silencio", "#fase14", "#fase15", "#prato", "#fase1", "#"],
	},
]
# a cena final completa (ele segura a porta) entra com as cutscenes; até lá a versão curta para no gancho
# conversa no meio da luta de chefe: [segundo da música, falas]
const FIGHT := [
	[[5, ["Espera! Tá cheirando queimado?", "@É o meu cabelo!", "Ah, bom. Achei que era o pão."]], [18, ["Vai querer mais alguma coisa?", "@Respirar!", "Tá em falta."]], [31, ["PAUSA! O pão!", "@Sério?!", "...Faltam dois minutos. Continua."]], [43, ["@Quanto tá o quilo?", "Do soco?", "@Do pão!", "Ah. Doze."]], [54, ["Se eu cair, você tira a fornada das seis!", "@Eu não sei fazer isso!", "Então não me derruba!"]]],
	[[5, ["Você pisca muito.", "@É poeira! Que VOCÊ levantou!"]], [17, ["Volto já.", "@Não, não, n...", "Voltei. O que você ia falar?", "@Esqueci!"]], [30, ["@Fica quieta um segundo!", "Um.", "...Pronto. Fiquei."]], [42, ["Já cansou?", "@Não!", "Sua perna tá tremendo.", "@É frio!", "Aqui faz cinquenta graus."]], [54, ["Ninguém nunca durou tanto comigo.", "@Quanto deu?", "Um minuto.", "@SÓ?!"]]],
	[[5, ["Zzz... vó... a senhora tá batendo forte...", "@Desculpa, meu filho!"]], [17, ["Zzz... mas a vó não sabia voar...", "@A vó fez um curso."]], [29, ["Zzz... vó... cadê o vô?", "@...Tá estacionando."]], [41, ["Zzz... canta aquela música, vó...", "@Qual?!", "Zzz... a senhora esqueceu?...", "@Canta você primeiro!"]], [53, ["Zzz... te amo, vó...", "@Ah, não. Agora eu não consigo bater nele."]]],
	[[5, ["Tá nervosinho por quê?", "@O PASSARINHO, NHARA!", "KKKKKKKK"]], [17, ["Ainda tem um pouco aí, ó.", "@Onde?!", "Na sobrancelha."]], [30, ["Cadê a minha pedra?", "@Caiu.", "Era a minha preferida!"]], [42, ["Três meses, e você não largou?", "@A senhora falou JÁ VOLTO!"]], [54, ["Você aguentou até a primavera. Ninguém passou do outono.", "@...Isso foi um elogio?", "Limpa a testa."]]],
	[[5, ["Juiz! Falta!", "@Eu nem encostei!", "Falta de respeito!"]], [15, ["Tio, quanto tá o jogo?", "@Ele virou o placar de costas.", "...Tio?"]], [30, ["Ela entrou na frente. Você viu. Ela que entrou na frente!", "@..."]], [42, ["Fala alguma coisa!", "@..."]], [53, ["Eu não sei perder.", "@É fácil. Dói e depois passa."]]],
]
# quando o chefe acerta um golpe forte
const FIGHT_HIT := [["Acompanha café?", "Esse é por conta da casa.", "Próximo!"], ["Devagar, hein?", "Esse eu dei ontem. Chegou agora.", "Dormiu?"], ["Zzz... desculpa, vó...", "Zzz... foi sem querer...", "Zzz... pênalti..."], ["Concentra!", "KKKKKK desculpa, eu lembrei do passarinho.", "Agora eu não esqueci!"], ["Trinta anos!", "Primo, anota essa!", "Doeu? Em mim também dói."]]
const MOB_HELLO := ["Boa tarde! Tem um minutinho para falar da sua dívida?", "Dá para parcelar em até três socos.", "Aviso logo que eu não ganho hora extra.", "Pode assinar aqui antes? É só para constar.", "Meu chefe tá olhando. Finge que tá doendo.", "Eu era padeiro, sabia? Eu era feliz."]
const MOB_BYE := ["Eu vou... pedir demissão...", "Anota aí... acidente de trabalho...", "Ainda bem... que hoje é sexta...", "Avisa minha mãe... que eu não vou almoçar..."]
const NAMES := ["Aro", "Bela", "Ciro", "Dalva", "Enzo", "Flora", "Gael", "Hilda", "Ivo", "Jurema", "Kito", "Lena", "Murilo", "Nadir", "Odete", "Pilar", "Quim", "Rosa", "Saulo", "Tina", "Ugo", "Vera", "Zeca", "Yara"]
const TALK_GOOD := ["É você da Copa! Meu filho pulou do telhado te imitando e caiu em cima do irmão. Os dois estão bem e com raiva de você.", "Fica para o jantar! Só não repete na frente da minha sogra, que ela anota.", "Eu sempre acreditei em você. Não pergunta para ninguém em quem eu apostei."]
const TALK_MID := ["Você que voa: tem uma pipa no telhado do templo desde março. É do monge. Ele finge que não é.", "Tem baú naquelas ruínas. Meu primo foi buscar em agosto. Se encontrar com ele, avisa que o almoço esfriou.", "A água da fonte cura tudo, mas não é para beber. Tá vendo aquele homem latindo? Então.", "Quando o outro brilhar vermelho, sai de perto! Meu cunhado ficou para ver o que era. Ele viu.", "Tremeu tudo ontem e caiu o quadro da minha sogra. Se foi você, muito obrigado."]
const TALK_BAD := ["Ah, não. Esconde a louça, Marta!", "Você quebrou a minha cerca. Aí voltou para pedir desculpa e quebrou a outra.", "Estavam falando mal de você, mas eu defendi. Falei que você quebra as coisas de todo mundo por igual."]
const MENTOR := ["Você não tinha que estar em outro lugar?", "Olha quem apareceu! Já comeu? Não importa, vai comer de novo.", "Ainda falta coisa. Tá marcado no mapa, com uma estrela enorme. Não tem como errar. Eu sei que você vai errar."]
const JOB := {"carona": "Me leva até a outra vila? Nas costas mesmo. Meu burro foi na frente e não quer papo comigo.", "bando": "Os Cobradores levaram a minha vaca e deixaram recibo. 'Uma vaca, usada.' Traz ela de volta?", "reliquia": "Meu avô enterrou um tesouro numa ruína e fez um mapa para a gente achar. Aí enterrou o mapa junto. Dá uma olhada lá? O que tiver é seu.", "entrega": "Leva essa carta de amor para a outra vila? E não lê! ...Tá, lê, e me fala se 'seus olhos parecem dois olhos' ficou bom."}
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


# primeira vez na câmara de gravidade, com o Tavo
const GRAV := ["#graca", "Gravidade dez vezes. Pronto?", "@Nasci pron-", "#gravidade", "Tudo bem aí?", "@Tô... procurando... uma moeda.", "Achou?", "@...Tem duas.", "#fase2", "...Quem ficou lá fora para desligar?", "#"]

# no meio da final. Ele não diz uma palavra
const ODIO := ["#silencio", "#odio", "#fase1", "Ela sempre foi mole.", "#fase2", "...Para aí.", "#fase3", "EU MANDEI PARAR!", "#fase4", "#"]
