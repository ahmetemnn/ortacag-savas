"""Bob araçlarıyla kaynak modeli sınar. Oyun çalışırken yüklenmez.

PYTHONPATH=/yol/bob-main/tools python3 araclar/gemi_model_test.py
"""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from gemiler import kadirga, yelkenli


class DonanimTesti(unittest.TestCase):
    def test_sancak_carmihi(self):
        gemi = kadirga()
        gemi.donanimi_denetle()
        # İlk çizimdeki yanlış bağlantı Latin yelkeninin içinden geçiyordu.
        gemi.ip((1.15, -2.46, 1.03), (0, .19, 6.09), .027)
        with self.assertRaisesRegex(ValueError, "Halat yelkeni deliyor"):
            gemi.donanimi_denetle()

    def test_uc_baglantisi(self):
        gemi = yelkenli()
        gemi.ip((0, -1, 6.8), (0, .02, 6.8))
        gemi.donanimi_denetle()

    def test_yeniden_uret(self):
        hedef = Path(__file__).resolve().parents[1] / "assets" / "gemi"
        with TemporaryDirectory() as dizin:
            for yap, ad in [(yelkenli, "YukYelkenlisi"), (kadirga, "Kadirga")]:
                yol = Path(dizin) / (yap.__name__ + ".glb")
                yap().yaz(ad, yol)
                self.assertTrue(yol.read_bytes() == (hedef / yol.name).read_bytes(),
                                f"{ad} kaynağı ile oyun modeli uyuşmuyor")


if __name__ == "__main__":
    unittest.main()
