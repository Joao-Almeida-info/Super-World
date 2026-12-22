extends RefCounted
# História original do Super World: "As Cinco Centelhas". Um capítulo por planeta.
# Passos: 0 falar com o mentor, 1 limpar acampamento, 2 descansar num santuário, 3 vencer o Guardião, 4 voltar ao mentor.

const STEPS := ["Fale com %s", "Derrote o bando do Eco", "Descanse em um santuário", "Enfrente %s", "Volte até %s"]
const CH := [
	{
		"title": "Capítulo 1: O Pulso", "mentor": "Mestra Ione", "boss": "Brann, o Muro Partido",
		"look": {"race": "Rochoso", "build": 3, "hair": 7, "hairc": 11, "skin": 10, "eyes": 2, "iris": 3, "marks": 0, "extra": 5, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 0},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Você acordou. Três dias dormindo na beira da estrada, com o chão tremendo a cada respiração sua.", "Escute. Há mil anos existia um mundo só. Algo o quebrou em cinco, e nós chamamos isso de a Fratura.", "Cada pedaço guarda uma Centelha, e cada Centelha tem um Guardião. O nosso se chama Brann. Ele levantou as muralhas desta terra com as mãos.", "Há um mês ele parou de falar. Gente vazia, com olhos acesos, anda atrás dele. Nós chamamos de Eco.", "Um bando do Eco acampou aqui perto. Se o seu Pulso é o que eu penso, eles vão sentir você chegar. Marquei no mapa."],
		"camp": ["O último cai sorrindo e diz, com uma voz que não é dele: 'Então a sexta acordou.'"],
		"shrine": ["Quando você toca a pedra, o chão responde no ritmo do seu peito. Os santuários conhecem você.", "Uma imagem passa rápido: cinco luzes em volta de um lugar vazio."],
		"pre": ["Fui eu que ergui cada pedra. Por que só escuto elas rachando?", "Você também tem o Pulso. Tire essa voz de mim, ou caia comigo."],
		"spare": ["Brann se ajoelha. O brilho sai dos olhos dele. 'Vou consertar o que derrubei. Quando a noite de Umbra chamar, eu vou.'"],
		"absorb": ["A luz de Brann entra no seu peito e queima. As muralhas ao longe começam a ruir em silêncio."],
		"end": ["Então é verdade. O Pulso que você carrega é da mesma matéria das Centelhas.", "Existe um caçador em Rubra que viu a Fratura por dentro. Procure Tavo. Abra o mapa e escolha o planeta."],
	},
	{
		"title": "Capítulo 2: Vento de Ferro", "mentor": "Tavo", "boss": "Sahra, Vento de Ferro",
		"look": {"race": "Ferino", "build": 1, "hair": 14, "hairc": 10, "skin": 4, "eyes": 4, "iris": 4, "marks": 3, "extra": 1, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 1, "acc": 1, "aura": 2},
		"mlook": {"race": "Humano", "build": 2, "hair": 13, "hairc": 11, "skin": 3, "eyes": 5, "iris": 0, "marks": 1, "extra": 0, "cut": 6, "c1": 1, "c2": 6, "c3": 8, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 2},
		"intro": ["Não aponta essa luz para mim. Já perdi um olho para ela.", "Eu guiava caravanas. Sahra corria na frente e o vento abria caminho. Agora ela corre atrás das caravanas.", "Fui até a borda da Fratura uma vez. Sabe o que tem lá? Pegadas. Uma pessoa só, andando para dentro.", "O Eco montou acampamento nas torres. Acaba com eles e ela vai aparecer. Ela não suporta quem é rápido."],
		"camp": ["Entre as coisas do bando há um diário sem dono. A última página diz: 'Quebrei para que ela não acabasse com tudo. Me perdoem.'"],
		"shrine": ["A pedra está quente. Desta vez a imagem demora: alguém com as suas mãos segura as cinco luzes e aperta."],
		"pre": ["Você é lento por dentro. Dá para ouvir a dúvida batendo.", "Corre. Se eu alcançar, acabou."],
		"spare": ["Sahra respira como quem para depois de anos. 'O vento é meu de novo. Ele vai saber achar você.'"],
		"absorb": ["O vento morre de uma vez. A areia cai do ar toda junta, e o silêncio pesa."],
		"end": ["Você também viu as pegadas, não viu? Está na sua cara.", "Em Glacius tem uma arquivista, Mirel. Ela guarda nomes que ninguém devia lembrar. Pergunta pelo seu."],
	},
	{
		"title": "Capítulo 3: O Nome no Gelo", "mentor": "Mirel", "boss": "Oskar, a Vigília",
		"look": {"race": "Cristalino", "build": 2, "hair": 6, "hairc": 5, "skin": 11, "eyes": 2, "iris": 6, "marks": 2, "extra": 3, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 0, "aura": 1},
		"mlook": {"race": "Astral", "build": 0, "hair": 4, "hairc": 9, "skin": 8, "eyes": 3, "iris": 5, "marks": 4, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 4},
		"intro": ["Fale baixo. O gelo daqui guarda som, e eu ainda estou catalogando o século passado.", "Seu nome não está nos registros. Há um espaço raspado onde ele devia estar, em todos os livros. Mil anos de livros.", "Oskar vigiava essa página. Ele nunca dormiu, para ninguém ler. Agora vigia de olhos acesos e congela quem chega perto.", "O Eco protege a trilha. Passe por eles e me traga a verdade, mesmo que doa."],
		"camp": ["Congelado na fogueira há um bilhete: 'A Vigília acaba quando a sexta lembrar.'"],
		"shrine": ["Você se vê de costas, mil anos atrás, diante de um mundo inteiro. Do outro lado, uma fome sem rosto."],
		"pre": ["Eu guardei o seu segredo por mil invernos. Você me pediu.", "Volte a dormir. Se lembrar, ela também acorda."],
		"spare": ["Oskar fecha os olhos pela primeira vez. 'Descansar... Me chame quando a noite chegar. Só não antes.'"],
		"absorb": ["O gelo racha em linhas retas, como páginas sendo viradas. Oskar vira neve."],
		"end": ["A página dizia: 'A sexta Centelha partiu o mundo por vontade própria, para prender a Fome entre os pedaços.'", "Era você. Não o vilão desta história, nem o herói. Só quem decidiu.", "Luma, em Viridia, cuida de quem se arrepende. Vá até ela."],
	},
	{
		"title": "Capítulo 4: Raiz Profunda", "mentor": "Luma", "boss": "Nhara, Raiz Profunda",
		"look": {"race": "Abissal", "build": 2, "hair": 11, "hairc": 8, "skin": 7, "eyes": 2, "iris": 2, "marks": 3, "extra": 4, "cut": 5, "c1": 5, "c2": 7, "c3": 12, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 0, "aura": 3},
		"mlook": {"race": "Abissal", "build": 1, "hair": 9, "hairc": 7, "skin": 7, "eyes": 3, "iris": 6, "marks": 4, "extra": 4, "cut": 3, "c1": 2, "c2": 10, "c3": 3, "height": 1, "beard": 0, "voice": 0, "tail": 3, "acc": 0, "aura": 3},
		"intro": ["Sente aqui. As árvores disseram que você vinha com os ombros caídos.", "Nhara segurou este planeta com raízes quando tudo se partiu. Ela sabe que foi você. E nunca contou a ninguém.", "O Eco não é uma doença. É a Fome, falando pelas rachaduras. Quanto mais os mundos se afastam, mais alto ela fala.", "Liberte Nhara. Depois você vai ter que escolher de novo, e desta vez acordado."],
		"camp": ["As raízes engolem o acampamento sozinhas, como se só esperassem você terminar."],
		"shrine": ["A Fome fala com a sua voz: 'Você me prendeu para não precisar me vencer.'"],
		"pre": ["Filho da Fratura. Eu te perdoei no primeiro ano.", "Mas ela aprendeu a usar o meu carinho como corda. Corte. Não hesite."],
		"spare": ["Nhara encosta a testa na sua. 'Agora são quatro mãos segurando a corda. Vai.'"],
		"absorb": ["As flores fecham todas ao mesmo tempo. Você fica mais forte, e mais ninguém canta no vale."],
		"end": ["Resta Umbra. Vorath foi o primeiro a ouvir a Fome, e o único que gostou.", "Ione já está lá. Ela sempre soube que esse dia vinha."],
	},
	{
		"title": "Capítulo 5: A Fome", "mentor": "Mestra Ione", "boss": "Vorath, o Primeiro Eco",
		"look": {"race": "Astral", "build": 3, "hair": 12, "hairc": 4, "skin": 5, "eyes": 2, "iris": 4, "marks": 3, "extra": 2, "cut": 4, "c1": 4, "c2": 6, "c3": 13, "height": 1, "beard": 0, "voice": 0, "tail": 4, "acc": 1, "aura": 4},
		"mlook": {"race": "Humano", "build": 0, "hair": 10, "hairc": 3, "skin": 2, "eyes": 3, "iris": 0, "marks": 5, "extra": 0, "cut": 3, "c1": 3, "c2": 2, "c3": 1, "height": 1, "beard": 0, "voice": 0, "tail": 0, "acc": 1, "aura": 0},
		"intro": ["Fui eu que achei você na estrada. Não por acaso. A minha família espera essa estrada há quarenta gerações.", "Vorath abriu a porta e deixou a Fome entrar nele. Se ele cair, ela fica solta, e só você pode decidir o que vem depois.", "Quem você poupou está a caminho. Quem você absorveu está dentro de você. As duas coisas vão pesar."],
		"camp": ["Não sobrou voz nenhuma neles. Só um zumbido, no ritmo do seu Pulso."],
		"shrine": ["Nenhuma visão desta vez. Só o seu reflexo na pedra, esperando."],
		"pre": ["Mil anos com fome, por causa da sua covardia. Olhe em volta: é isto que sobra quando alguém foge.", "Venha, sexta Centelha. Termine o que começou."],
		"spare": ["Vorath ri, já sem força. 'Então olhe para ela. Olhe de verdade.' A Fome sai dele e para diante de você."],
		"absorb": ["Você toma o que restava de Vorath. Por um instante a Fome é sua, e ela conhece todos os seus nomes."],
		"end": ["Acabou a parte de lutar. Agora é a parte difícil. A Fome só existe porque há um vazio entre os mundos."],
	},
]
const FINAL := {
	"unir": ["Você abre as mãos e devolve as cinco luzes ao lugar vazio no centro.", "Os céus se encostam. Montanhas de Rubra tocam a neve de Glacius. Sem vazio, a Fome não tem onde morar.", "O seu Pulso fica no mundo inteiro. E você, pela primeira vez, só anda pela estrada.", "FIM. O mundo continua aberto: explore à vontade."],
	"guardar": ["Você entra no vazio e senta diante da Fome. 'Desta vez eu não fujo. Fico e escuto.'", "Os cinco mundos seguem separados, cada um com o seu céu. As pontes serão feitas a pé, por quem quiser.", "Dizem que, em noite clara, há uma sexta luz no meio das outras.", "FIM. O mundo continua aberto: explore à vontade."],
}
const NAMES := ["Aro", "Bela", "Ciro", "Dalva", "Enzo", "Flora", "Gael", "Hilda", "Ivo", "Jurema", "Kito", "Lena", "Murilo", "Nadir", "Odete", "Pilar", "Quim", "Rosa", "Saulo", "Tina", "Ugo", "Vera", "Zeca", "Yara"]
const TALK_GOOD := ["É você! Meu filho não para de imitar o seu voo.", "Fica para o jantar. Aqui você não paga.", "Dormimos melhor desde que você passou por aqui."]
const TALK_MID := ["Se for voar, sobe devagar. O telhado é novo.", "Vi luzes nas ruínas ontem. Eu não chegaria perto sem saber lutar.", "Os santuários curam. Minha avó dizia que eles lembram da gente.", "Quando brilhar vermelho, não segura o golpe: sai da frente.", "Tem noite em que o chão pulsa. Hoje pulsou quando você pousou."]
const TALK_BAD := ["Leva o que quiser. Só não machuca ninguém.", "A gente soube o que você fez com o Guardião.", "Crianças, para dentro. Agora."]
