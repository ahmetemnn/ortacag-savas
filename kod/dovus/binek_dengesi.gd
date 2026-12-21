extends RefCounted
## Binek dengesi: on binek türünün saf veri profili. Durum, RNG ve sahne erişimi yok.
## Kullanım: const BinekDengesi := preload("res://kod/dovus/binek_dengesi.gd")
##   var p := BinekDengesi.profil("hafif_savas_ati")   # her çağrıda bağımsız sözlük
## Bilinmeyen kimlik → boş sözlük. Hareket, yorgunluk, arazi, çarpışma ve kayıt kapsam dışı.
##
## Alanlar
##   ad            görünen ad
##   hiz           yaya olmayan tam gaz hız (m/sn)
##   ivme          hızlanma (m/sn²)
##   donus         düşük hızda dönüş (rad/sn)
##   can           binek canı
##   zirh          hasar azaltma oranı, 0..ZIRH_EN_COK
##   dayaniklilik  azami dayanıklılık (yorgunluk havuzu)
##   camur         çamurda hız çarpanı, 0..1
##   yokus         yokuşta hız çarpanı, 0..1

const ZIRH_EN_COK := 0.6

const KIMLIKLER: Array[String] = [
	"yuk_ati", "bozkir_ati", "av_ati", "hafif_savas_ati", "agir_savas_ati",
	"hizli_at", "dayanikli_at", "dag_ati", "col_ati", "muhafiz_ati",
]

## Rol notları: yük atı yavaş ve taşıyıcı; bozkır atı atlı okçu için çevik;
## av atı dengeli; hafif savaş atı (referans) hücum; ağır savaş atı çok zırhlı ama
## yavaş ve çamurda zayıf; hızlı at en hızlı ama kırılgan; dayanıklı at en uzun soluklu;
## dağ atı yokuşta ve dönüşte iyi; çöl atı çamurda zayıf ama dayanıklı; muhafız atı
## yüksek can ve zırhla dengeli.
const _VERI := {
	"yuk_ati": {"ad": "Yük Atı", "hiz": 6.0, "ivme": 3.2, "donus": 1.6, "can": 200.0,
		"zirh": 0.1, "dayaniklilik": 160.0, "camur": 0.7, "yokus": 0.75},
	"bozkir_ati": {"ad": "Bozkır Atı", "hiz": 10.0, "ivme": 5.6, "donus": 2.8, "can": 140.0,
		"zirh": 0.0, "dayaniklilik": 140.0, "camur": 0.85, "yokus": 0.8},
	"av_ati": {"ad": "Av Atı", "hiz": 8.5, "ivme": 4.6, "donus": 2.6, "can": 130.0,
		"zirh": 0.02, "dayaniklilik": 120.0, "camur": 0.8, "yokus": 0.85},
	"hafif_savas_ati": {"ad": "Hafif Savaş Atı", "hiz": 9.5, "ivme": 5.0, "donus": 2.4, "can": 170.0,
		"zirh": 0.12, "dayaniklilik": 130.0, "camur": 0.75, "yokus": 0.78},
	"agir_savas_ati": {"ad": "Ağır Savaş Atı", "hiz": 8.0, "ivme": 3.6, "donus": 1.7, "can": 240.0,
		"zirh": 0.4, "dayaniklilik": 110.0, "camur": 0.55, "yokus": 0.65},
	"hizli_at": {"ad": "Hızlı At", "hiz": 11.5, "ivme": 6.2, "donus": 2.5, "can": 120.0,
		"zirh": 0.0, "dayaniklilik": 90.0, "camur": 0.65, "yokus": 0.7},
	"dayanikli_at": {"ad": "Dayanıklı At", "hiz": 8.2, "ivme": 4.2, "donus": 2.1, "can": 190.0,
		"zirh": 0.15, "dayaniklilik": 220.0, "camur": 0.8, "yokus": 0.85},
	"dag_ati": {"ad": "Dağ Atı", "hiz": 7.5, "ivme": 4.0, "donus": 2.9, "can": 160.0,
		"zirh": 0.08, "dayaniklilik": 170.0, "camur": 0.82, "yokus": 0.95},
	"col_ati": {"ad": "Çöl Atı", "hiz": 8.8, "ivme": 4.4, "donus": 2.3, "can": 150.0,
		"zirh": 0.03, "dayaniklilik": 200.0, "camur": 0.6, "yokus": 0.8},
	"muhafiz_ati": {"ad": "Muhafız Atı", "hiz": 9.0, "ivme": 4.8, "donus": 2.6, "can": 220.0,
		"zirh": 0.3, "dayaniklilik": 150.0, "camur": 0.7, "yokus": 0.75},
}

## Kimliğin profilini her çağrıda yeni bir sözlük olarak verir. Bilinmeyen → {}.
static func profil(tur: String) -> Dictionary:
	var v: Variant = _VERI.get(tur)
	if v == null:
		return {}
	return (v as Dictionary).duplicate(true)
