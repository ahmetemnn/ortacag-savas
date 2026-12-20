extends RefCounted
## Menzilli silah dengesi: yay, arbalet, cirit ve fırlatma baltası profilleri.
## Saf veri modülü: RNG yok, durum yok, sahne erişimi yok, başka koda bağlı değil.
## Kullanım: const MenzilDengesi := preload("res://kod/dovus/menzil_dengesi.gd")
##   var p := MenzilDengesi.profil("kisa_yay")   # her çağrıda bağımsız sözlük
## Bilinmeyen kimlik → boş sözlük.
##
## Alanlar
##   ad          Türkçe görünen ad.
##   hiz         çıkış hızı (m/sn). Düşüş ve uçuş süresi bundan türetilir.
##   hasar       isabet başına temel hasar (zırh ve bölge çarpanı öncesi).
##   germe       germe/kurma süresi (sn). Atıştan önce beklenen süre.
##   toparlanma  atıştan sonra yeni atışa hazırlanma süresi (sn).
##   ruzgar      rüzgâr duyarlılık çarpanı (1.0 = ölçü). Hafif ve yavaş mermi daha duyarlıdır.
##   sapma       en iyi nişanda açısal sapma (derece, ± yarım açı).
##   atli        true ise at üstünden ateş edilebilir.
##   cephane     tek seferde taşınan mermi sayısı.
##
## Denge fikri
##   Yaylar: hız ve hasar yay gücüyle artar, germe süresi de uzar.
##   Arbalet: yüksek hız ve hasar, düşük rüzgâr ve sapma; bedeli uzun kurma ve az cephane.
##   Cirit ve fırlatma baltası: yavaş, rüzgâra açık, sapması yüksek; ama hızlı hazır ve ağır vurur.
##   Atlı kullanım yalnız tek elle ve kısa kurulan silahlarda (kısa yay, kompozit yay, cirit).

## Sabit sıra: arayüz ve testler bu sırayı kullanır.
const KIMLIKLER: Array[String] = [
	"kisa_yay", "uzun_yay", "kompozit_yay", "av_yayi", "savas_yayi",
	"hafif_arbalet", "agir_arbalet", "cirit", "firlatma_baltasi",
]

const ALANLAR: Array[String] = [
	"ad", "hiz", "hasar", "germe", "toparlanma", "ruzgar", "sapma", "atli", "cephane",
]

## Dayanıklı sınırlar (test ve çağıran için).
const HIZ_EN_AZ := 10.0
const HIZ_EN_COK := 100.0
const GERME_EN_AZ := 0.3
const GERME_EN_COK := 3.0
const RUZGAR_EN_AZ := 0.3
const RUZGAR_EN_COK := 2.0
const SAPMA_EN_COK := 5.0

const PROFILLER := {
	"kisa_yay": {"ad": "Kısa Yay", "hiz": 50.0, "hasar": 42.0, "germe": 0.7,
		"toparlanma": 0.35, "ruzgar": 1.0, "sapma": 1.5, "atli": true, "cephane": 24},
	"uzun_yay": {"ad": "Uzun Yay", "hiz": 62.0, "hasar": 58.0, "germe": 1.1,
		"toparlanma": 0.6, "ruzgar": 0.85, "sapma": 0.9, "atli": false, "cephane": 20},
	"kompozit_yay": {"ad": "Kompozit Yay", "hiz": 66.0, "hasar": 52.0, "germe": 0.9,
		"toparlanma": 0.5, "ruzgar": 0.8, "sapma": 1.0, "atli": true, "cephane": 22},
	"av_yayi": {"ad": "Av Yayı", "hiz": 46.0, "hasar": 36.0, "germe": 0.8,
		"toparlanma": 0.45, "ruzgar": 1.1, "sapma": 1.2, "atli": false, "cephane": 18},
	"savas_yayi": {"ad": "Savaş Yayı", "hiz": 58.0, "hasar": 64.0, "germe": 1.3,
		"toparlanma": 0.7, "ruzgar": 0.8, "sapma": 1.1, "atli": false, "cephane": 16},
	"hafif_arbalet": {"ad": "Hafif Arbalet", "hiz": 70.0, "hasar": 56.0, "germe": 1.4,
		"toparlanma": 0.8, "ruzgar": 0.6, "sapma": 0.6, "atli": false, "cephane": 14},
	"agir_arbalet": {"ad": "Ağır Arbalet", "hiz": 82.0, "hasar": 88.0, "germe": 2.6,
		"toparlanma": 1.4, "ruzgar": 0.5, "sapma": 0.4, "atli": false, "cephane": 8},
	"cirit": {"ad": "Cirit", "hiz": 24.0, "hasar": 48.0, "germe": 0.5,
		"toparlanma": 0.9, "ruzgar": 1.5, "sapma": 3.0, "atli": true, "cephane": 5},
	"firlatma_baltasi": {"ad": "Fırlatma Baltası", "hiz": 18.0, "hasar": 60.0, "germe": 0.6,
		"toparlanma": 1.1, "ruzgar": 1.8, "sapma": 3.5, "atli": false, "cephane": 4},
}

## Kimliğin profilini bağımsız bir sözlük olarak verir; bilinmeyen kimlikte boş sözlük.
## Dönen sözlük değiştirilse bile tablo ve sonraki çağrılar etkilenmez.
static func profil(tur: String) -> Dictionary:
	if not PROFILLER.has(tur):
		return {}
	return (PROFILLER[tur] as Dictionary).duplicate(true)
