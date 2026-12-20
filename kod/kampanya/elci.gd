extends RefCounted
## Barışta elçi gönderme: saf ve deterministik teklif hesabı.
## Durum değiştirmez, kayıt yazmaz. Kampanya teklifi gösterir, kabul edilirse
## altını düşer, ilişkiyi `kazanc` kadar artırır ve ziyaret gününü kendisi saklar.
##
## teklif(iliski, un, gun, son_gun) -> {altin: int, kazanc: int, bekleme: int, aciklama: String}
##  - iliski: -100..100 (dışı kırpılır), un: >= 0, gun: geçerli gün, son_gun: son ziyaret (-1 = hiç)
##  - kazanc > 0 yalnız elçi şimdi gönderilebiliyorsa. Gönderilemiyorsa altin ve kazanc 0 olur.
##  - bekleme: yeni elçiye kalan gün (0..BEKLEME).

const BEKLEME := 7            # iki elçi arası gün
const ILISKI_EN_AZ := -100
const ILISKI_EN_FAZLA := 100
const KAZANC_TABAN := 2       # dost krallıkta bile en az bu kadar (100'e kadar)
const KAZANC_ADIM := 25       # her 25 eksik ilişki puanı +1 kazanç → -100'de 10
const ALTIN_TABAN := 100      # ilişki 100'e yakınken taban ücret
const INDIRIM_UN := 5         # her 5 ün %1 indirim
const INDIRIM_EN_FAZLA := 40  # en fazla %40 (200 ün)

@warning_ignore("integer_division")
static func teklif(iliski: int, un: int, gun: int, son_gun: int) -> Dictionary:
	var i := clampi(iliski, ILISKI_EN_AZ, ILISKI_EN_FAZLA)
	var u := maxi(un, 0)
	var g := maxi(gun, 0)
	var bekleme := 0
	if son_gun >= 0:
		# Saat geri giderse (bozuk/eski kayıt) beklemeyi BEKLEME ile sınırla.
		bekleme = clampi(son_gun + BEKLEME - g, 0, BEKLEME)
	var sonuc := {"altin": 0, "kazanc": 0, "bekleme": bekleme, "aciklama": ""}
	if i >= ILISKI_EN_FAZLA:
		sonuc.aciklama = "İlişki en üst düzeyde; elçiye gerek yok."
		return sonuc
	if bekleme > 0:
		sonuc.aciklama = "Önceki elçi yeni döndü. %d gün sonra yeniden gönderilebilir." % bekleme
		return sonuc
	var eksik := ILISKI_EN_FAZLA - i                     # 1..200
	var kazanc := mini(KAZANC_TABAN + ceili(eksik / float(KAZANC_ADIM)), eksik)
	var indirim := mini(u / INDIRIM_UN, INDIRIM_EN_FAZLA)
	var ham := ALTIN_TABAN + eksik                       # 101..300
	var altin := maxi(1, ham * (100 - indirim) / 100)
	sonuc.altin = altin
	sonuc.kazanc = kazanc
	var ton := "Soğuk bir karşılama bekleniyor; hediyeler buzları eritebilir." if i < -30 \
		else ("Saray elçiyi temkinle dinleyecek." if i < 30 else "Elçi dostça ağırlanacak.")
	sonuc.aciklama = "%s %d altınlık hediyeyle ilişki +%d.%s" % [ton, altin, kazanc,
		(" Ününüz sayesinde %%%d indirim." % indirim) if indirim > 0 else ""]
	return sonuc
