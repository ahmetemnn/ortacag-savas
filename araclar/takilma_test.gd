extends Node
## OC-0030 · Kalabalıkta takılma ve çarpışma regresyon testi.
##
##   XDG_DATA_HOME="$(mktemp -d)" godot --headless --fixed-fps 60 araclar/takilma_test.tscn
##
## Gerçek Asker ve Birlik düğümleri, sabit tohum ve sabit kare hızıyla sahnelenir:
##   1. Açık arazide karşı karşıya yürüyen 48'er kişilik iki dost birlik (iç içe geçer).
##   2. Açık arazide dik açıyla kesişen iki dost birlik, biri kalkan duvarında.
##   3. Kale kapısından (6,4 m) avluya ilerleme emri alan 24 kişilik birlik, kapı ekseninde.
##   4. Aynı geçit, birlik kapının 9 m yanından gelir (yol kapı kulesi ve surla kesişir).
##   5. Aynı geçit, birlik 21 m yandan gelir (yol kuşatma kulesi ve rampasıyla kesişir).
## Her senaryo düzeltme kapalı (`Asker.yol_duzeltme = false`, OC-0029 davranışı) ve açık
## iki kez oynatılır. İlerleyemeyen asker sayısı ve geçiş süresi yazılır.
## Takılma sayılmayanlar: TUT emri (bekleme ve meşru savunma hattı), yakın dövüşteki
## (hedefi olan) asker, kaçan ve ölü asker.
## Işınlama, çarpışma kapatma veya kapsül küçültme denetlenir: kapsül 0,35 m kalır,
## çarpışma katmanı açık kalır, hiçbir asker bir karede 0,6 m'den fazla yer değiştirmez
## ve hiçbir canlı asker surun içine girmez.
## `TAKILMA_IZ=1` ortam değişkeni sonunda ilerleyemeyen askerlerin yerini yazar.
##
## Tanı kipi (denetim yapmaz, yalnız ölçer): gerçek ana sahnede savaş kurulur, oyuncu
## bütün gruplara İlerle emri verir, 1800 fizik adımı boyunca her adımda takılan asker
## (gitmek istediği yere 1 sn'de 0,2 m'den az ilerleyen, vuruş/sersem durumunda olmayan
## yaya) sayılır. Kuşatmada kapı koçbaşı hesabıyla açılır.
##   godot --headless --fixed-fps 60 araclar/takilma_test.tscn -- --meydan=200 [--kusatma] [--duzeltme=kapali]

var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

const VARIS := 1.5  ## yuvasına bu kadar yakın asker vardı sayılır
const TAKILMA_PENCERE := 1.0  ## bu sürede 0,2 m'den az ilerleyen uzak asker takılmıştır
const ADIM := 1.0 / 30.0
const SENARYOLAR := ["acik_karsi", "acik_capraz", "gecit_eksen", "gecit_yan", "gecit_uzak"]

func _ready() -> void:
	Kampanya.aktif = false
	Kampanya.bekleyen_savas = {}
	AnaSahne.mod = ""
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--meydan="):
			Asker.yol_duzeltme = not args.has("--duzeltme=kapali")
			await _meydan(arg.get_slice("=", 1).to_int(), args.has("--kusatma"))
			get_tree().quit(0)
			return
	_siniflandirma_denetimi()
	var sonuc := {}
	for ad in SENARYOLAR:
		for duzeltme in [false, true]:
			Asker.yol_duzeltme = duzeltme
			var r: Dictionary = await _senaryo(ad)
			sonuc[ad + ("_sonra" if duzeltme else "_once")] = r
			print("TAKILMA %-12s %-5s · ilerleyemeyen=%d/%d · en çok takılan=%d · geçiş=%s sn · azami adım=%.3f m · sur içi=%d" % [
				ad, "sonra" if duzeltme else "önce", r.kalan, r.toplam, r.tepe,
				"%.1f" % r.gecis if r.gecis >= 0.0 else "—", r.azami_adim, r.sur_ici])
	Asker.yol_duzeltme = true
	for ad in ["gecit_eksen", "gecit_yan", "gecit_uzak"]:
		denetle(sonuc[ad + "_once"].kalan > 0, "%s: sorun düzeltmesiz koşuda görünüyor (%d)" % [ad, sonuc[ad + "_once"].kalan])
	for ad in ["acik_karsi", "acik_capraz"]:
		denetle(sonuc[ad + "_once"].iz == sonuc[ad + "_sonra"].iz, "%s: açık arazide hareket birebir aynı" % ad)
	for ad in SENARYOLAR:
		var r: Dictionary = sonuc[ad + "_sonra"]
		denetle(r.kalan == 0, "%s: ilerleyemeyen asker yok (%d)" % [ad, r.kalan])
		denetle(r.gecis >= 0.0, "%s: bütün birlik geçti" % ad)
		denetle(r.azami_adim < 0.6, "%s: ışınlama yok (azami adım %.3f m)" % [ad, r.azami_adim])
		denetle(r.sur_ici == 0, "%s: sur içine giren yok (%d)" % [ad, r.sur_ici])
		denetle(r.kapsul_ok, "%s: kapsül ve çarpışma katmanı değişmedi" % ad)
		denetle(r.kayip == 0, "%s: dost birlikler birbirini öldürmedi" % ad)
	print("TAKILMA · %d denetim, %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)

# ------------------------------------------------------------------ sınıflandırma

## Takılma sayımı: ILERLE/SALDIR emrindeki, hedefsiz, savaşan ve yuvasından uzak asker.
static func ilerlemeli(a: Asker) -> bool:
	if not is_instance_valid(a) or not a.savasci.savasiyor():
		return false
	if a.birlik == null or a.birlik.emir == Birlik.Emir.TUT:
		return false  # bekleme emri ve savunma hattı
	if a._hedef != null and a._hedef.savasiyor():
		return false  # yakın dövüş
	return true

func _siniflandirma_denetimi() -> void:
	var b := Birlik.new()
	add_child(b)
	var a := Asker.olustur("sovalye", 0, Color.BLUE, "Sınıf", 0.5)
	var d := Asker.olustur("sovalye", 1, Color.RED, "Rakip", 0.5)
	add_child(a)
	add_child(d)
	b.kur([a], Vector3.ZERO, 0.0)
	b.emir = Birlik.Emir.ILERLE
	denetle(ilerlemeli(a), "İlerleme emrindeki hedefsiz asker sayılır")
	b.emir = Birlik.Emir.TUT
	denetle(not ilerlemeli(a), "Bekleme emri sayılmaz")
	b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
	denetle(not ilerlemeli(a), "Kalkan duvarı savunma hattı sayılmaz")
	b.emir = Birlik.Emir.ILERLE
	a._hedef = d.savasci
	denetle(not ilerlemeli(a), "Yakın dövüşteki asker sayılmaz")
	a._hedef = null
	a.savasci.kaciyor = true
	denetle(not ilerlemeli(a), "Kaçan asker sayılmaz")
	a.savasci.kaciyor = false
	a.savasci.darbe_al(null, 9999.0)
	denetle(not ilerlemeli(a), "Ölü asker sayılmaz")
	a.free()
	d.free()
	b.free()

# ------------------------------------------------------------------ sahne

func _zemin(kok: Node) -> void:
	var zemin := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(240, 1, 240)
	cs.shape = kutu
	cs.position.y = -0.5
	zemin.add_child(cs)
	kok.add_child(zemin)

func _birlik(kok: Node, takim: int, n: int, sutun: int, merkez: Vector3, yon: float, ad: String) -> Birlik:
	var b := Birlik.new()
	b.takim = takim
	b.sutun = sutun
	kok.add_child(b)
	var liste := []
	for i in n:
		var a := Asker.olustur("sovalye", takim, Color.BLUE, "%s %d" % [ad, i + 1], 0.5,
			["kilic", "balta", "mizrak"][i % 3])
		kok.add_child(a)
		liste.append(a)
	b.kur(liste, merkez, yon)
	for a in liste:
		a.global_position = b.yuva_konumu(a.yuva) + Vector3(randf_range(-0.2, 0.2), 0.05, randf_range(-0.2, 0.2))
		a.rotation.y = yon
	b.emir = Birlik.Emir.ILERLE
	return b

## Birlik merkezini ILERLE emrindeki gibi sabit hızla hedefe taşır (Savas olmadan).
func _yurut(b: Birlik, hedef: Vector3, delta: float) -> bool:
	var ara := hedef - b.merkez
	ara.y = 0
	var yol := b.ilerleme_hizi * b.hiz_carpani() * delta
	if ara.length() <= yol:
		b.merkez = hedef
		return true
	b.merkez += ara.normalized() * yol
	return false

func _senaryo(ad: String) -> Dictionary:
	seed(30)
	var kok := Node3D.new()
	add_child(kok)
	_zemin(kok)
	var dunya: Dunya = null
	var plan := []  # [birlik, hedef]
	if ad.begins_with("gecit"):
		Dunya.kusatma = "kale"
		dunya = Dunya.new()
		kok.add_child(dunya)
		dunya._surlar()
		Dunya.kapi_kirik = true
		if is_instance_valid(Dunya._kapi):
			Dunya._kapi.free()
		var x: float = {"gecit_eksen": 0.0, "gecit_yan": 9.0, "gecit_uzak": 21.0}[ad]
		var b := _birlik(kok, 0, 24, 6, Vector3(x, 0, -8), 0.0, "Geçen")
		plan.append([b, Vector3(0, 0, -46)])
	elif ad == "acik_karsi":
		var a := _birlik(kok, 0, 48, 8, Vector3(0, 0, 18), 0.0, "Kuzey")
		var b := _birlik(kok, 0, 48, 8, Vector3(0.4, 0, -18), PI, "Güney")
		plan.append([a, Vector3(0, 0, -18)])
		plan.append([b, Vector3(0.4, 0, 18)])
	else:
		var a := _birlik(kok, 0, 48, 8, Vector3(0, 0, 18), 0.0, "Kuzey")
		var b := _birlik(kok, 0, 48, 8, Vector3(-18, 0, 0), -PI * 0.5, "Batı")
		b.duzen_ver(Birlik.Duzen.KALKAN_DUVARI)
		plan.append([a, Vector3(0, 0, -18)])
		plan.append([b, Vector3(18, 0, 0)])
	await get_tree().physics_frame
	var askerler: Array[Asker] = []
	for p in plan:
		for u in p[0].uyeler:
			askerler.append(u)
	var toplam := askerler.size()
	var once := {}
	var son_konum := {}
	for a in askerler:
		once[a] = [a.global_position]
		son_konum[a] = a.global_position
	var azami_adim := 0.0
	var sur_ici := 0
	var tepe := 0
	var gecis := -1.0
	var sure := 0.0
	var vardi := false
	var azami := 75.0
	var gecmis := {}
	for a in askerler:
		gecmis[a] = []
	var pencere := int(TAKILMA_PENCERE / ADIM)
	while sure < azami:
		var hepsi_vardi := true
		for p in plan:
			if not _yurut(p[0], p[1], ADIM):
				hepsi_vardi = false
		await get_tree().physics_frame
		sure += ADIM
		var takilan := 0
		var yerinde := 0
		var sayilan := 0
		for a in askerler:
			if not is_instance_valid(a):
				continue
			var q := a.global_position
			var d := Vector2(q.x - son_konum[a].x, q.z - son_konum[a].z).length()
			azami_adim = maxf(azami_adim, d)
			son_konum[a] = q
			if dunya != null and q.y < 3.0 and q.z < -25.2 and q.z > -28.8 and absf(q.x) > 3.4:
				sur_ici += 1
			var g: Array = gecmis[a]
			g.append(q)
			if g.size() > pencere:
				g.pop_front()
			if not ilerlemeli(a):
				continue
			sayilan += 1
			var uzak := Vector2(q.x, q.z).distance_to(_yuva2(a)) > VARIS
			if uzak:
				if g.size() == pencere and Vector2(q.x - g[0].x, q.z - g[0].z).length() < 0.2:
					takilan += 1
			else:
				yerinde += 1
		tepe = maxi(tepe, takilan)
		if hepsi_vardi and not vardi:
			vardi = true
		if vardi and gecis < 0.0 and yerinde == sayilan and sayilan > 0:
			gecis = sure
			azami = minf(azami, sure + 3.0)
	var iz := 0.0
	for i in askerler.size():
		if is_instance_valid(askerler[i]):
			var q := askerler[i].global_position
			iz += (i % 13 + 1) * (q.x * 1.7 + q.z * 0.9)
	var kalan := 0
	var kayip := 0
	var kapsul_ok := true
	for a in askerler:
		if not a.savasci.canli():
			kayip += 1
			continue
		if ilerlemeli(a) and Vector2(a.global_position.x, a.global_position.z).distance_to(_yuva2(a)) > VARIS:
			kalan += 1
			if OS.get_environment("TAKILMA_IZ") != "":
				print("  takılan %s yuva %s" % [a.global_position, _yuva2(a)])
		var cs := a.get_child(0) as CollisionShape3D
		var k := cs.shape as CapsuleShape3D
		if k == null or not is_equal_approx(k.radius, 0.35) or cs.disabled or a.collision_layer == 0:
			kapsul_ok = false
	kok.free()
	Dunya.kusatma = ""
	Dunya.kapi_kirik = true
	Dunya.gedik = false
	return {"kalan": kalan, "toplam": toplam, "tepe": tepe, "gecis": gecis, "azami_adim": azami_adim,
		"sur_ici": sur_ici, "kapsul_ok": kapsul_ok, "kayip": kayip, "iz": "%.4f" % iz}

func _yuva2(a: Asker) -> Vector2:
	var y := a.birlik.yuva_konumu(a.yuva)
	return Vector2(y.x, y.z)

# ------------------------------------------------------------------ gerçek savaş

const PerformansTest := preload("res://araclar/performans_test.gd")

## Asker bir yere gitmek istiyor mu (hedef menzil dışında ya da yuva uzakta)?
static func gitmek_istiyor(a: Node3D) -> bool:
	var s: Savasci = a.savasci
	if not s.savasiyor() or a.birlik == null or a.birlik.emir == Birlik.Emir.TUT:
		return false
	if s.durum != Savasci.Durum.BOSTA and s.durum != Savasci.Durum.BLOK:
		return false  # vuruş, sersemleme: yakın dövüş
	var h = a._hedef
	if is_instance_valid(h) and h.savasiyor():
		var d := a.global_position.distance_to(h.govde.global_position)
		return d > s.menzil + 1.5
	var y: Vector3 = a.birlik.yuva_konumu(a.yuva)
	return Vector2(a.global_position.x - y.x, a.global_position.z - y.z).length() > VARIS

func _meydan(n: int, kusatma: bool) -> void:
	seed(10030)
	var s: Savas
	var sahne: Node
	if kusatma:
		# Kuşatma kurulumu (garnizon_test gibi); sayılar katılımcıya oranlanır.
		var m := {"piyade": n * 3 / 10, "okcu": n / 10, "suvari": n / 20, "atli_okcu": 0}
		var d := {"piyade": n * 7 / 20, "okcu": n / 8, "suvari": 0, "atli_okcu": 0}
		Kampanya.bekleyen_savas = {"yerlesim": "Sınama", "kurulum": {"muttefik": m, "dusman": d,
			"biyom": "ova", "dusman_adi": "Sınama", "d_beceri": 0.5, "m_beceri": 0.5,
			"m_boluk": Savas.BOLUK[0], "d_boluk": Savas.BOLUK[1], "kusatma": true, "sur_turu": "kale"}}
		sahne = preload("res://sahneler/ana.tscn").instantiate()
		add_child(sahne)
		s = Savas.ornek
		if s.mevzi != null:
			s.mevzi_onayla()
		s._process(3.1)
		Dunya.koc_guncelle(40.0, 4)  # koçbaşı hesabıyla kapı açılır
	else:
		sahne = preload("res://sahneler/ana.tscn").instantiate()
		add_child(sahne)
		await get_tree().process_frame
		s = Savas.ornek
		var pt := PerformansTest.new()
		pt._sayilari_kur(s, n)
		pt.free()
		s.kurulum = {}
		s.baslat()
		s.mevzi_onayla()
	while not s.savasiyor():
		await get_tree().process_frame
	print("MEYDAN başlangıç savaşan=%d kuşatma=%s kapı_kırık=%s" % [Savasci.hepsi.filter(func(x): return x.savasiyor()).size(), kusatma, Dunya.kapi_kirik])
	s.grup_sec(0)
	s.emir_ver(Birlik.Emir.ILERLE)
	var gecmis := {}
	var pencere := int(TAKILMA_PENCERE / ADIM)
	var tepe := 0
	var toplam := 0
	var orneks := 0
	for k in 1800:
		await get_tree().physics_frame
		if not s.savasiyor():
			break  # savaş bitince askerler durur: takılma değil
		var takilan := 0
		var yerler := []
		for x in Savasci.hepsi:
			var a := x.govde
			if not (a is Asker):
				continue
			var g: Array = gecmis.get(a, [])
			g.append(a.global_position)
			if g.size() > pencere:
				g.pop_front()
			gecmis[a] = g
			if g.size() == pencere and gitmek_istiyor(a) \
					and Vector2(a.global_position.x - g[0].x, a.global_position.z - g[0].z).length() < 0.2:
				takilan += 1
				var dm := INF
				for r in x.rakipler():
					if r.savasiyor():
						dm = minf(dm, r.govde.global_position.distance_to(a.global_position))
				yerler.append("%s(%s,d%.1f,h%s)" % [a.global_position.snapped(Vector3(0.1, 0.1, 0.1)), Birlik.emir_adi(a.birlik.emir).left(3), dm, "%.1f" % a.global_position.distance_to(a._hedef.govde.global_position) if is_instance_valid(a._hedef) else "-"])
		tepe = maxi(tepe, takilan)
		toplam += takilan
		orneks += 1
		if k % 150 == 0:
			print("MEYDAN kare=%d takılan=%d %s" % [k, takilan, " ".join(yerler.slice(0, 12))])
		if s.bitti():
			break
	print("MEYDAN_SONUÇ n=%d kuşatma=%s düzeltme=%s kare=%d tepe=%d ortalama=%.2f" % [n, kusatma, Asker.yol_duzeltme, orneks, tepe, float(toplam) / orneks])
	sahne.free()
	Kampanya.bekleyen_savas = {}
	Dunya.kusatma = ""
