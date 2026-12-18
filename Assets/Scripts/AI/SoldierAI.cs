using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Basit dövüş yapay zekâsı: en yakın düşmanı seçer, yaklaşır, mesafeyi korur,
    /// rastgele yönlerden saldırır ve gelen saldırıları belli bir olasılıkla doğru
    /// yöne bloklar. Zorluk <see cref="blockSkill"/> ve <see cref="reactionTime"/> ile ayarlanır.
    /// </summary>
    [RequireComponent(typeof(CharacterController))]
    public class SoldierAI : MonoBehaviour
    {
        public float moveSpeed = 3.6f;
        public float turnSpeed = 300f;
        [Range(0f, 1f)] public float blockSkill = 0.45f;
        public float reactionTime = 0.28f;
        public float aggression = 1f;

        Combatant self;
        CharacterController cc;
        Combatant target;
        float retargetTimer;
        float attackCooldown;
        float holdTime;
        float verticalVel;
        float strafeSign = 1f;
        float strafeTimer;

        // Gelen saldırıya tepki
        Combatant threat;
        bool threatDecided;
        bool willBlock;
        float threatSeen;

        public static SoldierAI Create(Vector3 pos, Quaternion rot, int team, Color teamColor, string name, float skill)
        {
            GameObject go = new GameObject(name);
            go.transform.SetPositionAndRotation(pos, rot);
            CharacterController cc = go.AddComponent<CharacterController>();
            cc.height = 1.8f;
            cc.radius = 0.35f;
            cc.center = new Vector3(0f, 0.9f, 0f);

            Combatant c = go.AddComponent<Combatant>();
            c.team = team;
            c.displayName = name;
            // Küçük kişisel farklar
            c.windupTime *= Random.Range(0.9f, 1.15f);
            c.damage *= Random.Range(0.9f, 1.1f);

            SoldierBody.Build(go, c, teamColor);
            SoldierAI ai = go.AddComponent<SoldierAI>();
            ai.blockSkill = skill;
            ai.reactionTime = Mathf.Lerp(0.4f, 0.2f, skill);
            ai.moveSpeed *= Random.Range(0.9f, 1.1f);
            return ai;
        }

        void Awake()
        {
            self = GetComponent<Combatant>();
            cc = GetComponent<CharacterController>();
            attackCooldown = Random.Range(0.5f, 1.5f);
            self.Died += _ => { cc.enabled = false; enabled = false; };
        }

        void Update()
        {
            if (!self.IsAlive) return;
            if (BattleManager.I != null && !BattleManager.I.IsFighting)
            {
                ApplyGravityOnly();
                return;
            }

            retargetTimer -= Time.deltaTime;
            if (target == null || !target.IsAlive || retargetTimer <= 0f)
            {
                target = FindTarget();
                retargetTimer = Random.Range(0.6f, 1.2f);
            }

            Vector3 move = Vector3.zero;
            if (target != null)
            {
                Vector3 to = target.transform.position - transform.position;
                to.y = 0f;
                float dist = to.magnitude;
                Vector3 dirToTarget = dist > 0.01f ? to / dist : transform.forward;

                // Hedefe dön
                Quaternion want = Quaternion.LookRotation(dirToTarget, Vector3.up);
                float turn = turnSpeed * (self.State == CombatState.Release ? 0.25f : 1f);
                transform.rotation = Quaternion.RotateTowards(transform.rotation, want, turn * Time.deltaTime);

                float ideal = self.reach * 0.8f;
                if (dist > ideal + 0.3f) move += dirToTarget;
                else if (dist < ideal - 0.5f) move -= dirToTarget * 0.6f;
                else
                {
                    // Menzildeyken yana kay
                    strafeTimer -= Time.deltaTime;
                    if (strafeTimer <= 0f) { strafeSign = Random.value < 0.5f ? -1f : 1f; strafeTimer = Random.Range(0.8f, 2f); }
                    move += Vector3.Cross(Vector3.up, dirToTarget) * strafeSign * 0.35f;
                }

                HandleDefense();
                HandleOffense(dist);
            }

            move += Separation();
            move = Vector3.ClampMagnitude(move, 1f);
            float speed = moveSpeed * (self.State == CombatState.Idle ? 1f : 0.5f);
            if (self.State == CombatState.Stagger) speed *= 0.3f;
            Vector3 v = move * speed;
            if (cc.isGrounded) verticalVel = -1f; else verticalVel -= 20f * Time.deltaTime;
            v.y = verticalVel;
            cc.Move(v * Time.deltaTime);
        }

        void ApplyGravityOnly()
        {
            if (cc.isGrounded) verticalVel = -1f; else verticalVel -= 20f * Time.deltaTime;
            cc.Move(new Vector3(0f, verticalVel, 0f) * Time.deltaTime);
        }

        void HandleDefense()
        {
            Combatant t = self.FindThreat(self.reach + 1.2f);
            if (t != threat || (t != null && t.State == CombatState.Windup && t.StateTime < 0.05f))
            {
                threat = t;
                threatDecided = false;
                threatSeen = 0f;
            }

            if (threat == null)
            {
                if (self.State == CombatState.Block && Random.value < 0.08f) self.StopBlock();
                return;
            }

            threatSeen += Time.deltaTime;
            if (!threatDecided && threatSeen >= reactionTime)
            {
                threatDecided = true;
                willBlock = Random.value < blockSkill;
                // Yanlış yöne blok da insan gibi hata yapmanın bir yolu
                if (self.State == CombatState.Windup && willBlock && Random.value < 0.5f) willBlock = false;
                if (willBlock)
                {
                    AttackDir correct = AttackDirUtil.CorrectBlockFor(threat.Dir);
                    AttackDir chosen = Random.value < 0.85f ? correct : (AttackDir)Random.Range(0, 4);
                    self.StartBlock(chosen);
                }
            }
        }

        void HandleOffense(float dist)
        {
            if (self.State == CombatState.Windup)
            {
                holdTime -= Time.deltaTime;
                if (holdTime <= 0f) self.ReleaseAttack();
                return;
            }

            // Tehdit geçtiyse bloğu bırak
            if (self.State == CombatState.Block && (threat == null || threat.State == CombatState.Recover || threat.State == CombatState.Stagger))
            {
                self.StopBlock();
                attackCooldown = Mathf.Min(attackCooldown, Random.Range(0.05f, 0.3f)); // karşı saldırı fırsatı
            }

            attackCooldown -= Time.deltaTime * aggression;
            if (attackCooldown > 0f || self.State != CombatState.Idle) return;
            if (dist > self.reach + 0.6f) return;

            self.StartAttack((AttackDir)Random.Range(0, 4));
            holdTime = Random.Range(0.25f, 0.6f);
            attackCooldown = Random.Range(0.9f, 2.2f);
        }

        Combatant FindTarget()
        {
            Combatant best = null;
            float bestScore = float.MaxValue;
            for (int i = 0; i < Combatant.All.Count; i++)
            {
                Combatant c = Combatant.All[i];
                if (c.team == self.team || !c.IsAlive) continue;
                float d = Vector3.Distance(c.transform.position, transform.position);
                // Kalabalık hedeflerden kaçınmak için hafif rastgelelik
                float score = d + Random.Range(0f, 2f);
                if (score < bestScore) { bestScore = score; best = c; }
            }
            return best;
        }

        Vector3 Separation()
        {
            Vector3 push = Vector3.zero;
            for (int i = 0; i < Combatant.All.Count; i++)
            {
                Combatant c = Combatant.All[i];
                if (c == self || !c.IsAlive) continue;
                Vector3 d = transform.position - c.transform.position;
                d.y = 0f;
                float m = d.magnitude;
                if (m < 1.1f && m > 0.001f) push += d / m * (1.1f - m) * 1.5f;
            }
            return push;
        }
    }
}
