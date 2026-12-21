extends Node
## Ayrı XDG_DATA_HOME ile çalıştır. Mevcut ayar dosyasını her durumda koru.
var hata := 0
var sayi := 0
var bildirim := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if FileAccess.file_exists(Ayarlar.DOSYA):
		printerr("Boş bir test veri dizini kullanın.")
		get_tree().quit(2)
		return
	Ayarlar.kare_siniri = 2
	Ayarlar.uygula()
	denetle(Engine.max_fps == 60, "Eski 60 FPS kimliği")
	var ordu := Ayarlar.asker_sayisi
	var m := AyarMenusu.new()
	add_child(m)
	var silah := m.find_child("SilahSecimi", true, false) as OptionButton
	var eski_silah := Ayarlar.oyuncu_silah
	denetle(silah.item_count == 5 and silah.get_item_text(4) == "Topuz", "Beşinci silah")
	silah.item_selected.emit(4)
	var ayar := ConfigFile.new()
	denetle(ayar.load(Ayarlar.DOSYA) == OK and ayar.get_value("ayar", "oyuncu_silah") == 4, "Topuz seçimi kaydedildi")
	silah.item_selected.emit(eski_silah)
	var menzil := m.find_child("MenzilSecimi", true, false) as OptionButton
	denetle(menzil.item_count == 9, "Dokuz menzilli silah")
	menzil.item_selected.emit(7)
	denetle(ayar.load(Ayarlar.DOSYA) == OK and ayar.get_value("ayar", "menzilli_silah") == "cirit", "Cirit seçimi kaydedildi")
	menzil.item_selected.emit(0)
	var binek := m.find_child("BinekSecimi", true, false) as OptionButton
	denetle(binek.item_count == 10, "On binek")
	binek.item_selected.emit(7)
	denetle(ayar.load(Ayarlar.DOSYA) == OK and ayar.get_value("ayar", "binek_turu") == "dag_ati", "Binek seçimi kaydedildi")
	binek.item_selected.emit(3)
	var zorluk := m.find_child("ZorlukSecimi", true, false) as OptionButton
	denetle(zorluk.item_count == 5, "Beş zorluk")
	zorluk.item_selected.emit(4)
	denetle(ayar.load(Ayarlar.DOSYA) == OK and ayar.get_value("ayar", "zorluk") == "cok_zor", "Zorluk kaydedildi")
	zorluk.item_selected.emit(2)
	var profil := m.find_child("GrafikProfili", true, false) as OptionButton
	var sinir := m.find_child("KareSiniri", true, false) as OptionButton
	Ayarlar.degisti.connect(func(): bildirim += 1)
	for i in 4:
		profil.item_selected.emit(i + 1)
		denetle(Ayarlar.profil_no() == i and profil.selected == i + 1, "Profil %d" % i)
		denetle(Engine.max_fps == [30, 45, 60, 60][i], "Sınır %d" % i)
		denetle(sinir.get_selected_id() == Ayarlar.kare_siniri, "Menü eşleşmesi")
		denetle(bildirim == i + 1 and ordu == Ayarlar.asker_sayisi, "Tek bildirim, ordu sabit")
		var c := ConfigFile.new()
		denetle(c.load(Ayarlar.DOSYA) == OK, "Kayıt okunuyor")
		for alan in Ayarlar.PROFIL_ALANLARI:
			denetle(c.get_value("ayar", alan) == Ayarlar.get(alan), "Kayıt " + alan)
	sinir.item_selected.emit(sinir.get_item_index(3))
	denetle(profil.selected == 0 and Engine.max_fps == 45, "Özel ayar")
	Ayarlar.profil_uygula(1)
	Ayarlar._bekle = 0
	for i in 72:
		Ayarlar._process(1.0 / 45.0)
	denetle(is_equal_approx(Ayarlar._olcek, 0.75), "45 FPS hedefine ulaşınca ölçek korunur")
	for i in 50:
		Ayarlar._process(1.0 / 30.0)
	denetle(is_equal_approx(Ayarlar._olcek, 0.70), "Yavaşlayınca ölçek düşer")
	denetle(is_equal_approx(Ayarlar.cozunurluk, 0.75), "Üst sınır sabit")
	Ayarlar.notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
	denetle(Engine.max_fps == 15 and not Ayarlar.is_processing(), "Arka planda ölçek ölçülmez")
	Ayarlar.notification(NOTIFICATION_APPLICATION_PAUSED)
	Ayarlar.profil_uygula(2)
	Ayarlar.notification(NOTIFICATION_APPLICATION_RESUMED)
	denetle(Engine.max_fps == 15, "Odak geri gelmeden sınır kalkmaz")
	Ayarlar.notification(NOTIFICATION_APPLICATION_FOCUS_IN)
	denetle(Engine.max_fps == 60 and Ayarlar.is_processing(), "Yeni profil ile devam")
	Ayarlar.ata("kare_siniri", 0)
	Ayarlar.notification(NOTIFICATION_APPLICATION_PAUSED)
	denetle(Engine.max_fps == 15, "Tek duraklama bildirimi")
	Ayarlar.notification(NOTIFICATION_APPLICATION_RESUMED)
	denetle(Engine.max_fps == 0 and Ayarlar._bekle > 0.0, "Serbest sınır ve yeni örnekleme")
	m._kapat()
	await get_tree().process_frame
	Ayarlar.profil_uygula(0)
	denetle(not get_tree().paused and not AyarMenusu.acik, "Menü kapanışı")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Ayarlar.DOSYA))
	print("PROFİL · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
