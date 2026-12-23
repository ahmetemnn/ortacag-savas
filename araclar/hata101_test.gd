extends Node
## 1.0.1: yüzü kapatan başlıklar, emirsiz birliklerin karşılığı, birinci şahısta inen kalkan, gece haritası.
var sayac := 0
var hata := 0

func denetle(ok: bool, ad: String) -> void:
	sayac += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

## Baş kemiği uzayında ağızdan (0, 0.02) göze (0, 0.09) kadar yüzün önünde üçgen var mı?
func _yuzu_kapatir(n: Node3D) -> bool:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var f := mi.mesh.get_faces()
		var t := mi.transform if mi != n else Transform3D.IDENTITY
		for y in [0.02, 0.05, 0.08]:
			for x in [-0.03, 0.03]:
				for i in range(0, f.size(), 3):
					if Geometry3D.segment_intersects_triangle(Vector3(x, y, 0.4), Vector3(x, y, 0.06), t * f[i], t * f[i + 1], t * f[i + 2]) != null:
						return true
	return false

func _ready() -> void:
	for tip in ["burunlu", "sivri", "sarik", "sarikli", "kurk", "kukulete", "sapka", "yuvarlak", "sorguclu"]:
		var n := Kiyafet.migfer(tip, Color.RED, Color.WHITE)
		denetle(not _yuzu_kapatir(n), tip + " yüzü açık bırakır")
		var ust := -1.0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
			ust = maxf(ust, mi.mesh.get_aabb().end.y)
		denetle(ust > 0.18 and ust < 0.32, "%s tepesi başa oturur (%.2f)" % [tip, ust])
		n.free()
	denetle(_yuzu_kapatir(Kiyafet.migfer("kapali", Color.RED, Color.WHITE)), "kapalı miğfer yüzü örter")
	for m in ["sovalye", "okcu", "paladin"]:
		var g := AskerGorsel.new()
		add_child(g)
		g.kur(m, Color.RED)
		g.gorunum_uygula(-1, 0, Color.RED, Color.WHITE)
		denetle(g.model.find_children("MigferEk", "", true, false).is_empty() == (m != "paladin"), m + " çift başlık takmaz")
		g.free()
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var a: Node = load("res://sahneler/ana.tscn").instantiate()
	add_child(a)
	await get_tree().process_frame
	var s := Savas.ornek
	for elle in [false, true, "mevzi"]:
		s.kurulum = {"ozel": true, "muttefik": {"piyade": 8, "okcu": 0, "suvari": 0}, "dusman": {"piyade": 8, "okcu": 0, "suvari": 0}, "m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[0]}
		s.baslat()
		if elle is String and s.mevzi == null:
			s.mevzi = load("res://kod/oyun/mevzi.gd").new(s)
		if elle is String:
			s.mevzi.hedefler[0] += Vector2(3, 2)
		if s.mevzi != null:
			s.mevzi_onayla()
		s._process(3.1)
		s.set_process(false)
		var b: Birlik = s.muttefik_birlikleri[0]
		s._emirsiz_karsilik()
		denetle(b.emir == Birlik.Emir.TUT, "düşman uzaktayken beklenir")
		if elle is bool and elle:
			s.grup_sec(0)
			s.emir_ver(Birlik.Emir.TUT)
		s.dusman_birlikleri[0].uyeler[0].global_position = b.uyeler[0].global_position + Vector3(0, 0, -5)
		s._emirsiz_karsilik()
		denetle(b.emir == Birlik.Emir.TUT and b.duzen == (Birlik.Duzen.SAF if elle else Birlik.Duzen.KALKAN_DUVARI), "elle Tut ve seçilen mevzi bozulmaz" if elle else "emirsiz piyade duvar kurar")
		s.set_process(true)
	# Haritadaki sis: pozlama artsa da hiçbir saatte gündüzden parlak görünmez
	for kat in [1.0, 1.5, 2.0, 2.8, 3.6, 4.0]:
		var gorunen: float = HaritaSahne.sis_parlakligi(kat) * kat
		denetle(gorunen <= 1.001 and gorunen > 0.5, "sis pozlama %.1f katında parlamaz (%.2f)" % [kat, gorunen])
	var o := s.oyuncu
	o.kamera_modu(false)
	var ek: Node3D = o.gorsel._kalkan_ek
	var c: Node3D = ek.get_child(ek.get_child_count() - 1)
	o._inik = 0.0
	o._kalkan_yeri.clear()
	var y0 := c.global_position.y
	o.savasci.durum = Savasci.Durum.BOSTA
	o._kalkan_indir(5.0)
	denetle(y0 - c.global_position.y > 0.07, "blok yokken kalkan iner (%.2f)" % (y0 - c.global_position.y))
	o.savasci.durum = Savasci.Durum.BLOK
	o._kalkan_indir(5.0)
	denetle(absf(y0 - c.global_position.y) < 0.02, "blokta kalkan yerine döner")
	a.queue_free()
	print("HATA101 · %d denetim · %d hata" % [sayac, hata])
	get_tree().quit(1 if hata else 0)
