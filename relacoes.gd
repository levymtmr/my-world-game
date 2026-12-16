extends RefCounted

var state = {"partner":"","friends":{"Lia":0,"Sara":0,"Maria":0,"Marck":0},
	"last":{},"interest":"","marriage":0,"seconds":0.0,"envy":false,"reconciled":false}
var caption=""
var remaining=0.0

func tick(game,dt):
	if !game.village.data.family: return
	remaining=maxf(0,remaining-dt)
	state.seconds+=dt
	if state.seconds<50: return
	state.seconds=0.0
	var family=game.village.data
	if family.lots.size()>=1 and !state.envy and !state.reconciled and family.guards==0:
		state.envy=true
		scene("Sara","Todos ouvem a Lia. Às vezes sinto inveja dessa confiança.")
	elif state.envy and family.guards>0:
		state.envy=false
		state.reconciled=true
		scene("Sara","Lia me ajudou com a guarda. Agora entendo por que confiam nela.")
	else:
		var stage=state.marriage
		state.marriage=(stage+1)%5
		var lines=[
			["Marck","Maria, reservei a melhor vista da praça para nós dois."],
			["Maria","Ainda sabe me conquistar, Marck. Vamos ver o pôr do sol?"],
			["Marck","Senti ciúme hoje. Podemos conversar quando fechar a feira?"],
			["Maria","Claro. Vamos conversar sem tirar conclusões antes da hora."],
			["Marck","Obrigado por me ouvir, Maria. Amo a vida que construímos."]
		]
		scene(lines[stage][0],lines[stage][1])
	if game.player.position.distance_to(game.SPAWN)>12: remaining=0.0

func scene(who,line):
	caption=who+"   •   "+line
	remaining=7.0

func status():
	return "Solteiro" if state.partner=="" else "Namorando "+state.partner

func talk(game,who,t):
	var oracle=game.guide
	var bond=state.friends[who]
	var single=who in ["Lia","Sara"]
	if oracle.mentions(t,"terminar namoro|terminar o namoro|terminar relacionamento|terminar o relacionamento"):
		if state.partner!=who: return "Não há namoro com "+who+"."
		state.partner=""
		state.interest=""
		state.friends[who]=1
		return "Os dois decidiram seguir como amigos. O personagem está solteiro."
	if oracle.mentions(t,"so amizade|apenas amigos|so amigos|ficar na amizade"):
		if state.partner==who: return "Para encerrar o namoro, escreva ‘terminar namoro’."
		if state.interest==who: state.interest=""
		return "Amizade combinada. O vínculo continua sem compromisso romântico."
	if oracle.mentions(t,"sentimentos|como se sente|ciumes|ciume|inveja|paixao|amor|como esta seu casamento"):
		if who=="Sara":
			if state.envy: return "Tenho inveja da segurança de Lia. Quero conquistar a confiança do povo do meu jeito."
			if state.reconciled: return "Lia me ajudou a organizar a guarda. Aprendi a admirar o que antes me incomodava."
			return "Quero ser conhecida pelo meu próprio trabalho, não só como filha do construtor."
		if !single:
			return ["A gente ainda paquera, mesmo depois de tantos anos.","Marck e Maria estão apaixonados. Hoje combinaram um passeio.","O casal marcou um encontro ao pôr do sol.","Marck sentiu ciúme e pediu uma conversa.","Maria e Marck estão se entendendo."][state.marriage]
		return "Sinto orgulho do nosso povo. Posso explicar amizade, paquera e namoro se você perguntar sobre relações."
	if oracle.mentions(t,"relacao|relacoes|relacionamento|relacionamentos|estado civil|afinidade|amizade|solteiro|solteira|namoro") and !t.contains("pedir em namoro"):
		var detail="Marck e Maria são casados." if !single else "Lia e Sara são adultas. Para criar amizade, diga ‘vamos conversar’ em momentos diferentes. Depois, tente uma paquera."
		if state.partner==who: detail="Os dois estão namorando. É possível terminar o namoro pelo chat."
		elif state.interest==who: detail="Há interesse mútuo. O personagem pode pedir para namorar ou escolher só amizade."
		return "%s • Amizade com %s %d/3. %s"%[status(),who,bond,detail]
	if oracle.mentions(t,"paquerar|paquera|flertar|flertar com voce|chaveco|cantada|gosto de voce|namorar|pedir em namoro|sair comigo"):
		if !single: return "%s prefere manter a amizade e respeitar o casamento."%who
		if state.partner==who: return "O casal já está namorando e planeja um passeio pela vila."
		if state.partner!="": return "O personagem já está em um relacionamento com "+state.partner+"."
		if bond<2: return "%s prefere conhecer melhor o personagem primeiro. Tente ‘vamos conversar’."%who
		if oracle.mentions(t,"namorar|pedir em namoro"):
			if state.interest!=who or bond<3: return "Ainda é cedo. O namoro requer amizade 3/3 e uma paquera correspondida."
			state.partner=who
			state.interest=""
			return "%s aceitou o convite. Os dois decidiram começar a namorar."%who
		state.interest=who
		return "%s correspondeu à paquera. Há interesse mútuo. Com amizade 3/3, os dois podem começar a namorar."%who
	if oracle.mentions(t,"vamos conversar|conversar um pouco|passar tempo|conhecer melhor|ouvir sua historia|elogiar"):
		if bond>=3: return "A amizade com %s já chegou a 3/3. Pergunte sobre sentimentos ou afinidade."%who
		var wait=floori(game.time-state.last.get(who,-60.0))
		if wait<60: return "Vamos retomar a conversa depois de mais %d segundos de exploração."%(60-wait)
		state.last[who]=game.time
		state.friends[who]+=1
		var lines={
			"Lia":["Antes de termos um nome para o vale, eu desenhava mapas na terra.","Minha primeira descoberta foi um fóssil escondido no âmbar.","Um dia quero abrir uma biblioteca para todos."],
			"Sara":["Minha mãe me ensinou a negociar na feira.","Meu pai queria que eu construísse casas, mas preferi organizar a guarda.","Agora quero que todos tenham voz no conselho."],
			"Maria":["Conheci Marck numa feira de artesãos.","Ele me deu uma caixa de madeira que guardo até hoje.","Sara herdou a teimosia dele e a minha curiosidade."],
			"Marck":["Aprendi meu ofício consertando telhados.","Maria desenhou a primeira planta do mercado.","Meu sonho é construir uma praça para as festas do vale."]
		}
		return lines[who][bond]+"  •  Amizade %d/3"%(bond+1)
	return ""
