# Vale de Âmbar

Aventura original em primeira pessoa para Android ARM64, feita em Godot 4.5.1 com Vulkan Mobile. [Baixar o APK da última versão](https://github.com/levymtmr/my-world-game/releases/latest/download/Vale.apk).

Explore um vale de 48 × 48 blocos e funde uma vila com Lia. Segure Minerar mirando no bloco. Toque na barra inferior para escolher o material e use Colocar para construir. Os frutos vermelhos nas árvores são comida. Com a barra de alimentação acima de 65%, a vida se recupera. Quedas altas causam dano. Se morrer, você volta com os itens.

| Ação | Tela | Controle | Computador |
|---|---|---|---|
| Andar e olhar | Direcional e arrastar à direita | Analógicos | WASD e mouse |
| Pular | Pular | A | Espaço |
| Minerar | Segurar Minerar | RT | Botão esquerdo |
| Construir | Colocar | LT | Botão direito |
| Escolher bloco ou equipamento | Barra rápida | LB e RB | 1 a 9 ou roda |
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

## Os dois fundadores

Fale com Lia perto do início da partida. Toque em Falar com Lia ou pressione Y ou F. Digite frases em português. Enter ou Enviar envia a mensagem. No controle, A abre a edição, X envia, o direcional vertical percorre o histórico e B fecha. O teclado virtual depende do Android. Durante a conversa, a simulação fica pausada.

O diálogo local usa regras, memória de assunto e dados do mundo. A conversa fica no aparelho, limitada a 60 mensagens. Experimente “Me chamo Sol”, “Quero fundar uma vila chamada Pedra Azul”, “Você tem uma missão?”, “Onde?”, “Trouxe o âmbar”, “Guarde um fruto”, “Quem é Vargo?” e “Como estão meus atributos?”. Responda sim ou não às propostas. O nome do povoado e a decisão diplomática ficam gravados nesse mundo.

Uma refeição a cada três minutos de jogo consome um fruto da despensa e recupera 22 de energia. Se faltar, a sequência de refeições volta a zero e o jogador perde 12 de energia. Nara e Vargo fazem parte da narrativa.

A cada dez blocos minerados ou colocados, o atributo correspondente aumenta até o nível cinco. Mineração acelera a extração e construção reduz o custo de deslocamento. O gatilho RT minera um bloco por aperto e segurar o botão da tela permite minerar continuamente.

## A primeira família • 0.4.0

Aproxime-se e olhe para quem quer chamar. Cada personagem mantém seu próprio histórico. A orácula Lia confere todas as chegadas. Funde a vila, reúna 4 troncos, 2 pedras e 3 frutos e diga **receber família** a Lia. Ela usa primeiro os frutos da mochila e completa o custo com a despensa. Responda sim para consumir os recursos e receber Marck, Maria e Sara juntos. Uma recusa não gasta recursos.

Na oficina de Marck, escolha a obra e **Posicionar**. Toque no mapa ou use o direcional. X amplia e Y sugere um lote. A confirma e B cancela. No teclado use as setas, Z, G, Enter e Esc. Só a confirmação em terreno válido gasta materiais. É possível repetir as obras enquanto houver espaço e recursos. Limpe uma área de 5 × 5 com desnível máximo de um bloco e mantenha livre a entrada ao sul.

Cada obra tem 200 PV. À noite as sombras também perseguem moradores expostos e atacam construções. Com zero PV, a obra fica inativa e os ocupantes saem. Abra **Vila** com o botão na tela, M ou direcional esquerdo. Selecione a obra danificada e confirme para restaurar todos os PV por 1 tronco e 1 pedra. Moradores feridos se recuperam ao amanhecer. Pergunte a Lia sobre moradia para conferir as vagas.

O menu mostra o histórico de versões mesmo offline. Durante a atualização, o jogo exibe as notas recebidas do GitHub. Para publicar uma versão, atualize RELEASE.md e passe o resumo anterior para PREVIOUS em historico.gd.

| Obra | Troncos | Pedras | Função |
|---|---:|---:|---|
| Casa | 4 | 2 | Abriga dois moradores à noite |
| Serraria | 6 | 2 | Produz um tronco por minuto de jogo, até dez por serraria. Diga retirar a Marck |
| Mercado | 5 | 3 | Diga trocar a Maria para obter dois frutos por uma pedra |
| Quartel | 6 | 5 | Com casa e um fruto na despensa, peça recrutar a Lia e confirme |

Sara coordena a guarda. Cada guarda ocupa um posto no quartel e amplia o raio da luz de Lia em meio bloco. A guarda não patrulha nem aceita ordens táticas.

O personagem começa solteiro. Marck e Maria são casados. Sua filha Sara e Lia são adultas. Use **vamos conversar** com cada morador para conhecer sua história. Há um intervalo de 60 segundos de jogo entre ganhos de amizade. Pergunte sobre **afinidade** e **sentimentos**. A partir de 2/3 de amizade com Lia ou Sara, tente **paquerar**. Com interesse mútuo e amizade 3/3, diga **namorar**. Para encerrar, use **terminar namoro**. As cenas de convivência são roteirizadas.

## Noite

Um ciclo dura cinco minutos de jogo ativo. Das 19h às 5h, duas sombras aladas e um vulto mais lento perseguem o jogador. O clarão dispersa criaturas a menos de seis blocos e recarrega em cinco segundos. Use o botão da tela, B ou Q. A missão da lanterna cria uma área segura ao redor de Lia. O horário é salvo. As criaturas são recriadas ao carregar uma partida noturna.

## Mochila • 0.4.1

A mochila pausa a simulação. O painel mostra seis tipos de recursos e as suas reservas pessoais. Materiais reservados não contam para trocas, obras, alimentação ou chegadas. A despensa da vila continua separada. A ordem da barra, o bloco equipado e as reservas ficam no salvamento do mundo.

| Ação | Tela | Controle | Teclado |
|---|---|---|---|
| Abrir | Mochila | View / Select | I ou Tab |
| Consultar detalhes | Toque no ícone | Direcional e A | Setas e Enter |
| Recolher detalhes | Mesmo ícone | B | Esc |
| Equipar ou comer | Equipar bloco ou Comer fruto | A | Enter |
| Reservar uma unidade | Reservar 1 | X | R |
| Liberar uma unidade | Liberar 1 | Y | L |
| Mover na barra | Setas da barra | LB e RB | Q e E |
| Fechar | Fechar | B | Esc |

## Campanhas e lojas • 0.5.0

No menu, escolha Nova campanha e aceite o nome sugerido ou edite o campo. Cada mundo novo tem uma semente própria. A partida da versão anterior mantém o arquivo vale1.dat e o terreno original. Outros mundos usam arquivos separados. Minhas campanhas exibe quatro por página e permite abrir ou renomear cada uma. Continuar retoma a campanha mais recente. O jogo salva ao pausar e a cada 15 segundos de partida.

Marck e Maria abrem lojas. Toque no cartão ou use o direcional. Selecione a ação e confirme com outro toque, A ou Enter. Cancele com B ou Esc. Itens reservados não são gastos. A oficina mostra as obras concluídas e permite retirar a produção da serraria. Para conversar, use o botão Conversar, X ou C. Para voltar à loja, toque em Loja ou pressione Y.

## Abrigos • 0.5.1

A casa de Marck inclui porta com colisão, cama e iluminação. O quartel ganha uma porta. Isso também vale para obras de campanhas anteriores. Mire na porta ou cama e toque na ação indicada, pressione Y ou use F. Se estiver no caminho da porta, afaste-se antes de abrir ou fechar. Use a cama entre 19h e 5h para acordar às 6h e recuperar até 30 de vida.

Mire no topo de um bloco de chão, abra a mochila e escolha Fabricar (C ou Start). Selecione a receita e confirme a instalação com o botão, A ou Enter. Uma porta custa 2 troncos, uma cama exige 2 troncos e 2 folhas, uma tocha usa 1 tronco. A cama precisa de duas casas de chão livres em linha. A instalação é permanente e usa apenas materiais disponíveis.

## Combate e ficha • 0.6.0

O baú inicial libera os três equipamentos de uma vez. Mire nele e toque em Abrir baú, use Y ou F. Toque no item da barra rápida ou use LB e RB para alternar. A picareta volta à mineração. Os demais itens substituem Minerar por Atacar, com RT ou clique esquerdo. Cada toque ou aperto inicia um ataque quando a recarga termina.

A espada acerta um arco frontal, o arco dispara flechas ilimitadas e o cajado lança uma bola de fogo que afeta as sombras próximas do impacto. A luz da praça e o clarão continuam disponíveis. Dispersar uma sombra com o clarão não dá XP.

Para abrir a ficha, toque no nível ou nas barras de vida e alimentação, pressione ↓ no controle ou P no teclado. Use o direcional e A, as setas e Enter ou toque na linha desejada. A ficha pausa o jogo. Cada sombra alada derrotada rende 25 XP e cada vulto rende 40 XP. O primeiro nível exige 60 XP e cada próximo exige mais 30. A cada nível, distribua três pontos livremente. Cada ponto dá +15 de vida máxima, +5 de dano de espada, +4 de dano de arco ou +7 de dano de magia. A distribuição é permanente na campanha.

## Vida na vila e nova mochila • 0.8.0

Os itens minerados caem e ficam salvos no mundo. Chegue a menos de 2,85 blocos para atraí-los. Na mochila, selecione um dos quatro equipamentos na grade e confirme com o botão na tela, A ou Enter. Retirar uma arma devolve a picareta à mão. A grade mostra apenas ícones. Abra os detalhes para consultar quantidades e reservas antes de usar o item.

Durante o dia os moradores passeiam perto de seus postos. À noite precisam de uma casa ativa com vaga e uma rota livre até a varanda. Eles abrem a porta, entram e permanecem visíveis dentro da casa. O jogador continua podendo conversar diretamente com os moradores disponíveis, sem legendas das conversas entre eles.

## Liderança e produção • 0.9.0

Depois de fundar a vila, abra Vila (← ou M) e Equipe (RB ou T). Toque numa função ou use o direcional e A. Cada serraria ou cozinha ativa recebe um trabalhador. Deixe a entrada acessível. Livre retira a tarefa. À noite os moradores procuram abrigo e retomam os trabalhos de dia.

| Tarefa | Insumo | Produção por ciclo |
|---|---|---|
| Caça | Coelho encontrado no vale | 1 carne em 24 s |
| Serraria | 1 tronco do estoque da serraria | 1 tábua em 12 s |
| Cozinha | 1 carne | 2 refeições em 18 s |

Os tempos começam no local de trabalho. Uma cozinha custa 5 troncos e 4 pedras na oficina de Marck. A cada três minutos a vila consome uma refeição coletiva antes de usar frutos. Ela restaura até 40 pontos de alimentação do líder e 20 PV dos moradores conscientes. Selecione uma construção intacta no mapa e use 3 tábuas para passar de 200 a 300 PV uma vez.

No menu, toque em Música ou use X no controle ou M no teclado. A preferência fica salva no aparelho. A trilha e a vinheta de morte podem ser geradas novamente com `python3 tools/trilha.py`. Após a queda, volte pelo botão na tela, A ou Enter. Itens e experiência são mantidos.

## Sono e pesquisas • 0.10.0

Ao dormir, a câmera se deita e o relógio avança até as 6h em 3,6 segundos. O descanso recupera até 30 PV. Abrir o menu do sistema durante a transição conclui o descanso.

Toque em Trocar na loja de Marck, use LB ou RB no controle ou Tab no teclado. Na segunda página estão a cozinha e três novas obras.

| Obra | Troncos | Pedras | Função |
|---|---|---|---|
| Cabana de caça | 5 | 2 | Dobra a carne por coelho enquanto houver uma cabana ativa. O bônus não se acumula. |
| Enfermaria | 6 | 4 | À noite, cada 12 segundos de trabalho consomem uma refeição para levantar um morador caído com 50 PV. Enfermarias somam o tempo de atendimento. |
| Oficina | 7 | 5 | Cada oficina ativa com pesquisador contribui para a pesquisa da vila. |

Em Vila → Equipe atribua Oficina a um morador. Após 60 segundos de pesquisa, Corte preciso rende duas tábuas por tronco. Com outros 60 segundos, Conservas rende três refeições por carne. As descobertas são permanentes na campanha. Os pesquisadores são liberados ao concluir as duas etapas.

## A vila em movimento • 0.11.0

No menu, toque em 3D ou pressione V no teclado ou Y no controle. A opção de 100% usa a resolução da superfície do jogo com MSAA 2×. Os modos de 90% e 75% aliviam a carga gráfica e preservam a resolução da interface. A configuração fica salva no aparelho.

A roda da serraria gira devagar durante a produção de troncos. Com um operador no posto e troncos disponíveis, a lâmina entra em ação e solta serragem. A cozinha solta vapor ao cozinhar, a oficina gira as engrenagens ao pesquisar e a enfermaria sinaliza os atendimentos. Janelas e chaminés indicam casas ocupadas. A balança acompanha o expediente do mercado e as bandeiras indicam as atividades do quartel e da cabana. A faixa vermelha indica uma obra inativa e o losango dourado indica um reforço.

O jogo registra pulos até 120 ms antes de tocar o chão e aceita um salto por até 85 ms após sair de uma borda. Uma solicitação de ataque nos últimos 130 ms de recarga fica reservada até o fim do intervalo. A mineração e a colocação soltam fragmentos. Coletas próximas do mesmo recurso aparecem agrupadas na tela.

## Interface móvel • 0.12.0

O anel em torno do nível mostra a experiência. O sinal de mais indica pontos disponíveis. Toque nesse painel para abrir a ficha. O botão ao lado abre a mochila. Vila fica junto ao indicador do período do dia após a fundação. O botão de pausa fica no canto superior direito.

Ao usar o controle físico, os comandos virtuais dão lugar às dicas de controle. Toque na tela para recuperar os botões virtuais. As áreas de toque de pular, comer, colocar, minerar ou atacar e usar clarão são independentes. A barra rápida aceita seleção direta.

## Barra rápida • 0.12.1

Os cinco primeiros espaços mantêm a ordem definida na mochila. A picareta ocupa o sexto. Depois de abrir o baú inicial, aparecem espada, arco e cajado nos espaços 7 a 9. Toque no ícone, use LB e RB, a roda do mouse ou as teclas de 1 a 9. O contorno dourado indica a seleção. Com um equipamento selecionado, o traço verde marca o material usado por Colocar. Selecionar um bloco volta à picareta.


## Mochila e personagem • 0.13.0

A grade de 5 × 4 permite reorganizar os dez tipos atuais entre vinte posições. Os materiais continuam empilhados. Arraste um ícone até uma posição vazia ou ocupada para mover ou trocar. No controle, com os detalhes fechados, selecione o ícone, pressione Y, escolha o destino e confirme com A. No teclado, use M, setas e Enter. A ordem é salva por campanha e independe da barra rápida.

A prévia 3D de corpo inteiro mostra o equipamento em uso. Abrir os detalhes de outro item mantém a aparência atual até você equipá-lo. A roupa é fixa nesta versão.
