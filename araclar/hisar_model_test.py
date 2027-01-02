"""Bob araçları PYTHONPATH içindeyken oyunla aynı 12 GLB'yi üret ve ölç."""
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import numpy as np

from hisarlar import modeller


class HisarTesti(unittest.TestCase):
    def test_geometri(self):
        for ad, t in modeller():
            with self.subTest(model=ad):
                # Atlas yazıcısındaki yelpaze üçgenlemesiyle aynı sıra.
                ucgenler = np.array([(p[0], p[i-1], p[i]) for grup in t.grup.values()
                                      for p, _ in grup for i in range(2, len(p))])
                self.assertTrue(np.isfinite(ucgenler).all())
                a, b, c = np.swapaxes(ucgenler, 0, 1)
                alan = np.linalg.norm(np.cross(b-a, c-a), axis=1)
                self.assertGreater(alan.min(), 1e-7)
                if ad == "kusatma_kapisi":
                    self.assertAlmostEqual(a[:, 2].min(), -1.75, delta=.03)
                    self.assertAlmostEqual(a[:, 2].max(), 1.75, delta=.03)
                else:
                    self.assertAlmostEqual(ucgenler[:, :, 2].min(), 0, delta=.03)

    def test_oyundaki_dosyalar(self):
        hedef = Path(__file__).resolve().parents[1] / "assets" / "hisar"
        with TemporaryDirectory() as dizin:
            for ad, t in modeller():
                with self.subTest(model=ad):
                    yol = Path(dizin) / (ad + ".glb")
                    t.yaz(ad, yol)
                    self.assertTrue(yol.read_bytes() == (hedef / yol.name).read_bytes(),
                                    f"{ad} kaynağı ile oyun modeli uyuşmuyor")
            self.assertEqual({p.name for p in Path(dizin).glob("*.glb")},
                             {p.name for p in hedef.glob("*.glb")})


if __name__ == "__main__":
    unittest.main()
