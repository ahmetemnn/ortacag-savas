using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Oyun, editörde elle kurulmuş bir sahneye ihtiyaç duymadan her şeyi koddan kurar:
    /// ışık, gökyüzü, savaş alanı, dekor, girdi, arayüz ve savaş.
    /// Sahne boş olsa bile ilk sahne yüklenince otomatik çalışır.
    /// </summary>
    public static class GameBootstrap
    {
        [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
        static void Boot()
        {
            if (Object.FindAnyObjectByType<BattleManager>() != null) return;

            Application.targetFrameRate = 60;
            QualitySettings.vSyncCount = 0;
            QualitySettings.shadowDistance = 35f;
            Screen.sleepTimeout = SleepTimeout.NeverSleep;
            Screen.orientation = ScreenOrientation.LandscapeLeft;

            // Sahnedeki varsayılan kamera ve ışıkları kaldır, kendimiz kuruyoruz.
            foreach (Camera c in Object.FindObjectsByType<Camera>(FindObjectsSortMode.None)) Object.Destroy(c.gameObject);
            foreach (Light l in Object.FindObjectsByType<Light>(FindObjectsSortMode.None)) Object.Destroy(l.gameObject);

            BuildLighting();
            WorldBuilder.Build(Random.Range(0, 100000));

            GameObject sys = new GameObject("Oyun");
            sys.AddComponent<MobileInput>();
            sys.AddComponent<Hud>();
            BattleManager bm = sys.AddComponent<BattleManager>();
            bm.StartBattle();
        }

        static void BuildLighting()
        {
            GameObject sun = new GameObject("Gunes");
            Light l = sun.AddComponent<Light>();
            l.type = LightType.Directional;
            l.color = new Color(1f, 0.93f, 0.82f);
            l.intensity = 1.15f;
            l.shadows = LightShadows.Soft;
            l.shadowStrength = 0.75f;
            sun.transform.rotation = Quaternion.Euler(42f, -35f, 0f);
            RenderSettings.sun = l;

            RenderSettings.ambientMode = UnityEngine.Rendering.AmbientMode.Trilight;
            RenderSettings.ambientSkyColor = new Color(0.62f, 0.7f, 0.82f);
            RenderSettings.ambientEquatorColor = new Color(0.55f, 0.55f, 0.5f);
            RenderSettings.ambientGroundColor = new Color(0.3f, 0.28f, 0.22f);

            RenderSettings.fog = true;
            RenderSettings.fogMode = FogMode.Linear;
            RenderSettings.fogColor = new Color(0.72f, 0.78f, 0.84f);
            RenderSettings.fogStartDistance = 40f;
            RenderSettings.fogEndDistance = 180f;
        }
    }

    /// <summary>Savaş alanını ve dekoru (ağaçlar, kayalar, çadırlar, sancaklar) üretir.</summary>
    public static class WorldBuilder
    {
        public static void Build(int seed)
        {
            Random.State old = Random.state;
            Random.InitState(seed);

            Transform root = new GameObject("Dunya").transform;

            // Zemin: büyük, çarpışmalı bir küp (CharacterController için)
            GameObject ground = Prim.Make(PrimitiveType.Cube, root, new Vector3(0f, -0.5f, 0f), new Vector3(400f, 1f, 400f),
                Mats.Hex("#6E7F3A"), 0.05f, 0f, keepCollider: true, name: "Zemin");
            ground.GetComponent<MeshRenderer>().shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;

            // Zemin lekeleri: toprak ve koyu çimen yamaları (görsel çeşitlilik)
            for (int i = 0; i < 60; i++)
            {
                Vector3 p = new Vector3(Random.Range(-90f, 90f), 0.005f + i * 0.0002f, Random.Range(-90f, 90f));
                float s = Random.Range(4f, 14f);
                Color col = Random.value < 0.5f ? Mats.Hex("#7D6B45") : Mats.Hex("#5B6E2F");
                GameObject patch = Prim.Make(PrimitiveType.Cylinder, root, p, new Vector3(s, 0.005f, s * Random.Range(0.6f, 1f)), col);
                patch.transform.rotation = Quaternion.Euler(0f, Random.Range(0f, 360f), 0f);
                patch.GetComponent<MeshRenderer>().shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            }

            // Savaş alanının kenarlarında ağaçlar (ortası açık)
            for (int i = 0; i < 140; i++)
            {
                Vector3 p = RandomRing(28f, 120f);
                Tree(root, p, Random.Range(0.8f, 1.5f));
            }

            // Kayalar
            for (int i = 0; i < 40; i++)
            {
                Vector3 p = RandomRing(18f, 100f);
                float s = Random.Range(0.6f, 2.4f);
                GameObject rock = Prim.Make(PrimitiveType.Sphere, root, p + Vector3.up * s * 0.2f,
                    new Vector3(s * 1.3f, s * 0.7f, s), Mats.Hex("#8A8780"), 0.2f, 0f, keepCollider: true, name: "Kaya");
                rock.transform.rotation = Quaternion.Euler(Random.Range(-10f, 10f), Random.Range(0f, 360f), 0f);
            }

            // İki ordunun kampları
            Camp(root, new Vector3(0f, 0f, -34f), BattleManager.AllyColor);
            Camp(root, new Vector3(0f, 0f, 34f), BattleManager.EnemyColor);

            // Uzakta tepeler (ufuk siluetleri)
            for (int i = 0; i < 18; i++)
            {
                float a = i / 18f * Mathf.PI * 2f + Random.Range(-0.1f, 0.1f);
                float d = Random.Range(150f, 190f);
                float h = Random.Range(18f, 45f);
                float w = Random.Range(50f, 90f);
                Prim.Make(PrimitiveType.Sphere, root, new Vector3(Mathf.Cos(a) * d, -h * 0.35f, Mathf.Sin(a) * d),
                    new Vector3(w, h, w), Mats.Hex("#5F7048"), name: "Tepe")
                    .GetComponent<MeshRenderer>().shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            }

            // Hareketsiz dünyayı tek seferde birleştir (çizim çağrılarını azaltır)
            StaticBatchingUtility.Combine(root.gameObject);
            Random.state = old;
        }

        static Vector3 RandomRing(float minR, float maxR)
        {
            float a = Random.Range(0f, Mathf.PI * 2f);
            float r = Mathf.Sqrt(Random.Range(minR * minR, maxR * maxR));
            return new Vector3(Mathf.Cos(a) * r, 0f, Mathf.Sin(a) * r);
        }

        static void Tree(Transform root, Vector3 p, float s)
        {
            Transform t = new GameObject("Agac").transform;
            t.SetParent(root, false);
            t.position = p;
            Prim.Make(PrimitiveType.Cylinder, t, new Vector3(0f, 1.2f * s, 0f), new Vector3(0.35f * s, 1.2f * s, 0.35f * s),
                Mats.Hex("#5A3F27"), keepCollider: true);
            bool pine = Random.value < 0.55f;
            if (pine)
            {
                Color g = Mats.Hex("#2F5A33");
                for (int k = 0; k < 3; k++)
                {
                    float y = (2.2f + k * 1.1f) * s;
                    float w = (2.4f - k * 0.65f) * s;
                    Prim.Make(PrimitiveType.Cube, t, new Vector3(0f, y, 0f), new Vector3(w, 1.1f * s, w), g)
                        .transform.localRotation = Quaternion.Euler(0f, 45f * k, 0f);
                }
            }
            else
            {
                Color g = Random.value < 0.5f ? Mats.Hex("#4E7A2E") : Mats.Hex("#5F8A35");
                Prim.Make(PrimitiveType.Sphere, t, new Vector3(0f, 3.2f * s, 0f), new Vector3(3f, 2.6f, 3f) * s, g);
                Prim.Make(PrimitiveType.Sphere, t, new Vector3(0.7f * s, 2.7f * s, 0.4f * s), new Vector3(2f, 1.8f, 2f) * s, g);
            }
        }

        static void Camp(Transform root, Vector3 center, Color team)
        {
            Color canvas = Mats.Hex("#D8CBA8");
            for (int i = -2; i <= 2; i++)
            {
                Vector3 p = center + new Vector3(i * 7f + Random.Range(-1f, 1f), 0f, Random.Range(-2f, 2f) + Mathf.Sign(center.z) * Mathf.Abs(i) * 1.5f);
                Transform tent = new GameObject("Cadir").transform;
                tent.SetParent(root, false);
                tent.position = p;
                tent.rotation = Quaternion.Euler(0f, Random.Range(-15f, 15f), 0f);
                // Çatı: 45 derece döndürülmüş küp, yarısı yere gömülü -> üçgen çadır
                GameObject roof = Prim.Make(PrimitiveType.Cube, tent, new Vector3(0f, 0.2f, 0f), new Vector3(3f, 3f, 4f),
                    i % 2 == 0 ? canvas : team, keepCollider: true);
                roof.transform.localRotation = Quaternion.Euler(0f, 0f, 45f);
                // Direk ve sancak
                Prim.Make(PrimitiveType.Cylinder, tent, new Vector3(0f, 2.6f, 0f), new Vector3(0.08f, 1.2f, 0.08f), Mats.Hex("#5A3F27"));
                Prim.Make(PrimitiveType.Cube, tent, new Vector3(0.45f, 3.4f, 0f), new Vector3(0.8f, 0.5f, 0.03f), team);
            }

            // Kamp önünde büyük sancaklar
            for (int i = -1; i <= 1; i += 2)
            {
                Vector3 p = center + new Vector3(i * 12f, 0f, -Mathf.Sign(center.z) * 8f);
                Prim.Make(PrimitiveType.Cylinder, root, p + Vector3.up * 3f, new Vector3(0.14f, 3f, 0.14f), Mats.Hex("#4A3423"), keepCollider: true);
                Prim.Make(PrimitiveType.Cube, root, p + new Vector3(0f, 4.6f, 0f), new Vector3(1.4f, 2.4f, 0.05f), team);
            }

            // Çit
            for (int i = -6; i <= 6; i++)
            {
                Vector3 p = center + new Vector3(i * 2.5f, 0.6f, Mathf.Sign(center.z) * 6f);
                Prim.Make(PrimitiveType.Cube, root, p, new Vector3(0.15f, 1.2f, 0.15f), Mats.Hex("#6B4D2E"), keepCollider: true);
                if (i < 6)
                    Prim.Make(PrimitiveType.Cube, root, p + new Vector3(1.25f, 0.2f, 0f), new Vector3(2.5f, 0.12f, 0.08f), Mats.Hex("#7A5A36"), keepCollider: true);
            }
        }
    }
}
