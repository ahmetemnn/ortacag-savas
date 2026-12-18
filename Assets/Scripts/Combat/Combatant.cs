using System;
using System.Collections.Generic;
using UnityEngine;

namespace OrtacagSavas
{
    public enum CombatState
    {
        Idle,
        Windup,   // kılıç kaldırılıyor (bu sırada vurulursa saldırı bozulur)
        Release,  // darbe anı: bu pencerede isabet kontrol edilir
        Recover,  // darbe sonrası toparlanma
        Block,    // yönlü blok tutuluyor
        Stagger,  // darbe yedi / bloğa çarptı, kısa sersemleme
        Dead
    }

    /// <summary>
    /// Oyuncu ve yapay zekâ askerlerinin ortak dövüş bileşeni: can, takım,
    /// yönlü saldırı / blok durum makinesi ve isabet hesabı.
    /// Girdi (oyuncu dokunuşu veya yapay zekâ kararı) dışarıdan
    /// <see cref="StartAttack"/>, <see cref="ReleaseAttack"/>, <see cref="StartBlock"/>
    /// ve <see cref="StopBlock"/> ile verilir.
    /// </summary>
    public class Combatant : MonoBehaviour
    {
        public static readonly List<Combatant> All = new List<Combatant>();

        [Header("Kimlik")]
        public int team;
        public string displayName = "Asker";
        public bool isPlayer;

        [Header("İstatistikler")]
        public float maxHealth = 100f;
        public float damage = 34f;
        public float reach = 2.1f;          // kılıç menzili (metre)
        public float hitArcDegrees = 70f;   // önündeki isabet açısı
        public float windupTime = 0.45f;    // tam güç için gereken kaldırma süresi
        public float minWindup = 0.18f;     // bundan önce bırakılırsa darbe yine bu süre bekler
        public float releaseTime = 0.18f;
        public float recoverTime = 0.35f;
        public float staggerTime = 0.55f;
        public float blockedStaggerTime = 0.6f; // bloğa çarpan saldıranın sersemleme süresi

        public float Health { get; private set; }
        public CombatState State { get; private set; } = CombatState.Idle;
        public AttackDir Dir { get; private set; } = AttackDir.Overhead;
        /// <summary>Durumun başından beri geçen süre.</summary>
        public float StateTime { get; private set; }
        /// <summary>Windup ilerlemesi 0..1 (görsel ve hasar çarpanı için).</summary>
        public float WindupProgress => State == CombatState.Windup ? Mathf.Clamp01(StateTime / windupTime) : 0f;
        public bool IsAlive => State != CombatState.Dead;

        /// <summary>Hasar alınca: (saldıran, hasar).</summary>
        public event Action<Combatant, float> Damaged;
        /// <summary>Bir saldırıyı blokladığında: (saldıran).</summary>
        public event Action<Combatant> BlockedHit;
        /// <summary>Kendi saldırısı bloğa çarptığında: (savunan).</summary>
        public event Action<Combatant> AttackWasBlocked;
        /// <summary>Kendi saldırısı isabet ettiğinde: (hedef, hasar).</summary>
        public event Action<Combatant, float> LandedHit;
        public event Action<Combatant> Died;

        bool releaseQueued;
        float releasePower;
        bool hitResolved;

        void Awake()
        {
            Health = maxHealth;
        }

        void OnEnable() { All.Add(this); }
        void OnDisable() { All.Remove(this); }

        // ---------------------------------------------------------------- girdi

        public bool CanAct => State == CombatState.Idle || State == CombatState.Block;

        public void StartAttack(AttackDir dir)
        {
            if (!CanAct) return;
            Dir = dir;
            releaseQueued = false;
            SetState(CombatState.Windup);
        }

        /// <summary>Kaldırılan kılıcı bırak. Erken bırakılırsa minWindup dolunca vurur.</summary>
        public void ReleaseAttack()
        {
            if (State == CombatState.Windup) releaseQueued = true;
        }

        public void StartBlock(AttackDir dir)
        {
            if (State == CombatState.Idle || State == CombatState.Block)
            {
                Dir = dir;
                if (State != CombatState.Block) SetState(CombatState.Block);
            }
        }

        /// <summary>Blok tutarken yön değiştir.</summary>
        public void SetBlockDir(AttackDir dir)
        {
            if (State == CombatState.Block) Dir = dir;
        }

        public void StopBlock()
        {
            if (State == CombatState.Block) SetState(CombatState.Idle);
        }

        // ---------------------------------------------------------------- döngü

        void Update()
        {
            if (State == CombatState.Dead) return;
            StateTime += Time.deltaTime;

            switch (State)
            {
                case CombatState.Windup:
                    if (releaseQueued && StateTime >= minWindup)
                    {
                        releasePower = Mathf.Lerp(0.55f, 1f, Mathf.Clamp01(StateTime / windupTime));
                        hitResolved = false;
                        SetState(CombatState.Release);
                    }
                    break;

                case CombatState.Release:
                    // Darbe penceresinin ortasında isabeti çöz.
                    if (!hitResolved && StateTime >= releaseTime * 0.5f)
                    {
                        hitResolved = true;
                        ResolveHit();
                    }
                    if (State == CombatState.Release && StateTime >= releaseTime)
                        SetState(CombatState.Recover);
                    break;

                case CombatState.Recover:
                    if (StateTime >= recoverTime) SetState(CombatState.Idle);
                    break;

                case CombatState.Stagger:
                    if (StateTime >= currentStagger) SetState(CombatState.Idle);
                    break;
            }
        }

        float currentStagger;

        void SetState(CombatState s)
        {
            State = s;
            StateTime = 0f;
        }

        void ResolveHit()
        {
            Combatant target = FindTargetInArc();
            if (target == null) return;

            if (target.State == CombatState.Block && target.Dir == AttackDirUtil.CorrectBlockFor(Dir))
            {
                // Başarılı blok: saldıran sendeler.
                target.BlockedHit?.Invoke(this);
                AttackWasBlocked?.Invoke(target);
                Stagger(blockedStaggerTime);
                return;
            }

            float dmg = damage * releasePower;
            if (Dir == AttackDir.Overhead) dmg *= 1.15f;  // tepeden daha ağır
            if (Dir == AttackDir.Thrust) dmg *= 0.9f;
            target.TakeHit(this, dmg);
            LandedHit?.Invoke(target, dmg);
        }

        Combatant FindTargetInArc()
        {
            Combatant best = null;
            float bestScore = float.MaxValue;
            Vector3 origin = transform.position;
            Vector3 fwd = transform.forward;
            fwd.y = 0f;
            fwd.Normalize();
            float halfArc = hitArcDegrees * 0.5f;

            for (int i = 0; i < All.Count; i++)
            {
                Combatant c = All[i];
                if (c == this || c.team == team || !c.IsAlive) continue;
                Vector3 to = c.transform.position - origin;
                to.y = 0f;
                float dist = to.magnitude;
                // Hedefin gövde yarıçapını (~0.35 m) menzile ekle.
                if (dist > reach + 0.35f) continue;
                float angle = dist < 0.01f ? 0f : Vector3.Angle(fwd, to);
                if (angle > halfArc) continue;
                float score = dist + angle * 0.02f;
                if (score < bestScore)
                {
                    bestScore = score;
                    best = c;
                }
            }
            return best;
        }

        public void TakeHit(Combatant attacker, float dmg)
        {
            if (!IsAlive) return;
            Health -= dmg;
            Damaged?.Invoke(attacker, dmg);
            if (Health <= 0f)
            {
                Health = 0f;
                SetState(CombatState.Dead);
                Died?.Invoke(this);
                return;
            }
            // Darbe kaldırma veya bloğu bozar.
            Stagger(staggerTime);
        }

        void Stagger(float t)
        {
            currentStagger = t;
            releaseQueued = false;
            SetState(CombatState.Stagger);
        }

        /// <summary>Bu savaşçıya kılıç kaldırmış en yakın düşman (yapay zekâ ve gösterge için).</summary>
        public Combatant FindThreat(float maxDist)
        {
            Combatant best = null;
            float bestDist = maxDist;
            for (int i = 0; i < All.Count; i++)
            {
                Combatant c = All[i];
                if (c.team == team || !c.IsAlive) continue;
                if (c.State != CombatState.Windup && c.State != CombatState.Release) continue;
                float d = Vector3.Distance(c.transform.position, transform.position);
                if (d > bestDist) continue;
                // Saldıran bize bakıyor mu?
                Vector3 to = transform.position - c.transform.position;
                to.y = 0f;
                if (Vector3.Angle(c.transform.forward, to) > 50f) continue;
                bestDist = d;
                best = c;
            }
            return best;
        }
    }
}
