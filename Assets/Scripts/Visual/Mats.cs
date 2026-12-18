using System.Collections.Generic;
using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Renkli malzeme önbelleği. Temel malzeme derleme betiğinin ürettiği
    /// Resources/Mats/Base'den gelir; böylece Standard shader derlemeden çıkarılmaz.
    /// Aynı renk aynı malzemeyi paylaşır, GPU instancing açık olduğu için çizim ucuzdur.
    /// </summary>
    public static class Mats
    {
        static Material baseMat;
        static readonly Dictionary<Color32, Material> cache = new Dictionary<Color32, Material>();

        static Material Base
        {
            get
            {
                if (baseMat == null)
                {
                    baseMat = Resources.Load<Material>("Mats/Base");
                    if (baseMat == null)
                    {
                        Shader s = Shader.Find("Standard");
                        if (s == null) s = Shader.Find("Legacy Shaders/Diffuse");
                        baseMat = new Material(s);
                        baseMat.enableInstancing = true;
                    }
                }
                return baseMat;
            }
        }

        public static Material Get(Color c, float smoothness = 0.15f, float metallic = 0f)
        {
            Color32 key = c;
            // Parlak/metalik malzemeler ayrı anahtarla saklanır.
            key.a = (byte)Mathf.Clamp(Mathf.RoundToInt(smoothness * 10f) * 16 + Mathf.RoundToInt(metallic * 10f), 0, 255);
            if (cache.TryGetValue(key, out Material m) && m != null) return m;
            m = new Material(Base);
            m.color = c;
            if (m.HasProperty("_Glossiness")) m.SetFloat("_Glossiness", smoothness);
            if (m.HasProperty("_Metallic")) m.SetFloat("_Metallic", metallic);
            m.enableInstancing = true;
            cache[key] = m;
            return m;
        }

        public static Color Hex(string hex)
        {
            ColorUtility.TryParseHtmlString(hex, out Color c);
            return c;
        }
    }

    public static class Prim
    {
        /// <summary>Çarpıştırıcısız ilkel şekil üretir (görsel parça).</summary>
        public static GameObject Make(PrimitiveType type, Transform parent, Vector3 localPos, Vector3 localScale, Color color,
            float smoothness = 0.15f, float metallic = 0f, bool keepCollider = false, string name = null)
        {
            GameObject go = GameObject.CreatePrimitive(type);
            if (name != null) go.name = name;
            if (!keepCollider)
            {
                Collider col = go.GetComponent<Collider>();
                if (col != null) Object.Destroy(col);
            }
            Transform t = go.transform;
            t.SetParent(parent, false);
            t.localPosition = localPos;
            t.localScale = localScale;
            MeshRenderer r = go.GetComponent<MeshRenderer>();
            r.sharedMaterial = Mats.Get(color, smoothness, metallic);
            r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.On;
            return go;
        }
    }
}
