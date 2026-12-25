# Super World

Jogo de luta 3D original para Android, em Godot 4.3. Projeto pessoal.

- O APK é exportado com o preset "Android" (a versão web é publicada pelo workflow "Deploy Web").
- Base dos personagens (rosto, cabelo e roupa): modelos de amostra do VRoid Studio, da pixiv (CC0), refeitos para este esqueleto.
- Boneco base e parte das animações: Quaternius (CC0). Demais animações, efeitos e sons são do próprio projeto.

## Atualizações
O app baixa os dados novos ao abrir. Para publicar uma versão: aumente `config/build` e `config/version` em `project.godot` e envie para `main`.
Só aumente `config/apk_min` (junto com `version/code`) quando a mudança exigir um APK novo: motor, permissões, ícone ou `boot.gd`.

## Movimentos e vozes

- Andar, trotar, correr e parte dos gestos das cenas vieram do CMU Graphics Lab Motion Capture Database (mocap.cs.cmu.edu), criado com apoio da NSF EIA-0196217, de uso livre. Os clipes foram adaptados ao esqueleto do jogo.
- Vozes das cenas filmadas: geradas com ElevenLabs.
- Efeitos `an_*.wav`: sintetizados para o jogo (`tools/sons_anime.py`).


Arvores: malhas geradas por tools/arvores.py (do proprio projeto). Cascas do tronco (texturas/cascas.png): fotos de Poly Haven (bark_brown_02 e bark_willow_02, CC0) e TextureCan (pinheiro, licenca livre), recortadas a partir do pacote ez-tree de Daniel Greenheck (MIT).
