# Super World: guia para quem for mexer (gente ou Claude)

Jogo de luta 3D de mundo aberto para Android, em Godot 4.3 (GDScript, renderizador `gl_compatibility`). O dono é o João; ele decide história, visual e o que entra. Fale com ele em português simples, sem jargão. Ele joga no celular e não usa PC.

## Antes de tudo
- **A `main` vai direto para o celular de quem joga.** Todo push na `main` publica uma atualização. Trabalhe em uma branch e abra um pull request; quem junta é o João, depois de jogar.
- Puxe a `main` antes de começar: outra pessoa (ou outro Claude) pode ter publicado.
- Poucas atualizações, bem testadas, cada uma com várias melhorias.
- Nunca ponha senha, chave privada ou o keystore do APK no repositório, que é público. A chave `sb_publishable_...` do código é pública de propósito.
- História, falas e personagens: pergunte ao João antes de mudar.
- `DECISOES.md`: o que ele já decidiu e ainda não foi feito, e o que falta ele decidir. Leia antes de começar coisa nova.

## Regras da casa
- O jogo é 3D: confira modelo, mão e animação de todos os lados, nunca só de frente. Antes de publicar pose nova: frente, os dois lados, cima, baixo e de perto (o João cobra isso).
- Toda ação tem uma reação. Tudo precisa de um motivo.
- Animação escrita com cuidado de corpo humano: ombro, cotovelo, punho, dedo, peso.
- Rostos e corpos são estilo anime. Folha e pétala são malha, nunca imagem PNG.
- Não ganhe FPS deixando feio. Só o gráfico Baixo pode simplificar. Meta: 60 FPS no Baixo em um realme Note 70 (Mali-G57, fraco).
- Só a raça Hikarijin (`Áureo`) tem rabo (`Look.rabo`). Nenhuma outra, nem os Kemonojin.
- Não copie personagem, golpe ou música de outra obra. Material de fora só com licença livre, com crédito em `sounds/CREDITOS.txt` ou no README.
- Choro, riso e respiração são voz de ator, não efeito sonoro. Não gaste créditos de voz sem o João aprovar.
- Falas simples e com sentimento. Sem frase de efeito.

## Onde fica cada coisa (`scripts/`)
- `main.gd`: o jogo todo (câmera, botões, lutas, missões). `player.gd`: o herói. `enemy.gd`: inimigos. `fighter.gd`: corpo comum a todos.
- `anime.gd` monta rosto, cabelo e roupa; `barba.gd` faz barba e cabelo raspado em mechas; `garra.gd` afina a malha da camisa que alguém agarra.
- `poses.gd` e `pulos.gd`: animações feitas em código. `corpo.gd` + `surra.gd`: corpos guiados nas cenas (diz onde vai a mão, os ossos se resolvem).
- `cena.gd`, `filme.gd`, `capitulo1.gd`: as cenas. `story.gd`, `progress.gd`: capítulos e o que fica salvo.
- `guilda.gd`, `masmorra.gd`, `rastro.gd`: lugares jogáveis do capítulo 1.
- `parada.gd`: parar de andar e de correr. Planeja os últimos passos (onde e quando cada pé pousa), manda na velocidade e nas pernas; o pé pousado fica preso no chão. Tronco e braços são `p/para_a|c|d|e` + pé da frente. Voltou a andar, `larga()`. Três jeitos: andando, correndo (crava e dá um passo curto), disparada (derrapa).
- Braço cruzado: `Fighter._poe_cruz`. Quem manda é o cotovelo (caído, junto da costela, os dois na mesma altura); a mão vai até onde o antebraço deixa. Nunca leve a mão à força: em ombro largo o cotovelo sobe. As DUAS mãos vão para dentro, entre o braço e as costelas (pedido do João), com o polegar recolhido. Mexeu? Olhe a foto ampliada, não só de longe. O pano cede onde braço e mão encostam: `_apertos` diz quem aperta quem, `amassa` afunda a malha e `pregas` desenha as dobras (`shaders/anime.gdshaderinc`). Pele e faixa colada (`pano` = 0) cedem menos de um dedo, e a mão nunca amassa. Os ombros fecham para a frente (clavícula) e a ponta dos dedos entra no braço do outro lado; em braço fino (`magro`) ela para antes, senão sai por trás. A mão de cima pousa NO antebraço (`alto`), não dentro dele. Confira nos corpos todos, homem e mulher, com e sem camisa. Confira de cima também, com manga curta, manga grossa, colete e sem camisa.
- `rastro_lamina.gd` (a malha do rastro), `espadas.gd` (as que se acham pelo mundo e os números de cada uma).
- ESPADAS: oito, e nada é dividido entre duas (pedido do João: cada uma com sua lâmina, bainha, saque, jeito de atacar, poder, efeito e história). Ele também pediu para não parecer com vídeo de ninguém: o que sai delas é coisa de verdade em 3D pintada a nanquim, e a Nanquim rasga a PÁGINA, porque o mundo do jogo é desenho em papel. Vídeo que ele manda é inspiração, nunca cena copiada.
  - `forja.gd`: as peças de cada lâmina (`pecas`) e da bainha (`casa`), e onde ela dorme (`DORME`: costas, quadril, rim). `prancha.gd` põe no corpo, na mão e debaixo do pé; a Folha são duas (`par`, `pega_e`).
  - `estilos.gd`: uma letra por espada (v g f m s b q n) e as animações `lam_<letra>` + `i` guarda, `saca`, `guarda`, `1 2 3 4`, `c` carga, `x` poder. `GOLPES` tem dano, alcance e pressa; `SEQ` as sequências; `FIM` o que o direcional escolhe. Quem pergunta usa `Fighter.lam_nome("i")`.
  - `poder.gd` + `shaders/tinta_viva.gdshader`: o poder (Pesado segurado e solto) e a `marca` que o golpe forte deixa. Peça longe do nó some da tela: use `solto = true`. `pagina.gd` + `shaders/pagina.gdshader`: a página. `rastro_tinta.gdshader`: o rastro, um desenho por espada (`tipo`).
  - NA MÃO: `Fighter._empunha` fecha os dedos no cabo e acerta cotovelo e antebraço, por cima de qualquer animação. A lâmina nasce do lado do polegar: com o braço caído ela aponta para a FRENTE; mandar para trás torce o pulso (o João reclamou). Pose nova de espada? Rode `tools/pulso.gd`: giro acima de 90 é torção. NO CORPO: `prancha._no_corpo` mede a malha e encosta a bainha; `_tiras` são as correias que a prendem no cinto. Andando com a lâmina na mão, a esquerda segura a bainha (`Fighter._na_bainha`); nos outros movimentos ela desvia por fora.
  - Ela só volta para a bainha quando ele manda, ou quando a mão precisa estar livre (conversa, menu, mapa, gesto): `player._espada_passo`. Parado, descansa com ela baixa; `Fighter.play_rest` não faz gesto com a lâmina na mão.
  - Botões `pes` e `est` (`main.esp_on`): Pesado, no ar mergulha, no meio da sequência escolhe o fim; Estocada fura a guarda. Golpe novo precisa entrar em `GOLPES` e em `Poses.times`.
  - Confira SEMPRE pela câmera do jogo. Pintura nova entra em `Poder.aquece()`, senão trava na primeira vez.
- SOCO, KI E AURA são LUZ, não tinta: miolo branco quente, cor forte em volta, brilho macio, erosão com dois ruídos correndo. (Em 31/12/2026 tentei em pinceladas com contorno preto e o João reprovou; mandou pesquisar as melhores referências antes. Faça isso ANTES de qualquer efeito novo.)
  - Ordem do tempo: aviso, estouro (o quadro mais claro e maior, já no tamanho inteiro), e a maior parte gastando. Leve 0,3 s, forte 0,6 s. Forma segura e afina; não desbota.
  - `luz_ki.gd` e `luz_ki.gdshaderinc`: peças que todos dividem (clarão, faísca, anel, rampa de calor).
  - Aura: `ki.gd` + `ki_chama.gdshader` (uma folha atrás do corpo que recebe os ossos no plano da câmera, por isso a chama nasce na silhueta e nunca tampa o rosto), `ki_risco` (riscos em 3D), `ki_chao`. `_acende` é o estouro de ligar.
  - Soco: `estalo.gd` + `golpe.gdshader` (clarão, estrela, linhas de foco), `faisca`, `anel`.
  - Raio: `carga.gd` (a esfera nas mãos), `beam.gd` + `onda.gdshader`. Rajada: `blast.gd` + `ki_gota.gdshader`.
  - Pintura nova entra na lista de `elenco.gd`, senão trava na primeira vez.
- TRANSFORMAÇÕES E PODERES (pedido do João em 01/01/2027: caem de chefe, moram no inventário, transformar é botão; não existe mais Ímpeto). `dons.gd` é o catálogo (`FORMAS`, `PODERES`, `grau` de 1 a 5) e a luz que o chefe deixa (`caiu`, chamado em `main.on_enemy_defeated` e no fim da masmorra). `progress.dons/forma/poder/solto` guardam.
  - `formas.gd`: o botão, a cena e o que fica ligado. O GRAU manda no tamanho da cena: tempo, quantas vezes a força trava, quantos cortes de câmera (`_planos`), céu (`world.escuro`, `world.raio`), pedra que sobe. Tocar no meio adianta. Gasta ki; acabou o ki, acabou a forma, e ele fica fraco um tempo. O cabelo nunca vira ouro. `formas_poses.gd`: o corpo (`forma_1` a `forma_5`, `pod_*`), com a hora de romper em `ROMPE`. O grau 5 é casado com `music/presenca.ogg`: não mexa num sem o outro.
  - `poderes.gd`: o botão que era só da Onda. Poder novo precisa de corpo, ícone `icons/pod_<id>.svg` e foto.
  - `arsenal.gd`: a tela (menu, aba das espadas cruzadas). Regra dele: BATER O OLHO E JÁ SABER. Foto em tudo, tocou está em uso, três medidas em pontinhos. Fotos em `texturas/arsenal`: `tools/fotos_arsenal.gd` e depois `tools/fotos_arsenal.py`. Lista de botão com nome ele chamou de preguiçoso.
  - Confira com `tools/testes/dons.gd` (0 ruins), `tools/formas.gd` (filma) e `tools/poses_lados.gd` (qualquer pose de todos os lados; `MAO=1` mão de perto, `ROSTO=1` rosto, `ARMA=nanquim`).
- O GRITO (escolhido pelo João: o 5, em `tools/fontes/grito_5.mp3`): carregar ki, soltar e transformar. `tools/grito_ki.py` gera; `player.grita` e `cala_grito` tocam. Regras dele: um fôlego só, sobe até romper, a nota vem DESCENDO e acaba na catedral, e a pancada ecoa na mesma igreja. Corte seco ou pedaço colado ele chama de ridículo. A boca abre e fecha com a voz (`formas.BOCA`): mudou um, mude o outro. Só herói homem; a heroína ainda usa os gritos curtos.
- `player.troca_raca` (Ajustes do menu do jogo, sete toques na versão): troca a raça sem perder nada.
- Polegar: `Poses.polegar` parte de onde a PELE aponta (`POLE_PELE`), não do osso. Pelo osso, todo punho fechado do jogo ficava de polegar esticado, e o João viu.
- Histórias das espadas: `Espadas.HISTORIA`, na aba Espadas do Livro. Aprovadas pelo João palavra por palavra.
- Vozes de luta (`voz_*`) são gravações livres de gente, CRUAS: só o volume foi acertado. Não engrosse, distorça, corte nem estique, e não fabrique voz no computador: o João percebe e acha horrível. `fx.voice` quase não mexe no tom.
- `patas.gd`, `pedra_voo.gd`, `voo_raca.gd`: o que segura cada raça no ar. `nascer.gd`: sorteio da raça.
- `gelo.gd`, `pegadas.gd` e `shaders/frio.gdshaderinc`: a Serra Branca (região de neve; `world.neve()` faz a mesma conta do shader).
- A Nanquim (`shaders/rastro_tinta.gdshader`), espada pesada (`pesada` em `espadas.gd`). Sequência `lam_n1` a `lam_n3`; segurar PESADO carrega (Atacar nunca carrega: tocar é cortar; o teto do tempo até o corte está em `player._start_hit`) (`nq_carga`), soltar corta (`nq_solta`). O impacto tem que cair no quadro em que a lâmina chega: mexeu na pose, confira `times` em `poses.gd`. No treino livre ela é emprestada (`empresta`).
- `dentro.gd` + `shaders/desenho_luta.gdshader`, `papel_rasga.gdshader`: o Mundo de Dentro (vida abaixo de 40%, nível 10, só Humano por enquanto; cada raça terá o seu em `RACAS`). Ocupa o lugar de `main.masmorra` enquanto aberto. Todo dano no inimigo passa por `segura()`: ninguém morre lá dentro. Peças em `dentro_palcos.gd`; mexeu, rode `tools/dentro.gd`. O que briga tem cor viva, o cenário é só tinta.
- `tools/camadas.py`: os sons `gr_*` dos golpes grandes, em camadas. O auge de cada um tem hora marcada: mudou o tempo do golpe, mude lá.
- `sulco.gd`: o pé que arrasta (segurou pesado, aparou, freou). `player._quase` (desvio na cara) e `_perfil` (choque de perto) cortam a câmera por meio segundo, com espera de 8 a 9 s entre um e outro: não aumente. `Fighter.cortes` (0 a 3) são os riscos no rosto.
- `voo._vento_tela` + `shaders/vento_tela.gdshader`: riscos de vento na borda da tela.
- `rumo.gd`: quando não há história nem caso, aponta algo que existe e falta fazer, sem repetir o tipo. Coisa nova no mundo? Ponha em `_acha`.
- `tools/testes/robo.gd`: joga a história sozinho e conta os minutos de cada trecho (`CAP=0` história, `CAP=1` casos). Bom para achar tédio e travamento.
- `tromba.gd`: a emboscada. Alguém vem andando pela estrada, bate o ombro, conversa (`FALAS`), os dois se rodeiam e aí começa a luta. Quem desvia passa; quem bate antes, briga sem conversa. O inimigo com `roteiro` obedece a quem está nele.
- `casos.gd` (casos da guilda, em dados) e `irmaos.gd` (fogueiras dos Sete e a roda de pedra).
- `vigias.gd`: os encapuzados observando. São gente de corpo inteiro (NPC), sem efeito: chegam andando, percebem que foram vistos, vão embora, e só somem quando algo os tapa por inteiro da câmera (nunca à vista). Nunca ajudam nem se explicam.
- Botão Andar: `progress.n["andar"]`, lido em `player.gd` (`calmo`). O vento da neve é `Fighter.brisa`, posto em `vida.gd`; capa, cabelo e manto leem dele.
- `manto.gd` + `shaders/manto.gdshader`: o manto com capuz do trailer (veste no lugar do que está nas costas). Fecha andando e correndo, sem fresta (as abas se cruzam, `_junta_abas`), a barra fica acima do tornozelo, e `_por_fora` garante que perna e calça bufante ficam dentro. Abre na briga, junta neve (`suja`, `barra`). `capuz.gd` só recolhe o cabelo.
- `carrega.gd`: o carrossel de paisagens. Procura, baixa e troca a atualização ANTES de ler qualquer coisa do jogo, com barrinha e porcentagem; depois abre. Soma 100000 (`CASA`) ao número guardado para a tela antiga do APK (`boot.gd`, que só muda com APK novo) passar direto.
- `abertura.gd`: CANCELADA pelo João em 01/01/2027 (coisas se atravessando). Não toca sozinha nem está no menu; o código, o rap (`music/abertura_rap.ogg`, letra dele) e as peças `vistas.gd`, `exercito.gd`, `serra_corta.gd` ficam guardados. Não religue sem ele pedir. Quem cria o herói cai direto no jogo (`main._tem_heroi`, `tools/testes/entradas.gd` confere as três entradas).
- NADA ATRAVESSA NADA (a maior reclamação dele). Foto não pega isso: rode `tools/atravessa.gd`, que joga com cada espada e conta em quantos quadros bainha, lâmina, perna ou braço furam o pano (`ROUPA=manto|capa|ombro`, `ESPADAS=`, `BAIXO=`, `FILME=pasta`). Parado e andando tem que dar perto de zero. Mexeu em pano, espada, corpo ou animação? Rode antes de publicar.
- `pano.gd` `_aparta` (manto, dá a volta no corpo) e `_folha` (capa, folha nas costas): cada coisa de `Fighter.manto_coisas()` tem um lado, dentro ou fora do pano, e a casa do pano que está na direção dela vai para o lado certo. Peça nova que divide espaço com pano entra em `manto_coisas` ou `prancha.coisas`. De manto, espada da cintura desce em pé por baixo e a ponteira sai na barra; a das costas vai por cima.
- Foto pelo código: mire a câmera no fim do quadro e guarde a imagem no quadro seguinte. `force_draw` no meio mostra pano e corpo de quadros diferentes.
- `Fighter._cresce`: o corpo cresce com a velocidade (tronco deita, braço abre, ombro torce), aos poucos, entre as marchas de `walk_anim`. `tools/passada.gd` diz os números de 1,4 a 13 m/s: cada linha tem que ser um pouco maior que a de cima.
- `tema.gd`: a cara do jogo (cores, letras de `fontes/`, pinceladas de `texturas/ui/`). Tela nova puxa daqui: escolhido leva pincelada vermelha, o que se toca tem ouro. `placa.gd` é o nível, nome e vida no alto.
- `creator.gd`: criar personagem com o retrato de cada opção (`texturas/minis/<chave>.webp`, 8 por linha, 132 px). Opção nova em `look.gd` precisa de retrato novo. `palco()` é o ateliê, 420 m acima do chão.
- `mundo.gd` + `mundo_palcos.gd` + `shaders/desenho.gdshader`: o filme do mundo em nanquim. Quem anda pisa em `altura()`, a mesma conta da malha. Voz em `sounds/narra_mundo.ogg`, música nossa em `music/mundo.ogg`.
- `quintal.gd` + `dedo.gd`: a infância jogável, que é o tutorial. Ordem do começo: filme, quintal, cena do dedo (`main._infancia`).
- `online.gd` (sala e mensagens), `parca.gd` (corpo do amigo), `aliados.gd` (nome, vida, seta): jogar junto.
- `painel.gd` + `holo.gd` + `shaders/holo.gdshader`: o menu de dentro do jogo, uma folha curva de luz na frente do herói. Só abre com o pé no chão, o mundo não para e ele anda com ela aberta (`painel.andando()`). A tela mora num `SubViewport`; o toque vira ponto na curva (`holo.acerta`) e o indicador dele vai junto (`Fighter.dedo_em`). O tamanho lógico é `Holo.TAM`. Dois gestos, pedido do João: apontar é SÓ para clique; rolar é com DOIS DEDOS (indicador e médio, com anelar e mindinho recolhidos), copiado de um vídeo da mão dele: o punho puxa, os dedos vêm atrás, curvam para voltar. `Fighter.mao_fase` diz onde o gesto está (0 estendida, 1 dobrada) e `mao_gancho` a volta; puxar para baixo vai de 0 a 1, empurrar para cima é o contrário. Dedo parado, mão parada no meio. Menu aberto sem ninguém mexer: a mão espera no ar (`mao_para`, foto da mão do João); andando, ela desce. Nunca palma dura. A lista é nossa (`painel._desliza`): gruda no dedo, solta e freia sozinha (`L_FREIO`), encostar segura sem clicar (`pegou`), elástico na beirada. Abrir é `p/menu`, dois dedos riscando o ar, e a luz desce junto. `painel.aquece()` mostra a folha na tela de carregar: sem isso a primeira abertura trava. O espelho só desenha quem tem a marca `SO_ELE`. Arrastar fora da folha gira a câmera (`cy`) e o corpo vira atrás. Livro e Mapa abrem numa SEGUNDA folha (`holo2`, `_segunda`), com a primeira aberta do lado; `livro.gd` serve aos dois (papel no mural, luz com `folha`), e o mapa grande é um só, emprestado (`_mapa_casa`). A mão fica na linha do dedo de quem joga (`_alcanca`), nunca em cima do espelho, que mora na ponta direita. O punho dobra até uns 65 graus, sempre a partir do antebraço. É CLARA, de vidro branco com laranja no escolhido: pedido do João, não escureça. A criança usa a mesma tela, lisa e em tinta (`bolso`).
- `world.gd`, `cidade.gd`, `mata.gd`: mundo.

- Não existe ponto de volta: `main._guarda_lugar()` salva posição, altura e hora ao sair, e `_volta_lugar()` devolve. Quem mexe em `world.clock` numa cena devolve a hora depois.
- `nuvens.gd`: o céu que está na tela nunca é apagado nem trocado de uma vez. São três imagens em roda, a velha some enquanto a nova chega; qualidade nova entra só na próxima.
- Quadros por segundo: `main.quadros()`, `poe_quadros()` e `meta` (o que o gráfico adaptável persegue).

- Lugar fechado com briga: pelo menos 8 m de largura e 5 m de teto. A câmera de luta fica de lado, de 4 a 7 m.
- `Fighter.porta("p/...")`: só peito e braços fazem a animação, as pernas seguem a delas (puxar e guardar a espada voando ou correndo).
- Objeto `RefCounted` com `await` precisa de alguém segurando: solto, ele some na primeira pausa e o resto não acontece (foi assim que o arrozal ficou vazio).

- `tools/folego/`: peça em C que avisa o Android 13+ do ritmo do jogo, para o processador não baixar a marcha. `monta.sh PASTA` gera; a pasta entra como `res://folego/` só na cópia que vira APK (aqui tem `.gdignore`). O jogo usa em `perf.gd` se existir.
- `molhado.gd` + `shaders/molhado.gdshaderinc`: chão encharcado, poça com reflexo, anel e respingo. Chão novo que toma chuva inclui o `.gdshaderinc` e entra em `_mats()`. `fx.dust` vira água sozinho quando está molhado.
- `tools/dedos.gd`: já refinou a mão de `corpo_m/f.res` (a malha pulava a junta do meio do dedo e o punho fechado mostrava falha preta). Corpo novo? Rode nele.
- `models/anime/pelo_*.res`: barba e cabeça raspada prontas. Mexeu em `barba.gd`? Rode `tools/pelos.gd`.
- Gente, bicho e casa que aparecem no meio do voo: nunca calcular malha na hora. Arquivo pronto, outro fio, ou um pedaço por quadro.

## Tropeços conhecidos
- Em GDScript, `:=` falha quando a função chamada não tem tipo. Escreva o tipo.
- Shader ou ícone novo precisa de `godot --headless --import` antes de rodar.
- Ator guiado precisa de `_body_layers()` e depois `_soft(delta)`, senão rosto, cabelo e rabo ficam parados.
- Lugares fechados ficam 300 m acima do chão e usam `main.masmorra`.
- Mudou o formato das mensagens do online? Aumente `V` em `online.gd`.

- Viagem pelo mapa troca a origem do mundo sem mover os nós: quem cria gente fora de `places` usa `Casos.alinha()`.
- `? :` encadeado em shader precisa de `if`: o Godot lê errado.
- O Android 15 trava em 60 quem se declara jogo. Por isso o APK sai com `package/app_category=8` (vídeo), não 2 (jogo). Só muda com APK novo.

## Testar
```
godot --headless --import
godot --headless --fixed-fps 60 --path . -s tools/testes/testes.gd
```
A última linha tem que dizer `0 ruins`. O teste usa o progresso salvo da pasta do usuário: rode com `XDG_DATA_HOME` apontando para uma pasta vazia.

`tools/testes/rede.gd` põe dois jogadores na mesma sala: abra dois processos com `QUEM=a` e `QUEM=b` e a mesma `SALA=123456`.

## Publicar (só o João, ou com o sim dele)
Em 30/12/2026 o João deixou o sim dado para o Claude que trabalha com ele: conserto e melhoria testados (`0 ruins`) vão direto. História, falas, gasto de voz e qualquer coisa que apague progresso continuam precisando de pergunta. No resto ele prefere que se faça e mostre, sem "quer que eu faça?".

Aumente `config/version` e `config/build` em `project.godot` e junte na `main`. O GitHub monta tudo, e o jogo se atualiza ao abrir.
