extends RefCounted

const PREVIOUS=[
	["0.12.2","Mochila por ícones","Detalhes ao selecionar o item e período do dia sem relógio numérico."],
	["0.12.1","Equipamentos na barra rápida","Cinco espaços de materiais, picareta e três armas na barra rápida."],
	["0.12.0","Mais espaço para explorar","Menu e HUD compactos, nível integrado à ficha e dicas conforme o dispositivo."],
	["0.11.0","A vila em movimento","Animações das oito obras, resolução configurável, controles mais responsivos e avisos de coleta."],
	["0.10.0","Uma noite no vale","Animação de sono, cabana de caça, enfermaria e pesquisas permanentes da oficina."],
	["0.9.0","Liderança e produção","Equipe da vila, caça, cozinha, reforço de construções, música ambiente e animação de morte."],
	["0.8.0","Vida na vila e nova mochila","Moradores em movimento, coletas por proximidade, inventário em grade e retrato com o equipamento em uso."],
	["0.7.0","Planeje e proteja sua vila","Posicionamento pelo mapa aéreo, várias construções, abrigos noturnos, ataques e reparos. Histórico de versões no menu."],
	["0.6.0","Combate e evolução","Baú inicial com três equipamentos.\n\nFicha de personagem, experiência, atributos e pontos por nível.\n\nAnimações de ataque, dano e recuo das sombras."],
	["0.5.1","Casas mobiliadas","Portas, camas, iluminação e fabricação de itens de abrigo pela mochila."],
	["0.5.0","Campanhas e lojas","Mundos independentes, lista de campanhas e lojas de Marck e Maria."],
	["0.4.1","Mochila","Organização da barra rápida, consumo de frutos e reserva de materiais."],
	["0.4.0","A primeira família","Chegada de Marck, Maria e Sara. Obras, comércio e vínculos.\n\nCiclo de dia e noite, sombras e clarão."],
	["0.3.0","Os dois fundadores","Chat com Lia, fundação do povoado, despensa e decisões sobre a trilha."],
	["0.2.0","A lanterna","Lia chega ao vale com a primeira missão. Melhorias na mineração e na animação da picareta."],
	["0.1.0","O começo","Exploração, mineração, construção em blocos, fome e salvamento local."]
]

static func local():
	var text=FileAccess.get_file_as_string("res://RELEASE.md")
	return [ProjectSettings.get_setting("application/config/version"),text.get_slice("\n",0).trim_prefix("## "),text.substr(text.find("\n")+1).strip_edges()]

static func history():
	return [local()]+PREVIOUS
