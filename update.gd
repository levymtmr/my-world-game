extends Node
signal report(text)
const BASE = "https://github.com/levymtmr/my-world-game/releases/latest/download/"
const PATH = "user://Vale.apk"
var busy = false
var download: HTTPRequest

func check():
	if busy: return
	if !Engine.has_singleton("AndroidRuntime"):
		report.emit("Atualizações disponíveis no Android")
		return
	busy = true
	await fetch()
	busy = false

func fetch():
	report.emit("Consultando o GitHub…")
	var req = HTTPRequest.new()
	req.timeout = 20
	req.body_size_limit = 4096
	add_child(req)
	if req.request(BASE+"version.json")!=OK:
		req.queue_free()
		report.emit("Sem conexão com o GitHub")
		return
	var res = await req.request_completed
	req.queue_free()
	if res[0]!=OK or res[1]!=200:
		report.emit("Versão indisponível. Tente novamente.")
		return
	var info = JSON.parse_string(res[3].get_string_from_utf8())
	if !(info is Dictionary) or str(info.get("sha256","")).length()!=64 or !info.has("code"):
		report.emit("Dados de atualização inválidos")
		return
	var bridge = JavaClassWrapper.wrap("com.levymtmr.valeambar.Updater")
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	if !bridge or !activity:
		report.emit("Instalador indisponível")
		return
	if int(info.code)<=bridge.version(activity):
		report.emit("Você já tem a versão mais recente")
		return
	if !FileAccess.file_exists(PATH) or FileAccess.get_sha256(PATH)!=info.sha256:
		download = HTTPRequest.new()
		download.use_threads = true
		download.download_file = PATH
		download.body_size_limit = 100000000
		download.timeout = 180
		add_child(download)
		var success = false
		if download.request(BASE+"Vale.apk")==OK:
			var result = await download.request_completed
			success = result[0]==OK and result[1]==200
		download.queue_free()
		download = null
		if !success or FileAccess.get_sha256(PATH)!=info.sha256:
			report.emit("Download incompleto. Tente novamente.")
			return
	report.emit(bridge.install(activity,ProjectSettings.globalize_path(PATH),int(info.code)))

func _process(_dt):
	if download:
		report.emit("Baixando atualização • %.1f MB"%(download.get_downloaded_bytes()/1000000.0))
