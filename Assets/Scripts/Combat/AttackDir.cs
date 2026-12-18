using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Saldırı ve blok yönleri. Saldırı yönü, saldıranın kendi bakış açısına göredir
    /// (Left = kılıç saldıranın solundan gelir). Bu darbe savunanın SAĞ tarafına iner,
    /// bu yüzden doğru blok yönü <see cref="AttackDirUtil.CorrectBlockFor"/> ile bulunur.
    /// </summary>
    public enum AttackDir
    {
        Overhead = 0, // tepeden
        Left = 1,     // soldan yatay
        Right = 2,    // sağdan yatay
        Thrust = 3    // dürtme
    }

    public static class AttackDirUtil
    {
        /// <summary>Saldıranın yönüne karşı savunanın seçmesi gereken blok yönü.</summary>
        public static AttackDir CorrectBlockFor(AttackDir attack)
        {
            switch (attack)
            {
                case AttackDir.Left: return AttackDir.Right;
                case AttackDir.Right: return AttackDir.Left;
                default: return attack;
            }
        }

        /// <summary>Ekran üzerindeki bir sürükleme vektörünü yöne çevirir.</summary>
        public static AttackDir FromSwipe(Vector2 v)
        {
            if (Mathf.Abs(v.x) > Mathf.Abs(v.y))
                return v.x < 0f ? AttackDir.Left : AttackDir.Right;
            return v.y > 0f ? AttackDir.Overhead : AttackDir.Thrust;
        }

        public static string Label(AttackDir d)
        {
            switch (d)
            {
                case AttackDir.Overhead: return "Tepeden";
                case AttackDir.Left: return "Sol";
                case AttackDir.Right: return "Sağ";
                default: return "Dürtme";
            }
        }
    }
}
