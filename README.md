# Super World

Jogo de luta 3D original para Android, em Godot 4.3. Projeto pessoal.

- O APK é exportado com o preset "Android" (a versão web é publicada pelo workflow "Deploy Web").
- Boneco base e parte das animações: Quaternius (CC0). Demais animações, efeitos e sons são do próprio projeto.

## Atualizações
O app baixa os dados novos ao abrir. Para publicar uma versão: aumente `config/build` e `config/version` em `project.godot` e envie para `main`.
Só aumente `config/apk_min` (junto com `version/code`) quando a mudança exigir um APK novo: motor, permissões, ícone ou `boot.gd`.
