extends RefCounted

const LEGACY = "user://vale1.dat"

static func path(id):
	return LEGACY if id==1 else "user://campanha_%d.dat"%id

static func read(id):
	var file=FileAccess.open(path(id),FileAccess.READ)
	if !file: return null
	var data=file.get_var()
	if !(data is Dictionary): return null
	for key in ["changes","pos","yaw","pitch","bag","hp","food","time"]:
		if !data.has(key): return null
	return data

static func list_all():
	var rows=[]
	for filename in DirAccess.get_files_at("user://"):
		var id=1 if filename=="vale1.dat" else filename.trim_prefix("campanha_").to_int()
		if id<1 or path(id).get_file()!=filename: continue
		var data=read(id)
		if data==null: continue
		var town=data.get("town",{})
		var population=2+(3 if town.get("family",false) else 0)+town.get("guards",0)
		var minutes=int(data.time/60)
		var stamp=data.get("saved_at",FileAccess.get_modified_time(path(id)))
		rows.append({"id":id,"title":data.get("title","Campanha %d"%id),"stamp":stamp,
			"summary":"Dia %d   •   %d habitantes   •   %dh %02dmin"%[1+floori((data.time*24/300+8)/24),population,minutes/60,minutes%60]})
	rows.sort_custom(func(a,b): return a.stamp>b.stamp or (a.stamp==b.stamp and a.id>b.id))
	return rows

static func free_id():
	var id=1
	while FileAccess.file_exists(path(id)): id+=1
	return id

static func write(id,data):
	var target=path(id)
	var tmp=target+".tmp"
	var file=FileAccess.open(tmp,FileAccess.WRITE)
	if !file: return false
	file.store_var(data)
	file.flush()
	var ok=file.get_error()==OK
	file.close()
	return ok and DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp),ProjectSettings.globalize_path(target))==OK
