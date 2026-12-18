using UnityEngine;

namespace OrtacagSavas
{
    /// <summary>
    /// Dokunmatik kontroller (yatay ekran):
    ///  - Sol bölge: yüzen joystick (yürüme)
    ///  - Sağ bölge: parmakla sürükleyerek bakma
    ///  - SALDIRI düğmesi: bas, yönü seçmek için sürükle (yukarı = tepeden, sol, sağ, aşağı = dürtme),
    ///    basılı tut = güç topla, bırak = vur. Sürüklemeden dokunursan son yön kullanılır.
    ///  - BLOK düğmesi: basılı tut; sürükleyerek blok yönünü seç.
    /// Bilgisayarda (editör) için: WASD, fare ile bakış, sol tık saldırı, sağ tık blok;
    /// yön, tık sırasında farenin hareket yönünden seçilir.
    /// Koordinatlar ekran pikselidir (y yukarı).
    /// </summary>
    public class MobileInput : MonoBehaviour
    {
        public static MobileInput I { get; private set; }

        public Vector2 Move { get; private set; }
        public Vector2 Look { get; private set; }

        public bool AttackDown { get; private set; }
        public bool AttackHeld { get; private set; }
        public bool AttackUp { get; private set; }
        public Vector2 AttackDrag { get; private set; }

        public bool BlockHeld { get; private set; }
        public Vector2 BlockDrag { get; private set; }

        // Arayüz (Hud) çizimi için
        public bool JoyActive { get; private set; }
        public Vector2 JoyCenter { get; private set; }
        public Vector2 JoyKnob { get; private set; }
        public float JoyRadius => Unit * 0.9f;
        public Rect AttackRect { get; private set; }
        public Rect BlockRect { get; private set; }
        public float Unit => Mathf.Max(60f, Mathf.Min(Screen.width, Screen.height) / 6.5f);

        public float lookSensitivity = 0.16f; // derece / piksel (720p'ye göre ölçeklenir)

        int joyFinger = -1, lookFinger = -1, attackFinger = -1, blockFinger = -1;
        Vector2 lookLast, attackStart, blockStart;

        // Fare
        Vector2 mouseDirAccum;

        void Awake()
        {
            I = this;
            Input.multiTouchEnabled = true;
        }

        void LayoutButtons()
        {
            float u = Unit;
            float m = u * 0.35f;
            AttackRect = new Rect(Screen.width - m - u * 1.6f, m, u * 1.6f, u * 1.6f);
            BlockRect = new Rect(AttackRect.x - u * 1.45f, m + u * 0.1f, u * 1.25f, u * 1.25f);
        }

        void Update()
        {
            LayoutButtons();
            AttackDown = AttackUp = false;
            Look = Vector2.zero;

            if (Input.touchSupported && (Input.touchCount > 0 || Application.isMobilePlatform))
                UpdateTouch();
            else
                UpdateMouseKeyboard();
        }

        void UpdateTouch()
        {
            float scale = 720f / Mathf.Max(1f, Screen.height);
            Vector2 move = Vector2.zero;
            bool joySeen = false, lookSeen = false, attackSeen = false, blockSeen = false;

            for (int i = 0; i < Input.touchCount; i++)
            {
                Touch t = Input.GetTouch(i);
                Vector2 p = t.position;

                if (t.phase == TouchPhase.Began)
                {
                    if (attackFinger < 0 && AttackRect.Contains(p))
                    {
                        attackFinger = t.fingerId; attackStart = p;
                        AttackDown = true; AttackHeld = true; AttackDrag = Vector2.zero;
                    }
                    else if (blockFinger < 0 && BlockRect.Contains(p))
                    {
                        blockFinger = t.fingerId; blockStart = p;
                        BlockHeld = true; BlockDrag = Vector2.zero;
                    }
                    else if (joyFinger < 0 && p.x < Screen.width * 0.42f)
                    {
                        joyFinger = t.fingerId; JoyCenter = p; JoyKnob = p; JoyActive = true;
                    }
                    else if (lookFinger < 0)
                    {
                        lookFinger = t.fingerId; lookLast = p;
                    }
                }

                bool ended = t.phase == TouchPhase.Ended || t.phase == TouchPhase.Canceled;

                if (t.fingerId == attackFinger)
                {
                    attackSeen = true;
                    AttackDrag = p - attackStart;
                    if (ended) { attackFinger = -1; AttackHeld = false; AttackUp = true; }
                }
                else if (t.fingerId == blockFinger)
                {
                    blockSeen = true;
                    BlockDrag = p - blockStart;
                    if (ended) { blockFinger = -1; BlockHeld = false; }
                }
                else if (t.fingerId == joyFinger)
                {
                    joySeen = true;
                    Vector2 d = Vector2.ClampMagnitude(p - JoyCenter, JoyRadius);
                    JoyKnob = JoyCenter + d;
                    move = d / JoyRadius;
                    if (ended) { joyFinger = -1; JoyActive = false; move = Vector2.zero; }
                }
                else if (t.fingerId == lookFinger)
                {
                    lookSeen = true;
                    Look += (p - lookLast) * lookSensitivity * scale;
                    lookLast = p;
                    if (ended) lookFinger = -1;
                }
            }

            // Kaybolan parmakları temizle (uygulama arka plana atıldığında vb.)
            if (!attackSeen && attackFinger >= 0) { attackFinger = -1; AttackHeld = false; AttackUp = true; }
            if (!blockSeen && blockFinger >= 0) { blockFinger = -1; BlockHeld = false; }
            if (!joySeen && joyFinger >= 0) { joyFinger = -1; JoyActive = false; }
            if (!lookSeen) lookFinger = -1;

            // Ölü bölge
            Move = move.magnitude < 0.12f ? Vector2.zero : move;
        }

        void UpdateMouseKeyboard()
        {
            Vector2 move = new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));
            Move = Vector2.ClampMagnitude(move, 1f);

            Vector2 md = new Vector2(Input.GetAxis("Mouse X"), Input.GetAxis("Mouse Y"));
            if (Cursor.lockState == CursorLockMode.Locked) Look = md * 2.2f;
            if (Input.GetKeyDown(KeyCode.Escape)) Cursor.lockState = CursorLockMode.None;

            // Yön seçimi: son karelerdeki fare hareketinin yönü
            mouseDirAccum = Vector2.Lerp(mouseDirAccum, md, 0.35f);

            if (Input.GetMouseButtonDown(0))
            {
                if (Cursor.lockState != CursorLockMode.Locked) { Cursor.lockState = CursorLockMode.Locked; return; }
                AttackDown = true; AttackHeld = true;
                AttackDrag = mouseDirAccum.sqrMagnitude > 0.01f ? mouseDirAccum.normalized * 100f : Vector2.zero;
            }
            if (Input.GetMouseButtonUp(0) && AttackHeld) { AttackHeld = false; AttackUp = true; }

            if (Input.GetMouseButtonDown(1)) { BlockHeld = true; }
            if (BlockHeld && mouseDirAccum.sqrMagnitude > 0.05f) BlockDrag = mouseDirAccum.normalized * 100f;
            if (Input.GetMouseButtonUp(1)) BlockHeld = false;
        }

        /// <summary>Yön seçimi için gereken sürükleme mesafesi (piksel).</summary>
        public float DragThreshold => Unit * 0.28f;
    }
}
