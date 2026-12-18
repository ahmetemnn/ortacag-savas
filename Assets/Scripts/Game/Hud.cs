using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Ekran arayüzü (IMGUI): can çubuğu, ordu sayıları, gelen saldırı göstergesi,
    /// joystick ve düğmeler, geri sayım ve savaş sonu ekranı.
    /// </summary>
    public class Hud : MonoBehaviour
    {
        Texture2D circle, white;
        GUIStyle label, big, button, small;
        float fpsSmoothed = 60f;

        void Start()
        {
            white = Texture2D.whiteTexture;
            circle = MakeCircle(128);
        }

        static Texture2D MakeCircle(int size)
        {
            Texture2D t = new Texture2D(size, size, TextureFormat.RGBA32, false);
            float r = size * 0.5f;
            for (int y = 0; y < size; y++)
                for (int x = 0; x < size; x++)
                {
                    float d = Vector2.Distance(new Vector2(x + 0.5f, y + 0.5f), new Vector2(r, r));
                    float a = Mathf.Clamp01(r - d);
                    t.SetPixel(x, y, new Color(1f, 1f, 1f, a));
                }
            t.Apply();
            t.wrapMode = TextureWrapMode.Clamp;
            return t;
        }

        void EnsureStyles()
        {
            float u = MobileInput.I != null ? MobileInput.I.Unit : 100f;
            if (label != null && Mathf.Approximately(label.fontSize, Mathf.RoundToInt(u * 0.22f))) return;
            label = new GUIStyle(GUI.skin.label) { fontSize = Mathf.RoundToInt(u * 0.22f), fontStyle = FontStyle.Bold };
            label.normal.textColor = Color.white;
            small = new GUIStyle(label) { fontSize = Mathf.RoundToInt(u * 0.16f), fontStyle = FontStyle.Normal };
            big = new GUIStyle(label) { fontSize = Mathf.RoundToInt(u * 0.6f), alignment = TextAnchor.MiddleCenter };
            button = new GUIStyle(GUI.skin.button) { fontSize = Mathf.RoundToInt(u * 0.26f), fontStyle = FontStyle.Bold };
        }

        void Update()
        {
            if (Time.unscaledDeltaTime > 0f)
                fpsSmoothed = Mathf.Lerp(fpsSmoothed, 1f / Time.unscaledDeltaTime, 0.05f);
        }

        // Ekran (y yukarı) dikdörtgenini GUI (y aşağı) dikdörtgenine çevir.
        static Rect ToGui(Rect r) => new Rect(r.x, Screen.height - r.y - r.height, r.width, r.height);
        static Vector2 ToGui(Vector2 p) => new Vector2(p.x, Screen.height - p.y);

        void OnGUI()
        {
            BattleManager bm = BattleManager.I;
            MobileInput inp = MobileInput.I;
            if (bm == null || inp == null || bm.Player == null) return;
            EnsureStyles();
            float u = inp.Unit;
            Combatant pc = bm.Player.Combatant;

            // --- Can çubuğu (sol üst)
            Rect hpBg = new Rect(u * 0.3f, u * 0.3f, u * 3f, u * 0.28f);
            DrawRect(hpBg, new Color(0f, 0f, 0f, 0.55f));
            float hp = pc.Health / pc.maxHealth;
            DrawRect(new Rect(hpBg.x + 3, hpBg.y + 3, (hpBg.width - 6) * hp, hpBg.height - 6),
                Color.Lerp(new Color(0.8f, 0.1f, 0.1f), new Color(0.2f, 0.75f, 0.25f), hp));
            GUI.Label(new Rect(hpBg.x, hpBg.yMax + 2, u * 4f, u * 0.4f), "Can " + Mathf.CeilToInt(pc.Health), small);

            // --- Ordu sayıları (üst orta)
            string counts = "<color=#6EA0FF>Müttefik " + bm.AlliesAlive + "</color>   -   <color=#FF6E6E>Düşman " + bm.EnemiesAlive + "</color>";
            GUIStyle rich = new GUIStyle(label) { richText = true, alignment = TextAnchor.UpperCenter };
            GUI.Label(new Rect(0, u * 0.25f, Screen.width, u * 0.5f), counts, rich);
            GUI.Label(new Rect(Screen.width - u * 2.2f, u * 0.25f, u * 2f, u * 0.4f), "Leş: " + bm.Kills + "   " + Mathf.RoundToInt(fpsSmoothed) + " fps", small);

            // --- Nişangâh
            Vector2 c = new Vector2(Screen.width * 0.5f, Screen.height * 0.5f);
            DrawCircle(c, u * 0.035f, new Color(1f, 1f, 1f, 0.7f));

            // --- Gelen saldırı göstergesi: hangi yöne blok yapman gerektiğini gösterir
            if (pc.IsAlive && bm.IsFighting)
            {
                Combatant threat = pc.FindThreat(pc.reach + 1.5f);
                if (threat != null)
                {
                    AttackDir need = AttackDirUtil.CorrectBlockFor(threat.Dir);
                    float pulse = 0.6f + 0.4f * Mathf.Sin(Time.time * 18f);
                    Color col = new Color(1f, 0.25f, 0.15f, pulse);
                    Vector2 off = DirOffset(need) * u * 1.3f;
                    DrawCircle(c + off, u * 0.22f, col);
                    GUI.Label(new Rect(c.x + off.x - u, c.y + off.y + u * 0.22f, u * 2f, u * 0.4f),
                        "BLOK: " + AttackDirUtil.Label(need), new GUIStyle(small) { alignment = TextAnchor.UpperCenter });
                }

                // Kendi saldırımızın yönü ve gücü
                if (pc.State == CombatState.Windup)
                {
                    Vector2 off = DirOffset(pc.Dir) * u * 0.8f;
                    DrawCircle(c + off, u * (0.08f + 0.1f * pc.WindupProgress), new Color(1f, 0.9f, 0.4f, 0.9f));
                }
                if (pc.State == CombatState.Block)
                {
                    Vector2 off = DirOffset(pc.Dir) * u * 0.8f;
                    DrawRect(new Rect(c.x + off.x - u * 0.12f, c.y + off.y - u * 0.12f, u * 0.24f, u * 0.24f), new Color(0.5f, 0.8f, 1f, 0.85f));
                }
            }

            DrawControls(inp, u, pc);

            // --- Geri sayım
            if (bm.CurrentPhase == BattleManager.Phase.Countdown)
            {
                int n = Mathf.CeilToInt(3f - bm.PhaseTime);
                GUI.Label(new Rect(0, Screen.height * 0.3f, Screen.width, u), n > 0 ? n.ToString() : "SAVAŞ!", big);
                GUI.Label(new Rect(0, Screen.height * 0.3f + u, Screen.width, u * 0.5f),
                    "Saldırı düğmesinde parmağını kaydırarak yön seç · Kırmızı işaret yönüne blok yap",
                    new GUIStyle(small) { alignment = TextAnchor.UpperCenter });
            }

            // --- Savaş sonu
            if (bm.IsOver)
            {
                DrawRect(new Rect(0, 0, Screen.width, Screen.height), new Color(0f, 0f, 0f, 0.45f));
                GUI.Label(new Rect(0, Screen.height * 0.25f, Screen.width, u), bm.PlayerWon ? "ZAFER!" : "YENİLGİ", big);
                GUI.Label(new Rect(0, Screen.height * 0.25f + u, Screen.width, u * 0.5f),
                    "Öldürdüğün düşman: " + bm.Kills, new GUIStyle(label) { alignment = TextAnchor.UpperCenter });
                Rect b = new Rect(Screen.width * 0.5f - u * 1.5f, Screen.height * 0.6f, u * 3f, u * 0.8f);
                if (GUI.Button(b, "Yeniden Savaş", button)) bm.Restart();
            }
        }

        void DrawControls(MobileInput inp, float u, Combatant pc)
        {
            if (!Application.isMobilePlatform && Input.touchCount == 0)
            {
                GUI.Label(new Rect(u * 0.3f, Screen.height - u * 0.5f, Screen.width, u * 0.4f),
                    "WASD yürü · fare bak · sol tık saldırı, sağ tık blok (yön = fare hareketi) · Esc imleç", small);
                return;
            }

            // Joystick
            if (inp.JoyActive)
            {
                Vector2 jc = ToGui(inp.JoyCenter);
                DrawCircle(jc, inp.JoyRadius, new Color(1f, 1f, 1f, 0.15f));
                DrawCircle(ToGui(inp.JoyKnob), u * 0.35f, new Color(1f, 1f, 1f, 0.45f));
            }
            else
            {
                DrawCircle(new Vector2(u * 1.6f, Screen.height - u * 1.6f), inp.JoyRadius, new Color(1f, 1f, 1f, 0.07f));
            }

            // Saldırı düğmesi
            Rect ar = ToGui(inp.AttackRect);
            bool attacking = pc.State == CombatState.Windup;
            DrawCircle(ar.center, ar.width * 0.5f, attacking ? new Color(1f, 0.75f, 0.3f, 0.55f) : new Color(1f, 1f, 1f, 0.22f));
            GUI.Label(ar, "SALDIR", new GUIStyle(label) { alignment = TextAnchor.MiddleCenter });
            DrawDirTicks(ar.center, ar.width * 0.42f, u);

            // Blok düğmesi
            Rect br = ToGui(inp.BlockRect);
            bool blocking = pc.State == CombatState.Block;
            DrawCircle(br.center, br.width * 0.5f, blocking ? new Color(0.5f, 0.8f, 1f, 0.55f) : new Color(1f, 1f, 1f, 0.22f));
            GUI.Label(br, "BLOK", new GUIStyle(label) { alignment = TextAnchor.MiddleCenter });
            DrawDirTicks(br.center, br.width * 0.42f, u);
        }

        void DrawDirTicks(Vector2 center, float r, float u)
        {
            for (int i = 0; i < 4; i++)
                DrawCircle(center + DirOffset((AttackDir)i) * r, u * 0.045f, new Color(1f, 1f, 1f, 0.5f));
        }

        /// <summary>Yönün GUI uzayındaki birim kayması (y aşağı).</summary>
        static Vector2 DirOffset(AttackDir d)
        {
            switch (d)
            {
                case AttackDir.Overhead: return new Vector2(0f, -1f);
                case AttackDir.Left: return new Vector2(-1f, 0f);
                case AttackDir.Right: return new Vector2(1f, 0f);
                default: return new Vector2(0f, 1f);
            }
        }

        void DrawRect(Rect r, Color c)
        {
            Color old = GUI.color;
            GUI.color = c;
            GUI.DrawTexture(r, white);
            GUI.color = old;
        }

        void DrawCircle(Vector2 center, float radius, Color c)
        {
            Color old = GUI.color;
            GUI.color = c;
            GUI.DrawTexture(new Rect(center.x - radius, center.y - radius, radius * 2f, radius * 2f), circle);
            GUI.color = old;
        }
    }
}
