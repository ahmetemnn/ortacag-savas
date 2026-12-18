extends Node3D
## Oyunun giriş noktası: dünyayı, girdiyi, savaşı ve arayüzü kurar.
## Otomatik test: `godot -- --otomatik=klasor` ile çalıştırılırsa oyuncu kendi kendine
## dövüşür ve belirli anlarda ekran görüntüsü kaydedilir.

var _otomatik := ""
var _sure := 0.0
var _cekim := 0
var _sonraki_saldiri := 1.0
var _tutma := 0.0
const CEKIM_ANLARI := [2.0, 6.0, 8.5, 11.0, 14.0, 18.0, 24.0]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--otomatik="):
			_otomatik = a.get_slice("=", 1)
	if _otomatik != "":
		DirAccess.make_dir_recursive_absolute(_otomatik)

	var dunya := Dunya.new()
	add_child(dunya)
	dunya.kur(7)

	var girdi := Dokunmatik.new()
	girdi.disaridan_surulur = _otomatik != ""
	add_child(girdi)
	var savas := Savas.new()
	add_child(savas)
	var katman := CanvasLayer.new()
	add_child(katman)
	katman.add_child(Hud.new())
	savas.baslat()

func _process(delta: float) -> void:
	if _otomatik == "":
		return
	_sure += delta
	_otomatik_oyna(delta)
	if _cekim < CEKIM_ANLARI.size() and _sure >= CEKIM_ANLARI[_cekim]:
		_cekim += 1
		if _cekim == 5:
			Dokunmatik.ornek.kamera_degisti = true  # 3. şahsa geç
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%02d.png" % [_otomatik, _cekim])
		print("cekim ", _cekim, " t=", snappedf(_sure, 0.1), " muttefik=", Savas.ornek.muttefik_canli, " dusman=", Savas.ornek.dusman_canli)
		if _cekim == CEKIM_ANLARI.size():
			get_tree().quit()

## Test için basit oyuncu taklidi: en yakın düşmana yürü ve saldır.
func _otomatik_oyna(delta: float) -> void:
	var g := Dokunmatik.ornek
	var o := Savas.ornek.oyuncu
	if o == null or not o.savasci.canli():
		return
	var en_yakin: Savasci = null
	var d := INF
	for s in Savasci.hepsi:
		if s.takim != 0 and s.canli():
			var m := o.global_position.distance_to(s.govde.global_position)
			if m < d:
				d = m
				en_yakin = s
	if en_yakin == null:
		g.hareket = Vector2.ZERO
		return
	var ara := en_yakin.govde.global_position - o.global_position
	var isaretli := (-o.global_transform.basis.z).signed_angle_to(Vector3(ara.x, 0, ara.z), Vector3.UP)
	g.bakis.x = clampf(-rad_to_deg(isaretli), -6, 6)
	g.hareket = Vector2(0, -1 if d > 1.7 else 0)
	_sonraki_saldiri -= delta
	if g.saldiri_tutuluyor:
		_tutma -= delta
		if _tutma <= 0:
			g.saldiri_tutuluyor = false
			g.saldiri_birakildi = true
	elif _sonraki_saldiri <= 0 and d < 2.4:
		var yonler := [Vector2(0, -100), Vector2(-100, 0), Vector2(100, 0), Vector2(0, 100)]
		g.saldiri_kaydirma = yonler[randi() % 4]
		g.saldiri_basildi = true
		g.saldiri_tutuluyor = true
		_tutma = 0.5
		_sonraki_saldiri = 1.6
