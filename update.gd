extends Node
signal report(text)
signal release(version,notes)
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
	if req.request(BASE+"version.json?t="+str(int(Time.get_unix_time_from_system())))!=OK:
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
	var version=str(info.get("version",""))
	var notes=str(info.get("notes",""))
	var url=BASE+"Vale.apk"
	if version.is_valid_filename() and version.split(".").size()==3 and version.replace(".","").is_valid_int():
		url="https://github.com/levymtmr/my-world-game/releases/download/v"+version+"/Vale.apk"
		if notes!="": release.emit(version,notes)
	if !FileAccess.file_exists(PATH) or FileAccess.get_sha256(PATH)!=info.sha256:
		download = HTTPRequest.new()
		download.use_threads = true
		download.download_file = PATH
		download.body_size_limit = 100000000
		download.timeout = 180
		add_child(download)
		var success = false
		if download.request(url)==OK:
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
		var total=download.get_body_size()
		var size=download.get_downloaded_bytes()
		report.emit("Baixando • %d%%   (%.1f MB)"%[int(100.0*size/total),size/1000000.0] if total>0 else "Baixando • %.1f MB"%(size/1000000.0))
