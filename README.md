# Vale de Âmbar

Aventura original em primeira pessoa para Android ARM64, feita em Godot 4.5.1 com Vulkan Mobile. [Baixar o APK da última versão](https://github.com/levymtmr/my-world-game/releases/latest/download/Vale.apk).

Explore um vale de 48 × 48 blocos e reúna cinco âmbares. Segure Minerar mirando no bloco. Toque na barra inferior para escolher o material e use Colocar para construir. Os frutos vermelhos nas árvores são comida. Com a barra de alimentação acima de 65%, a vida se recupera. Quedas altas causam dano. Se morrer, você volta com os itens.

| Ação | Tela | Controle | Computador |
|---|---|---|---|
| Andar e olhar | Direcional e arrastar à direita | Analógicos | WASD e mouse |
| Pular | Pular | A | Espaço |
| Minerar | Segurar Minerar | RT | Botão esquerdo |
| Construir | Colocar | LT | Botão direito |
| Escolher bloco | Barra | LB e RB | 1 a 5 ou roda |
| Comer | Comer | X | E |
| Pausar | II | Start | Esc |

O mundo é salvo no aparelho a cada 15 segundos e ao pausar. O jogo funciona offline. O menu **Atualizar** consulta a última release, baixa o APK e confere SHA-256, versão, pacote e assinatura antes de abrir o instalador Android. Mantenha a instalação existente para preservar o mundo.

## Desenvolvimento

Abra project.godot no Godot 4.5.1. Para testar, defina GODOT com o caminho do executável e rode `bash tools/test.sh --headless`. O teste usa uma pasta de dados temporária.

Para Android use os templates oficiais 4.5.1, JDK 21, SDK Android 35 e build-tools 35.0.0 no PATH. Configure os caminhos no editor e defina ANDROID_HOME e JAVA_HOME. Nesta máquina, .local/env configura o ambiente. A chave local .local/vale.jks (alias vale) e .local/pass precisam de backup privado. Nunca inclua esses arquivos no Git.

## Publicação

1. Incremente version/code e version/name em export_presets.cfg e sincronize config/version em project.godot. Atualize RELEASE.md.
2. Faça o commit em main e rode `bash tools/publish.sh` com a árvore limpa. O script testa, exporta, inclui o instalador nativo, assina e envia main e a tag apk do commit em uma operação atômica.
3. O GitHub Actions verifica o certificado e publica Vale.apk e version.json na release. Um push avulso sem pacote assinado não publica uma atualização.

A versão inicial tem um mundo finito, uma partida local e controles padronizados. A instalação e o mapeamento precisam ser validados em hardware Android.

## Lia e a mineração na versão 0.2.0

Lia está perto do início da partida. Fale com ela por toque, Y ou F. O diálogo pausa a simulação. Use palavras digitadas ou respostas rápidas (direcional, A para escolher e B para fechar). Experimente `oi`, `nome`, `missão`, `âmbar`, `comida`, `entregar` e `tchau`. A troca consome um âmbar e rende três frutos uma única vez por mundo.

O RT atua sobre um bloco por aperto. Mantenha pressionado até o golpe terminar, solte e pressione de novo para o bloco seguinte. O toque permite mineração contínua.
