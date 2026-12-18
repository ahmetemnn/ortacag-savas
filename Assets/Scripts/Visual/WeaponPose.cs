using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Kılıç pozlarını animasyon dosyası olmadan, koddan hesaplar.
    /// Kılıç pivotu sağ elde durur; bıçak pivotun yerel +Y ekseni boyuncadır.
    /// Dönen pozlar karakterin (veya birinci şahıs kameranın) yerel uzayındadır.
    /// </summary>
    public static class WeaponPose
    {
        public struct Pose
        {
            public Vector3 pos;
            public Quaternion rot;
            public Pose(Vector3 p, Quaternion r) { pos = p; rot = r; }

            public static Pose Lerp(Pose a, Pose b, float t)
            {
                return new Pose(Vector3.LerpUnclamped(a.pos, b.pos, t), Quaternion.SlerpUnclamped(a.rot, b.rot, t));
            }
        }

        // Pivot (el) için temel konum: sağ omuz önü.
        static readonly Vector3 Hand = new Vector3(0.28f, 0f, 0.25f);

        static Quaternion Blade(float pitch, float yaw = 0f, float roll = 0f)
        {
            // pitch: 0 = bıçak yukarı, 90 = bıçak ileri yatay.
            return Quaternion.Euler(0f, yaw, 0f) * Quaternion.Euler(pitch, 0f, roll);
        }

        public static Pose Idle => new Pose(Hand + new Vector3(0f, -0.1f, 0f), Blade(55f, -10f));

        public static Pose WindupPose(AttackDir d)
        {
            switch (d)
            {
                case AttackDir.Overhead: return new Pose(Hand + new Vector3(-0.1f, 0.35f, -0.1f), Blade(-40f, -5f));
                case AttackDir.Left: return new Pose(new Vector3(-0.35f, 0.15f, 0.05f), Blade(80f, -110f, 0f));
                case AttackDir.Right: return new Pose(new Vector3(0.45f, 0.15f, 0.0f), Blade(80f, 110f, 0f));
                default: return new Pose(Hand + new Vector3(0f, 0f, -0.35f), Blade(90f, -5f));
            }
        }

        public static Pose ReleaseEnd(AttackDir d)
        {
            switch (d)
            {
                case AttackDir.Overhead: return new Pose(new Vector3(0.05f, -0.15f, 0.4f), Blade(125f, 0f));
                case AttackDir.Left: return new Pose(new Vector3(0.35f, 0.05f, 0.35f), Blade(85f, 70f, 0f));
                case AttackDir.Right: return new Pose(new Vector3(-0.3f, 0.05f, 0.35f), Blade(85f, -70f, 0f));
                default: return new Pose(new Vector3(0.1f, 0.05f, 0.65f), Blade(90f, -2f));
            }
        }

        /// <summary>Blok yönü savunanın bakışına göredir (Left = solumu koruyorum).</summary>
        public static Pose BlockPose(AttackDir d)
        {
            switch (d)
            {
                case AttackDir.Overhead: return new Pose(new Vector3(0.05f, 0.4f, 0.35f), Blade(0f, 0f, 90f));
                case AttackDir.Left: return new Pose(new Vector3(-0.3f, 0.05f, 0.35f), Blade(10f, 0f, 10f));
                case AttackDir.Right: return new Pose(new Vector3(0.35f, 0.05f, 0.35f), Blade(10f, 0f, -10f));
                default: return new Pose(new Vector3(0.05f, -0.15f, 0.4f), Blade(-15f, 0f, 75f));
            }
        }

        public static Pose StaggerPose => new Pose(Hand + new Vector3(0.1f, -0.25f, -0.1f), Blade(110f, 30f, 20f));
        public static Pose DeadPose => new Pose(Hand + new Vector3(0.1f, -0.6f, 0f), Blade(160f, 40f));

        /// <summary>Savaşçının o anki durumuna göre hedef pozu hesaplar.</summary>
        public static Pose For(Combatant c)
        {
            switch (c.State)
            {
                case CombatState.Windup:
                    return Pose.Lerp(Idle, WindupPose(c.Dir), Ease(Mathf.Clamp01(c.StateTime / (c.windupTime * 0.6f))));
                case CombatState.Release:
                    return Pose.Lerp(WindupPose(c.Dir), ReleaseEnd(c.Dir), Ease(Mathf.Clamp01(c.StateTime / c.releaseTime)));
                case CombatState.Recover:
                    return Pose.Lerp(ReleaseEnd(c.Dir), Idle, Ease(Mathf.Clamp01(c.StateTime / c.recoverTime)));
                case CombatState.Block:
                    return BlockPose(c.Dir);
                case CombatState.Stagger:
                    return StaggerPose;
                case CombatState.Dead:
                    return DeadPose;
                default:
                    return Idle;
            }
        }

        /// <summary>Durumlar arası yumuşak geçiş hızı (Release hızlı, diğerleri yumuşak).</summary>
        public static float Sharpness(Combatant c)
        {
            switch (c.State)
            {
                case CombatState.Release: return 60f;
                case CombatState.Block: return 25f;
                default: return 16f;
            }
        }

        static float Ease(float t) => t * t * (3f - 2f * t);
    }
}
