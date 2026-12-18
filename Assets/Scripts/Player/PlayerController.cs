using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Birinci şahıs oyuncu: yürüme, bakış, yönlü saldırı ve blok.
    /// Kılıç, kameraya bağlı ayrı bir "el modeli" olarak çizilir.
    /// </summary>
    [RequireComponent(typeof(CharacterController))]
    public class PlayerController : MonoBehaviour
    {
        public float walkSpeed = 4.2f;
        public float combatSpeedFactor = 0.55f;
        public float eyeHeight = 1.62f;
        public float aimAssistDegPerSec = 40f;

        public Combatant Combatant { get; private set; }
        public Camera Cam { get; private set; }
        public AttackDir LastAttackDir { get; private set; } = AttackDir.Right;

        CharacterController cc;
        Transform camT;
        float pitch;
        float verticalVel;
        bool pendingAttack;
        float pendingTime;
        float shake;
        float deathT = -1f;

        public static PlayerController Create(Vector3 pos, Quaternion rot, int team)
        {
            GameObject go = new GameObject("Oyuncu");
            go.transform.SetPositionAndRotation(pos, rot);
            CharacterController cc = go.AddComponent<CharacterController>();
            cc.height = 1.8f;
            cc.radius = 0.35f;
            cc.center = new Vector3(0f, 0.9f, 0f);

            Combatant c = go.AddComponent<Combatant>();
            c.team = team;
            c.isPlayer = true;
            c.displayName = "Sen";
            c.maxHealth = 120f;
            c.damage = 40f;

            PlayerController pc = go.AddComponent<PlayerController>();
            return pc;
        }

        void Awake()
        {
            cc = GetComponent<CharacterController>();
            Combatant = GetComponent<Combatant>();

            GameObject camGo = new GameObject("Kamera");
            camT = camGo.transform;
            camT.SetParent(transform, false);
            camT.localPosition = new Vector3(0f, eyeHeight, 0f);
            Cam = camGo.AddComponent<Camera>();
            Cam.nearClipPlane = 0.05f;
            Cam.farClipPlane = 260f;
            Cam.fieldOfView = 70f;
            camGo.AddComponent<AudioListener>();
            camGo.tag = "MainCamera";

            // Birinci şahıs kılıç
            Transform sword = WeaponAnimator.BuildSword(camT, Mats.Hex("#3B2A1C"));
            foreach (MeshRenderer r in sword.GetComponentsInChildren<MeshRenderer>())
                r.shadowCastingMode = UnityEngine.Rendering.ShadowCastingMode.Off;
            WeaponAnimator wa = gameObject.AddComponent<WeaponAnimator>();
            wa.combatant = Combatant;
            wa.pivot = sword;
            wa.baseOffset = new Vector3(0.02f, -0.36f, 0.08f);

            Combatant.Damaged += (a, d) => shake = Mathf.Max(shake, 0.6f);
            Combatant.BlockedHit += a => shake = Mathf.Max(shake, 0.25f);
            Combatant.AttackWasBlocked += a => shake = Mathf.Max(shake, 0.35f);
            Combatant.Died += _ => deathT = 0f;
        }

        void Update()
        {
            MobileInput inp = MobileInput.I;
            if (inp == null) return;

            if (deathT >= 0f)
            {
                deathT += Time.deltaTime;
                float t = Mathf.Clamp01(deathT / 1.2f);
                camT.localPosition = new Vector3(0f, Mathf.Lerp(eyeHeight, 0.3f, t * t), 0f);
                camT.localRotation = Quaternion.Euler(pitch, 0f, Mathf.Lerp(0f, 70f, t));
                return;
            }

            if (BattleManager.I != null && BattleManager.I.IsOver) return;

            // --- Bakış
            float yaw = inp.Look.x;
            pitch = Mathf.Clamp(pitch - inp.Look.y, -70f, 75f);
            yaw += AimAssist();
            transform.Rotate(0f, yaw, 0f, Space.World);

            // --- Yürüme
            bool busy = Combatant.State != CombatState.Idle;
            float speed = walkSpeed * (busy ? combatSpeedFactor : 1f);
            if (Combatant.State == CombatState.Stagger) speed *= 0.4f;
            Vector3 move = transform.right * inp.Move.x + transform.forward * inp.Move.y;
            move *= speed;
            if (cc.isGrounded) verticalVel = -1f; else verticalVel -= 20f * Time.deltaTime;
            move.y = verticalVel;
            cc.Move(move * Time.deltaTime);

            // --- Saldırı
            if (inp.AttackDown)
            {
                pendingAttack = true;
                pendingTime = 0f;
            }
            if (pendingAttack)
            {
                pendingTime += Time.deltaTime;
                bool dragged = inp.AttackDrag.magnitude >= inp.DragThreshold;
                // Yön seçmek için kısa bir süre tanı; sürüklenmezse son yönü kullan.
                if (dragged || pendingTime > 0.12f || inp.AttackUp)
                {
                    AttackDir dir = dragged ? AttackDirUtil.FromSwipe(inp.AttackDrag) : LastAttackDir;
                    if (Combatant.CanAct)
                    {
                        Combatant.StopBlock();
                        Combatant.StartAttack(dir);
                        LastAttackDir = dir;
                        pendingAttack = false;
                        if (!inp.AttackHeld) Combatant.ReleaseAttack();
                    }
                    else if (inp.AttackUp)
                    {
                        pendingAttack = false; // meşgulken bırakıldı, iptal
                    }
                }
            }
            if (inp.AttackUp) Combatant.ReleaseAttack();

            // --- Blok
            if (inp.BlockHeld && !inp.AttackHeld)
            {
                AttackDir bdir = inp.BlockDrag.magnitude >= inp.DragThreshold
                    ? AttackDirUtil.FromSwipe(inp.BlockDrag)
                    : AttackDir.Overhead;
                if (Combatant.State == CombatState.Block) Combatant.SetBlockDir(bdir);
                else Combatant.StartBlock(bdir);
            }
            else if (Combatant.State == CombatState.Block)
            {
                Combatant.StopBlock();
            }

            // --- Kamera sarsıntısı
            shake = Mathf.MoveTowards(shake, 0f, Time.deltaTime * 2.5f);
            float s = shake * shake;
            camT.localRotation = Quaternion.Euler(
                pitch + Mathf.Sin(Time.time * 47f) * s * 3f,
                Mathf.Sin(Time.time * 39f) * s * 3f,
                Mathf.Sin(Time.time * 31f) * s * 2f);
        }

        /// <summary>Mobilde dövüşü kolaylaştırmak için yakın düşmana hafif dönme.</summary>
        float AimAssist()
        {
            Combatant best = null;
            float bestAngle = 25f;
            for (int i = 0; i < Combatant.All.Count; i++)
            {
                Combatant c = Combatant.All[i];
                if (c.team == Combatant.team || !c.IsAlive) continue;
                Vector3 to = c.transform.position - transform.position;
                to.y = 0f;
                if (to.magnitude > 3.5f) continue;
                float a = Vector3.Angle(transform.forward, to);
                if (a < bestAngle) { bestAngle = a; best = c; }
            }
            if (best == null) return 0f;
            Vector3 dir = best.transform.position - transform.position;
            dir.y = 0f;
            float signed = Vector3.SignedAngle(transform.forward, dir, Vector3.up);
            return Mathf.Clamp(signed, -aimAssistDegPerSec * Time.deltaTime, aimAssistDegPerSec * Time.deltaTime);
        }
    }
}
