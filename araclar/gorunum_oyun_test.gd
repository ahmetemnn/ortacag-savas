extends Node
## Gerçek karakter oluşturma sahnesi, materyal parametresi, kask ve kampanya kaydı.
const YUVA := 902047
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _dugme_bul(kok: Node, ad: String) -> Button:
	for b: Button in kok.find_children("*", "Button", true, false):
		if b.text == ad:
			return b
	return null

func _mat(g: AskerGorsel) -> ShaderMaterial:
	for mi: MeshInstance3D in g.model.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is ShaderMaterial and m.shader == AskerGorsel._ten_shader:
				return m
	return null

func _ready() -> void:
	var k := preload("res://sahneler/karakter_olustur.tscn").instantiate()
	add_child(k)
	await get_tree().process_frame
	k._adim = 7
	k._model = "paladin"
	k._gorunus.merge({"sac_tipi": 6, "sakal_tipi": 6, "klan": "Kurt", "bolum": 2, "renk3": Color.RED}, true)
	k._goster()
	var elit := _dugme_bul(k, "Elit")
	denetle(elit != null, "Rütbe butonu")
	if elit != null:
		elit.pressed.emit()
	denetle(k._rutbe_onizleme == 2 and k._gorsel._kask_gorunur(), "Elit kültür miğferi")
	denetle(not k._gorsel._sac_ek.visible and not k._gorsel._sakal_ek.visible, "Kültür miğferinde uzun ekler çakışmaz")
	k._yakin = true
	k._kask_goster()
	denetle(not k._gorsel._kask_gorunur() and k._gorsel._sac_ek.visible and k._gorsel._sakal_ek.visible, "Yakın bakışta gerçek miğfer kalkar")
	k._yakin = false
	k._kask_goster()
	denetle(k._gorsel._kask_gorunur() and not k._gorsel._sac_ek.visible, "Uzakta miğfer geri döner")
	var h := _dugme_bul(k, "Hazır görünüm değiştir")
	denetle(h != null, "Hazır görünüm düğmesi")
	if h != null:
		h.pressed.emit()
	denetle(k._hazir_no == 1 and k._gorunus.klan == "Kurt" and k._gorunus.bolum == 2 and k._gorunus.renk3 == Color.RED, "Hazır görünüm armayı korur")
	k._model = "paladin"
	k._adim = 6
	k._goster()
	var ifade := _dugme_bul(k, "Neşeli")
	denetle(ifade != null, "Yüz ifade seçeneği")
	if ifade != null:
		ifade.pressed.emit()
	var m := _mat(k._gorsel)
	denetle(k._gorunus.ifade == 3 and m != null and m.get_shader_parameter("ifade") == 3, "Gerçek yüz materyali ifade alır")
	k._model = "sovalye"
	k._goster()
	m = _mat(k._gorsel)
	denetle(_dugme_bul(k, "Neşeli") == null and k._gorunus.ifade == 3 and m != null and m.get_shader_parameter("ifade") == 0, "Şövalye desteklenmeyeni gizler, kayıt korunur")
	k._model = "paladin"
	k._goster()
	m = _mat(k._gorsel)
	denetle(m != null and m.get_shader_parameter("ifade") == 3, "Modele geri dönünce ifade geri gelir")
	# UI gerçek kayda yazan aynı normalleştirici ile oyuncu modeli oluştur.
	if Kampanya.kayit_var(YUVA):
		printerr("Test yuvası dolu")
		get_tree().quit(2)
		return
	Kampanya.yuva = YUVA
	Kampanya.yeni_oyun("tuccar", 2, false)
	Kampanya.oyuncu_model = k._model
	Kampanya.oyuncu_gorunus = GorunumProfili.duzelt(k._gorunus, k._model)
	denetle(Kampanya.kaydet() and Kampanya.yukle() and Kampanya.oyuncu_gorunus.ifade == 3 and Kampanya.oyuncu_gorunus.klan == "Kurt", "V3 ifade/klan kaydı")
	var o := Oyuncu.olustur(0, Color.BLUE)
	add_child(o)
	o.set_physics_process(false)
	o.gelisim_uygula(Kampanya.oyuncu_gelisimi())
	m = _mat(o.gorsel)
	denetle(m != null and m.get_shader_parameter("ifade") == 3, "Oynanışta kayıtlı ifade")
	# Bozuk eski görünüm gerçek v3 yükleyicide güvenle düzelir.
	Kampanya.oyuncu_model = "gecersiz"
	Kampanya.oyuncu_gorunus = {"boy": NAN, "ifade": 100, "sac": 3, "klan": "Kurt"}
	denetle(Kampanya.kaydet() and Kampanya.yukle() and Kampanya.oyuncu_model == "paladin" and Kampanya.oyuncu_gorunus.boy == 1.0 and Kampanya.oyuncu_gorunus.ifade == 3 and Kampanya.oyuncu_gorunus.kas == 3 and Kampanya.oyuncu_gorunus.klan == "Kurt", "Bozuk eski kayıt normalleştirme")
	Kampanya.kayit_sil(YUVA)
	print("GÖRÜNÜM OYUN · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
