extends RefCounted
## Ses dengesi: efekt tekrar sınırı ve havuz doluluğuna göre kısma (OC-0026).
## Saf hesap; düğüm, ses dosyası veya global durum kullanmaz. Ses havuzu bağlantısı ayrıdır.
## Kalabalık sesler (toynak, savur, vızıltı) seyrek, önemli geri bildirim (çelik, darbe,
## isabet, olay) sık geçer. Havuz doldukça önemsiz efektler daha çok kısılır.

## Mobil tekrar alt sınırı (ms), 35..140.
const ARALIK_MOBIL := {
	"bagir": 140, "aci": 140, "olum": 140, "hucum": 140, "alkis": 140,
	"temas_tahta": 35, "temas_deri": 35, "temas_zincir": 35, "temas_levha": 35, "temas_tas": 90,
	"celik": 35, "darbe": 35, "boru": 35, "zafer": 35, "yenilgi": 35,
	"ok_beden": 45, "ok_kalkan": 45, "dusme": 70, "yay": 90,
	"kalkan_kir": 60, "kalkan_vur": 140, "dur": 140, "cekil": 140, "ok_yagmur": 140,
	"ok_yer": 110, "ok_vizilti": 120, "savur": 130, "toynak": 140,
}
## Masaüstü tekrar alt sınırı (ms), 10..70; mobil değeri aşmaz.
const ARALIK_MASAUSTU := {
	"bagir": 70, "aci": 70, "olum": 70, "hucum": 70, "alkis": 70,
	"temas_tahta": 10, "temas_deri": 10, "temas_zincir": 10, "temas_levha": 10, "temas_tas": 40,
	"celik": 10, "darbe": 10, "boru": 10, "zafer": 10, "yenilgi": 10,
	"ok_beden": 15, "ok_kalkan": 15, "dusme": 30, "yay": 40,
	"kalkan_kir": 20, "kalkan_vur": 70, "dur": 70, "cekil": 70, "ok_yagmur": 70,
	"ok_yer": 50, "ok_vizilti": 55, "savur": 60, "toynak": 70,
}
## Önemsizlik ağırlığı 0..1: dolu havuzda en çok bu oranla AZAMI_KISMA uygulanır.
const ONEMSIZLIK := {
	"bagir": 0.6, "aci": 0.5, "olum": 0.3, "hucum": 0.0, "alkis": 0.0,
	"temas_tahta": 0.2, "temas_deri": 0.2, "temas_zincir": 0.2, "temas_levha": 0.15, "temas_tas": 0.7,
	"kalkan_kir": 0.1, "kalkan_vur": 0.0, "dur": 0.0, "cekil": 0.0, "ok_yagmur": 0.4,
	"boru": 0.0, "zafer": 0.0, "yenilgi": 0.0,
	"darbe": 0.1, "celik": 0.15, "ok_beden": 0.2, "ok_kalkan": 0.2,
	"dusme": 0.5, "yay": 0.6, "ok_yer": 0.8, "ok_vizilti": 0.8,
	"savur": 0.9, "toynak": 1.0,
}
const BILINMEYEN_MOBIL := 60
const BILINMEYEN_MASAUSTU := 30
const BILINMEYEN_ONEMSIZLIK := 0.5
const AZAMI_KISMA := -9.0

## Aynı efektin iki çalışı arasındaki en kısa süre (ms).
static func aralik_ms(ad: String, mobil: bool) -> int:
	if mobil:
		return clampi(int(ARALIK_MOBIL.get(ad, BILINMEYEN_MOBIL)), 35, 140)
	var mob := clampi(int(ARALIK_MOBIL.get(ad, BILINMEYEN_MOBIL)), 35, 140)
	return mini(clampi(int(ARALIK_MASAUSTU.get(ad, BILINMEYEN_MASAUSTU)), 10, 70), mob)

## Havuz doluluğuna göre ek ses seviyesi (dB), -9..0. Boş havuzda ve geçersiz kapasitede 0.
static func kisma_db(ad: String, aktif: int, kapasite: int) -> float:
	if kapasite <= 0 or aktif <= 0:
		return 0.0
	var doluluk := clampf(float(aktif) / float(kapasite), 0.0, 1.0)
	var agirlik := clampf(float(ONEMSIZLIK.get(ad, BILINMEYEN_ONEMSIZLIK)), 0.0, 1.0)
	# Karesel eğri: az dolu havuzda neredeyse kısma yok, dolmaya yakın hızla artar.
	var db := AZAMI_KISMA * agirlik * doluluk * doluluk
	return clampf(db, AZAMI_KISMA, 0.0) if db < 0.0 else 0.0
