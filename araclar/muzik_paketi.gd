extends SceneTree
## Web için müzik paketi: godot --headless --path . -s araclar/muzik_paketi.gd -- <çıktı.pck>
## assets/ses/muzik_* ana web paketinde yoktur (filtre_guncelle.py); Ses.muzik_paketi_ac açar.

func _init() -> void:
	var p := PCKPacker.new()
	var kac := 0
	var ok := p.pck_start(OS.get_cmdline_user_args()[0]) == OK
	for f in DirAccess.get_files_at("res://assets/ses"):
		if not f.begins_with("muzik_") or not f.ends_with(".import"):
			continue
		var yol := "res://assets/ses/" + f
		var c := ConfigFile.new()
		ok = ok and c.load(yol) == OK
		var ic: String = c.get_value("remap", "path")
		ok = ok and p.add_file(yol, yol) == OK and p.add_file(ic, ic) == OK
		kac += 1
	ok = ok and p.flush() == OK and kac > 0
	print("MUZIK PAKETI %d parça %s" % [kac, "tamam" if ok else "HATA"])
	quit(0 if ok else 1)
