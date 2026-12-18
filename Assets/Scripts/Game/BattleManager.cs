using System.Collections.Generic;
using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Bir meydan savaşını yönetir: iki orduyu dizer, geri sayım, kazanma/kaybetme
    /// ve yeniden başlatma.
    /// </summary>
    public class BattleManager : MonoBehaviour
    {
        public enum Phase { Countdown, Fighting, Over }

        public static BattleManager I { get; private set; }

        public static readonly Color AllyColor = new Color(0.16f, 0.32f, 0.72f);
        public static readonly Color EnemyColor = new Color(0.72f, 0.14f, 0.12f);

        public int alliesPerSide = 9;  // oyuncu hariç
        public int enemies = 10;
        public float enemySkill = 0.45f;
        public float allySkill = 0.4f;

        public Phase CurrentPhase { get; private set; }
        public float PhaseTime { get; private set; }
        public bool IsFighting => CurrentPhase == Phase.Fighting;
        public bool IsOver => CurrentPhase == Phase.Over;
        public bool PlayerWon { get; private set; }
        public int Kills { get; private set; }

        public PlayerController Player { get; private set; }
        public int AlliesAlive { get; private set; }
        public int EnemiesAlive { get; private set; }

        Transform battleRoot;

        void Awake() { I = this; }

        public void StartBattle()
        {
            if (battleRoot != null)
            {
                // Önce kapat: OnDisable hemen çalışır ve eski savaşçılar listeden çıkar.
                battleRoot.gameObject.SetActive(false);
                Destroy(battleRoot.gameObject);
            }
            battleRoot = new GameObject("Savas").transform;
            Kills = 0;

            // Oyuncu ve müttefikler güneyde (z < 0), düşman kuzeyde.
            Quaternion faceNorth = Quaternion.identity;
            Quaternion faceSouth = Quaternion.Euler(0f, 180f, 0f);

            Player = PlayerController.Create(new Vector3(0f, 0.1f, -14f), faceNorth, 0);
            Player.transform.SetParent(battleRoot, true);
            Player.Combatant.LandedHit += (t, d) => { if (!t.IsAlive) Kills++; };

            SpawnLine(0, alliesPerSide, -14f, faceNorth, AllyColor, "Müttefik", allySkill, skipCenter: true);
            SpawnLine(1, enemies, 14f, faceSouth, EnemyColor, "Düşman", enemySkill, skipCenter: false);

            CountAlive();
            CurrentPhase = Phase.Countdown;
            PhaseTime = 0f;
        }

        void SpawnLine(int team, int count, float z, Quaternion rot, Color color, string baseName, float skill, bool skipCenter)
        {
            float spacing = 2.2f;
            int slot = 0;
            for (int i = 0; i < count; i++)
            {
                // Merkezden dışa doğru sıra: 0, +1, -1, +2, -2...
                int s = slot++;
                if (skipCenter && s == 0) s = slot++;
                int offset = (s + 1) / 2 * (s % 2 == 0 ? -1 : 1);
                float x = offset * spacing;
                float rowZ = z + (Mathf.Abs(offset) > 5 ? Mathf.Sign(z) * 2.2f : 0f);
                Vector3 p = new Vector3(x + Random.Range(-0.3f, 0.3f), 0.1f, rowZ + Random.Range(-0.4f, 0.4f));
                SoldierAI ai = SoldierAI.Create(p, rot, team, color, baseName + " " + (i + 1), skill);
                ai.transform.SetParent(battleRoot, true);
            }
        }

        void CountAlive()
        {
            int a = 0, e = 0;
            List<Combatant> all = Combatant.All;
            for (int i = 0; i < all.Count; i++)
            {
                if (!all[i].IsAlive) continue;
                if (all[i].team == 0) a++; else e++;
            }
            AlliesAlive = a;
            EnemiesAlive = e;
        }

        void Update()
        {
            PhaseTime += Time.deltaTime;
            switch (CurrentPhase)
            {
                case Phase.Countdown:
                    if (PhaseTime >= 3f) { CurrentPhase = Phase.Fighting; PhaseTime = 0f; }
                    break;
                case Phase.Fighting:
                    CountAlive();
                    if (EnemiesAlive == 0 || !Player.Combatant.IsAlive || AlliesAlive == 0)
                    {
                        // Oyuncu ölse bile ordusu kazanabilir; ölünce kısa süre izleyip bitir.
                        if (EnemiesAlive == 0) End(true);
                        else if (AlliesAlive == 0) End(false);
                        else if (!Player.Combatant.IsAlive && PlayerDeadTime() > 2.5f) End(false);
                    }
                    break;
            }
        }

        float playerDeadAt = -1f;
        float PlayerDeadTime()
        {
            if (playerDeadAt < 0f) playerDeadAt = Time.time;
            return Time.time - playerDeadAt;
        }

        void End(bool won)
        {
            PlayerWon = won;
            CurrentPhase = Phase.Over;
            PhaseTime = 0f;
            playerDeadAt = -1f;
        }

        public void Restart()
        {
            playerDeadAt = -1f;
            StartBattle();
        }
    }
}
