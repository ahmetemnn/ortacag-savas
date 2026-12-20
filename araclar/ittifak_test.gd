extends Node
const YUVA := 902025
var K := Kampanya
var hata := 0
var sayi := 0

func denetle(ok: bool, ad: String) -> void:
	sayi += 1
	if not ok:
		hata += 1
		printerr("BAŞARISIZ · ", ad)

func _ready() -> void:
	if K.kayit_var(YUVA):
		get_tree().quit(2)
		return
	K.yuva = YUVA
	K.yeni_oyun("tuccar", 2, false)
	denetle(K.ittifak_kur(2) != "", "Bağımsız oyuncu")
	K.krallik_kur("Hisar")
	var ben := K.OYUNCU_K
	K.yerlesimler[0].krallik = ben
	K.savaslar.clear()
	denetle(K.ittifak_kur(1) != "" and K.ittifak_kur(ben) != "", "Yetersiz ilişki ve kendine teklif")
	var ekran := HaritaArayuz.new()
	add_child(ekran)
	ekran._krallik_gorusme(2, {})
	denetle(ekran._pencere.find_children("*", "Button", true, false).any(func(b): return b.text == "İttifak kur"), "Teklif düğmesi")
	denetle(ekran._pencere.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("Elçi gönder")), "Elçi düğmesi")
	K.altin = 0
	denetle(K.elci_gonder(1) != "" and K.iliski[1] == 0 and K.elci_gunleri.is_empty(), "Yetersiz altın")
	K.altin = 1000
	var teklif := K.elci_teklifi(1)
	denetle(K.elci_gonder(1) == "" and K.iliski[1] == teklif.kazanc and K.altin == 1000 - teklif.altin, "Teklifin uygulanması")
	var bakiye := K.altin
	denetle(K.elci_gonder(1) != "" and K.elci_teklifi(2).bekleme == 0 and K.altin == bakiye, "Krallığa özel bekleme")
	K.savas_ilan(3, 2)
	denetle(K.ittifak_kur(2) == "" and K.ittifak_kalan() == 30, "İttifak kurma")
	ekran._krallik_gorusme(2, {})
	var secimler := ekran._pencere.find_children("*", "Button", true, false)
	denetle(secimler.any(func(b): return b.text.begins_with("İttifakı bitir")) and not secimler.any(func(b): return b.text == "Savaş ilan et"), "Müttefik ekranı")
	ekran.free()
	denetle(not K.savasta(ben, 3), "Eski savaşlar kapsam dışı")
	denetle(K.ittifak_kur(2) != "", "Süreyi yenileyerek uzatma yok")
	K.savas_ilan(2, ben)
	denetle(K.savas_ilan_et(2) != "" and not K.savasta(ben, 2) and K.iliski[2] == 30, "Müttefike saldırı engeli")
	K.savas_ilan(ben, 0)
	denetle(K.elci_gonder(0) != "" and K.altin == bakiye, "Düşmana elçi gönderilmez")
	denetle(not K.savasta(2, 0), "Saldırı savaşı kapsam dışı")
	K.savas_ilan(1, ben)
	K.savas_ilan(1, ben)
	denetle(K.savasta(1, 2) and K.savaslar.size() == 4, "Tek seferlik yardım")
	K.savas_ilan(4, 2)
	denetle(K.savasta(4, ben), "Karşılıklı yardım")
	K.saat += 24
	denetle(K.kaydet(), "Kayıt")
	K._ittifak_sil()
	denetle(K.yukle() and K.muttefik == 2 and K.ittifak_kalan() == 29, "Yükleme")
	denetle(K.elci_teklifi(1).kazanc == 0, "Savaşta teklif kapalı")
	K.baris_yap(1, ben)
	denetle(K.elci_teklifi(1).bekleme == 6, "Elçi süresi kayıttan döndü")
	denetle(K.ittifak_boz(2) == "" and K.iliski[2] == 20 and K.savasta(ben, 4), "Erken ayrılma")
	denetle(K.ittifak_boz(2) != "" and K.iliski[2] == 20, "Tek ceza")
	K.ittifak_kur(2)
	K.saat += 30 * 24
	K.savas_ilan(5, 2)
	denetle(K.ittifak_kalan() == 0 and not K.savasta(5, ben), "Süre bitimi")
	K.ittifak_kur(2)
	var veri := K._kayit_verisi()
	veri.erase("elci_gunleri")
	veri.erase("muttefik")
	veri.erase("ittifak_sonu")
	var f := FileAccess.open(K.yuva_yolu(YUVA), FileAccess.WRITE)
	f.store_var(veri)
	f.close()
	denetle(K.yukle() and K.muttefik == -1 and K.elci_gunleri.is_empty(), "Önceki v3 kaydı")
	K.ittifak_kur(2)
	K._krallik_yikildi(2)
	denetle(K.muttefik == -1 and K.ittifak_kur(2) != "", "Yıkılan krallık")
	K.kayit_sil(YUVA)
	print("İTTİFAK · %d denetim · %d hata" % [sayi, hata])
	get_tree().quit(1 if hata else 0)
