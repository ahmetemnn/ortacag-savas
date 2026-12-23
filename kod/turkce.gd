class_name Turkce
## Türkçe yazım yardımcıları: büyük harf ve özel ada gelen ekler.

## String.to_upper() "i"yi "I" yapar.
static func buyuk(s: String) -> String:
	return s.replace("i", "İ").to_upper()

## Özel ada ek: hal "i" (belirtme), "e" (yönelme), "in" (tamlayan), "de" (bulunma), "den" (ayrılma).
## ek("Zahrun", "i") → "Zahrun'u" · ek("Kurultay Kalesi", "i") → "Kurultay Kalesi'ni"
static func ek(ad: String, hal: String) -> String:
	var k := ad.replace("I", "ı").replace("İ", "i").to_lower()
	var unlu := "i"
	for i in range(k.length() - 1, -1, -1):
		if "aâeıiîoöuûü".contains(k[i]):
			unlu = k[i]
			break
	var kalin := "aâıouû".contains(unlu)
	var dar: String = {"a": "ı", "â": "ı", "ı": "ı", "o": "u", "u": "u", "û": "u", "ö": "ü", "ü": "ü"}.get(unlu, "i")
	var genis := "a" if kalin else "e"
	var son := k.right(1)
	var sesli := "aâeıiîoöuûü".contains(son)
	# Tamlama biçimindeki yer adları (… Kalesi, … Pazarı) araya n alır
	var tamlama := sesli and k.contains(" ") and "ıiuü".contains(son) and not k.ends_with("köprü") and not k.ends_with("kuyu") and not k.ends_with(" banu")
	var sert := "çfhkpsşt".contains(son)
	match hal:
		"i": return ad + "'" + (("n" if tamlama else "y") if sesli else "") + dar
		"e": return ad + "'" + (("n" if tamlama else "y") if sesli else "") + genis
		"in": return ad + "'" + ("n" if sesli else "") + dar + "n"
		"de", "den": return ad + "'" + ("n" if tamlama else "") + ("t" if sert else "d") + genis + ("n" if hal == "den" else "")
	return ad
