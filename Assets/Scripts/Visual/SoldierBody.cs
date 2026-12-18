using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>Kılıç pivotunu savaşçının durumuna göre yumuşakça pozlar.</summary>
    public class WeaponAnimator : MonoBehaviour
    {
        public Combatant combatant;
        public Transform pivot;
        /// <summary>Pozlara eklenen sabit kaydırma (ör. omuz yüksekliği).</summary>
        public Vector3 baseOffset;

        void LateUpdate()
        {
            if (combatant == null || pivot == null) return;
            WeaponPose.Pose target = WeaponPose.For(combatant);
            float k = 1f - Mathf.Exp(-WeaponPose.Sharpness(combatant) * Time.deltaTime);
            pivot.localPosition = Vector3.Lerp(pivot.localPosition, target.pos + baseOffset, k);
            pivot.localRotation = Quaternion.Slerp(pivot.localRotation, target.rot, k);
        }

        public static Transform BuildSword(Transform parent, Color hilt)
        {
            Transform pivot = new GameObject("KilicPivot").transform;
            pivot.SetParent(parent, false);
            Color steel = Mats.Hex("#C9CED6");
            Prim.Make(PrimitiveType.Cube, pivot, new Vector3(0f, 0.52f, 0f), new Vector3(0.05f, 0.9f, 0.012f), steel, 0.85f, 0.9f, name: "Bicak");
            Prim.Make(PrimitiveType.Cube, pivot, new Vector3(0f, 0.06f, 0f), new Vector3(0.22f, 0.035f, 0.04f), Mats.Hex("#8A6D3B"), 0.5f, 0.6f, name: "Balcak");
            Prim.Make(PrimitiveType.Cube, pivot, new Vector3(0f, -0.04f, 0f), new Vector3(0.035f, 0.16f, 0.035f), hilt, name: "Kabza");
            return pivot;
        }
    }

    /// <summary>
    /// İlkel şekillerden asker gövdesi kurar, yürüme sallanması, darbe titremesi
    /// ve ölüm düşüşünü yönetir.
    /// </summary>
    public class SoldierBody : MonoBehaviour
    {
        public Combatant combatant;
        Transform visualRoot;
        Transform torso;
        Vector3 lastPos;
        float walkPhase;
        float hitShake;
        float deathT = -1f;

        public static SoldierBody Build(GameObject root, Combatant c, Color teamColor)
        {
            SoldierBody b = root.AddComponent<SoldierBody>();
            b.combatant = c;

            Transform vis = new GameObject("Gorsel").transform;
            vis.SetParent(root.transform, false);
            b.visualRoot = vis;

            Color skin = Mats.Hex("#D9A066");
            Color leather = Mats.Hex("#4A3423");
            Color mail = Mats.Hex("#7C8490");

            // Bacaklar
            Prim.Make(PrimitiveType.Cube, vis, new Vector3(-0.13f, 0.45f, 0f), new Vector3(0.17f, 0.9f, 0.2f), leather);
            Prim.Make(PrimitiveType.Cube, vis, new Vector3(0.13f, 0.45f, 0f), new Vector3(0.17f, 0.9f, 0.2f), leather);

            // Gövde: zırh + takım renkli tabar
            Transform torso = new GameObject("Govde").transform;
            torso.SetParent(vis, false);
            torso.localPosition = new Vector3(0f, 0.9f, 0f);
            b.torso = torso;
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(0f, 0.33f, 0f), new Vector3(0.5f, 0.65f, 0.28f), mail, 0.5f, 0.6f);
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(0f, 0.28f, 0.005f), new Vector3(0.52f, 0.62f, 0.27f), teamColor);
            // Kollar
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(-0.33f, 0.3f, 0.05f), new Vector3(0.14f, 0.55f, 0.16f), mail, 0.5f, 0.6f);
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(0.33f, 0.3f, 0.12f), new Vector3(0.14f, 0.5f, 0.16f), mail, 0.5f, 0.6f);
            // Baş + miğfer
            Prim.Make(PrimitiveType.Sphere, torso, new Vector3(0f, 0.8f, 0f), new Vector3(0.26f, 0.3f, 0.26f), skin);
            Prim.Make(PrimitiveType.Sphere, torso, new Vector3(0f, 0.87f, -0.01f), new Vector3(0.29f, 0.24f, 0.29f), mail, 0.7f, 0.8f);
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(0f, 0.8f, 0.13f), new Vector3(0.03f, 0.14f, 0.03f), mail, 0.7f, 0.8f); // burunluk
            // Miğfer tepeliği takım renginde
            Prim.Make(PrimitiveType.Cube, torso, new Vector3(0f, 1.0f, -0.02f), new Vector3(0.04f, 0.08f, 0.26f), teamColor);

            // Kılıç: göğüs hizasındaki el pivotu
            Transform sword = WeaponAnimator.BuildSword(torso, leather);
            WeaponAnimator wa = root.AddComponent<WeaponAnimator>();
            wa.combatant = c;
            wa.pivot = sword;
            wa.baseOffset = new Vector3(0f, 0.38f, 0f);

            c.Damaged += (a, d) => b.hitShake = 1f;
            c.BlockedHit += a => b.hitShake = 0.4f;
            c.Died += _ => b.deathT = 0f;
            b.lastPos = root.transform.position;
            return b;
        }

        void LateUpdate()
        {
            if (visualRoot == null) return;

            if (deathT >= 0f)
            {
                deathT += Time.deltaTime;
                float t = Mathf.Clamp01(deathT / 0.7f);
                visualRoot.localRotation = Quaternion.Euler(-85f * t * t, 0f, 0f);
                visualRoot.localPosition = new Vector3(0f, 0.12f * t, 0f);
                return;
            }

            Vector3 p = transform.position;
            Vector3 delta = p - lastPos;
            delta.y = 0f;
            lastPos = p;
            float speed = Time.deltaTime > 0f ? delta.magnitude / Time.deltaTime : 0f;
            walkPhase += speed * Time.deltaTime * 3.2f;
            float bob = Mathf.Abs(Mathf.Sin(walkPhase)) * Mathf.Min(speed, 4f) * 0.012f;

            hitShake = Mathf.MoveTowards(hitShake, 0f, Time.deltaTime * 4f);
            float shake = hitShake * Mathf.Sin(Time.time * 60f) * 6f;

            visualRoot.localPosition = new Vector3(0f, bob, 0f);
            // Saldırırken gövde hafifçe döner, darbe yiyince geri sallanır.
            float twist = 0f;
            if (combatant.State == CombatState.Windup)
            {
                if (combatant.Dir == AttackDir.Left) twist = -20f;
                else if (combatant.Dir == AttackDir.Right) twist = 20f;
            }
            else if (combatant.State == CombatState.Release)
            {
                if (combatant.Dir == AttackDir.Left) twist = 20f;
                else if (combatant.Dir == AttackDir.Right) twist = -20f;
            }
            Quaternion targetTorso = Quaternion.Euler(-shake - hitShake * 8f, twist, 0f);
            torso.localRotation = Quaternion.Slerp(torso.localRotation, targetTorso, 1f - Mathf.Exp(-12f * Time.deltaTime));
        }
    }
}
