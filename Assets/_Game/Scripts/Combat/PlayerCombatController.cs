using System;
using System.Collections.Generic;
using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>
    /// The heart of the character-action layer. It does NOT hard-code any combo;
    /// it walks the <see cref="AttackData"/> graph authored by designers and applies
    /// the action-game grammar on top: input buffering, cancel windows, dash-cancels,
    /// launchers, jump-cancel into aerial juggles, and mid-combo weapon switching.
    ///
    /// State machine: Locomotion ⇄ Attacking ⇄ Dashing. Hit reactions (feedback,
    /// hit-stop, style, VFX) are routed through <see cref="NotifyHit"/>, which the
    /// per-swing <see cref="Hitbox"/> calls when it connects.
    /// </summary>
    [RequireComponent(typeof(Rigidbody2D))]
    public class PlayerCombatController : MonoBehaviour
    {
        // ───────────────────────── Loadout ─────────────────────────
        [Serializable]
        public class WeaponLoadout
        {
            public string name = "Weapon";
            public AttackData groundLight;   // string starters
            public AttackData groundHeavy;
            public AttackData airLight;
            public AttackData airHeavy;
            public AttackData launcher;      // grounded launch starter
            public AttackData special;       // skill / cancel-target
        }

        [Header("Loadout — switch between these mid-combo")]
        [SerializeField] private WeaponLoadout[] weapons = new WeaponLoadout[0];
        [SerializeField] private int activeWeapon = 0;
        private WeaponLoadout Weapon => weapons[activeWeapon];

        // ───────────────────────── Tuning ──────────────────────────
        [Header("Movement")]
        [SerializeField] private float moveSpeed = 7f;
        [SerializeField] private float jumpForce = 15f;
        [SerializeField] private float defaultGravity = 4f;

        [Header("Dash")]
        [SerializeField] private float dashSpeed = 18f;
        [SerializeField] private float dashDuration = 0.16f;
        [SerializeField] private float dashCooldown = 0.25f;

        [Header("Buffering & combo")]
        [Tooltip("How long an input stays valid after the press (the 'press early' window).")]
        [SerializeField] private float inputBuffer = 0.18f;
        [Tooltip("Combo counter resets if no hit lands within this many seconds.")]
        [SerializeField] private float comboDropTime = 1.4f;

        [Header("Ground check")]
        [SerializeField] private Transform groundCheck;
        [SerializeField] private float groundRadius = 0.18f;
        [SerializeField] private LayerMask groundMask;

        [Header("Refs")]
        [SerializeField] private Animator animator;
        [SerializeField] private Hitbox hitbox;
        [SerializeField] private StyleMeter style;
        [SerializeField] private MonoBehaviour inputSource;   // any component implementing ICombatInput

        // ───────────────────────── Runtime ─────────────────────────
        private enum State { Locomotion, Attacking, Dashing }
        private State _state = State.Locomotion;

        private Rigidbody2D _rb;
        private ICombatInput _input;

        private AttackData _current;          // move currently executing
        private float _attackTime;            // seconds into the current move
        private bool _hitboxOpen;

        private float _dashTime;
        private float _dashReadyAt;

        private bool _grounded;
        public int Facing { get; private set; } = 1;

        public int ComboCount { get; private set; }
        private float _comboDropAt;

        public event Action<int> ComboChanged;
        public event Action<int> WeaponSwitched;

        // input buffer: last press time per button
        private readonly Dictionary<CombatButton, float> _buffered = new Dictionary<CombatButton, float>();

        private void Awake()
        {
            _rb = GetComponent<Rigidbody2D>();
            _input = inputSource as ICombatInput;
            if (_input == null)
                Debug.LogError("PlayerCombatController: inputSource must implement ICombatInput.");
            if (hitbox != null) hitbox.Init(this);
            _rb.gravityScale = defaultGravity;
        }

        private void Update()
        {
            PollInputs();
            _grounded = groundCheck && Physics2D.OverlapCircle(groundCheck.position, groundRadius, groundMask);

            switch (_state)
            {
                case State.Locomotion: TickLocomotion(); break;
                case State.Attacking:  TickAttack();     break;
                case State.Dashing:    TickDash();       break;
            }

            if (ComboCount > 0 && Time.time >= _comboDropAt)
                SetCombo(0);
        }

        // ───────────────────────── Input buffer ─────────────────────────
        private void PollInputs()
        {
            foreach (CombatButton b in Enum.GetValues(typeof(CombatButton)))
                if (_input != null && _input.WasPressed(b))
                    _buffered[b] = Time.time;
        }

        /// <summary>True if pressed within the buffer window; consumes the press.</summary>
        private bool Consume(CombatButton b)
        {
            if (_buffered.TryGetValue(b, out float t) && Time.time - t <= inputBuffer)
            {
                _buffered[b] = -999f;
                return true;
            }
            return false;
        }

        // ───────────────────────── Locomotion ─────────────────────────
        private void TickLocomotion()
        {
            float x = _input.Move.x;
            _rb.velocity = new Vector2(x * moveSpeed, _rb.velocity.y);
            if (Mathf.Abs(x) > 0.01f) Facing = x > 0 ? 1 : -1;

            // Action priority: launch > heavy > light > dash > jump > switch.
            if (_grounded && Consume(CombatButton.Launch) && Weapon.launcher != null)
                StartAttack(Weapon.launcher);
            else if (Consume(CombatButton.Heavy))
                StartAttack(_grounded ? Weapon.groundHeavy : Weapon.airHeavy);
            else if (Consume(CombatButton.Light))
                StartAttack(_grounded ? Weapon.groundLight : Weapon.airLight);
            else if (Consume(CombatButton.Dash))
                StartDash();
            else if (_grounded && Consume(CombatButton.Jump))
                Jump();
            else if (Consume(CombatButton.SwitchWeapon))
                SwitchWeapon();
        }

        private void Jump()
        {
            _rb.velocity = new Vector2(_rb.velocity.x, jumpForce);
        }

        // ───────────────────────── Attacking ─────────────────────────
        private void StartAttack(AttackData data)
        {
            if (data == null) return;
            _current = data;
            _attackTime = 0f;
            _hitboxOpen = false;
            _state = State.Attacking;

            _rb.gravityScale = data.isAerial ? 0f : defaultGravity;  // aerials hang
            // startup lunge in facing dir, preserving vertical motion
            _rb.velocity = new Vector2(Facing * data.forwardMomentum, data.isAerial ? 0f : _rb.velocity.y);

            if (animator) animator.CrossFade(data.animationState, 0.02f);
        }

        private void TickAttack()
        {
            _attackTime += Time.deltaTime;
            float norm = _attackTime / _current.duration;

            // open / close the hitbox over the active frames
            bool shouldBeOpen = norm >= _current.activeStart && norm <= _current.activeEnd;
            if (shouldBeOpen && !_hitboxOpen) { hitbox?.Begin(_current); _hitboxOpen = true; }
            else if (!shouldBeOpen && _hitboxOpen) { hitbox?.End(); _hitboxOpen = false; }

            // CANCEL WINDOW — this is where "amazing combos" happen.
            bool inWindow = norm >= _current.cancelWindowStart && norm <= _current.cancelWindowEnd;
            if (inWindow && TryCancel()) return;

            if (norm >= 1f) EndAttack();
        }

        /// <summary>
        /// Tries every legal cancel in priority order. Higher-skill, higher-expression
        /// options are checked first so an experienced player's intent wins.
        /// </summary>
        private bool TryCancel()
        {
            // 1) Special-cancel — burn a skill out of any normal.
            if (_current.canSpecialCancel && Weapon.special != null && Consume(CombatButton.Special))
            { StartAttack(Weapon.special); return true; }

            // 2) Launcher-cancel — convert a ground string into a launch.
            if (_grounded && Weapon.launcher != null && Consume(CombatButton.Launch))
            { StartAttack(Weapon.launcher); return true; }

            // 3) Jump-cancel — chase a launched enemy into the air (the juggle starter).
            if (_current.canJumpCancel && Consume(CombatButton.Jump))
            { Jump(); _state = State.Locomotion; return true; }

            // 4) Dash-cancel — erase recovery, reposition, keep pressure.
            if (_current.canDashCancel && Time.time >= _dashReadyAt && Consume(CombatButton.Dash))
            { StartDash(); return true; }

            // 5) Switch-cancel — swap weapon to cancel recovery, then keep going.
            if (_current.canSwitchCancel && Consume(CombatButton.SwitchWeapon))
            { SwitchWeapon(); _state = State.Locomotion; return true; }

            // 6) Normal chain — walk the combo graph. Heavy beats Light on the same frame.
            if (_current.nextOnHeavy != null && Consume(CombatButton.Heavy))
            { StartAttack(_current.nextOnHeavy); return true; }
            if (_current.nextOnLight != null && Consume(CombatButton.Light))
            { StartAttack(_current.nextOnLight); return true; }

            return false;
        }

        private void EndAttack()
        {
            if (_hitboxOpen) { hitbox?.End(); _hitboxOpen = false; }
            _current = null;
            _rb.gravityScale = defaultGravity;
            _state = State.Locomotion;
        }

        // ───────────────────────── Dash ─────────────────────────
        private void StartDash()
        {
            if (_hitboxOpen) { hitbox?.End(); _hitboxOpen = false; }
            float dir = Mathf.Abs(_input.Move.x) > 0.01f ? Mathf.Sign(_input.Move.x) : Facing;
            Facing = dir > 0 ? 1 : -1;
            _rb.gravityScale = 0f;                       // i-frame dash: flat, floaty
            _rb.velocity = new Vector2(dir * dashSpeed, 0f);
            _dashTime = 0f;
            _state = State.Dashing;
            if (animator) animator.CrossFade("Dash", 0.02f);
        }

        private void TickDash()
        {
            _dashTime += Time.deltaTime;

            // dash → attack: the other half of the dash-cancel loop
            if (Consume(CombatButton.Light)) { EndDash(); StartAttack(_grounded ? Weapon.groundLight : Weapon.airLight); return; }
            if (Consume(CombatButton.Heavy)) { EndDash(); StartAttack(_grounded ? Weapon.groundHeavy : Weapon.airHeavy); return; }

            if (_dashTime >= dashDuration) EndDash();
        }

        private void EndDash()
        {
            _rb.gravityScale = defaultGravity;
            _dashReadyAt = Time.time + dashCooldown;
            _state = State.Locomotion;
        }

        // ───────────────────────── Weapon switch ─────────────────────────
        private void SwitchWeapon()
        {
            if (weapons.Length < 2) return;
            activeWeapon = (activeWeapon + 1) % weapons.Length;
            WeaponSwitched?.Invoke(activeWeapon);
        }

        // ───────────────────────── Hit reaction ─────────────────────────
        /// <summary>Called by <see cref="Hitbox"/> for each enemy a swing connects with.</summary>
        public void NotifyHit(Damageable target, AttackData attack, Vector2 point)
        {
            target.TakeDamage(attack.damage * (style ? style.ScoreMultiplier : 1f), point);

            HitStopManager.Instance?.Freeze(attack.hitStopFrames);   // the impact
            CombatVFX.Instance?.SpawnHit(point, attack);             // the light
            style?.RegisterHit(attack);                              // the grade

            if (attack.isLauncher)
                target.Launch(new Vector2(attack.launchForce.x * Facing, attack.launchForce.y),
                              attack.victimFloatTime);

            SetCombo(ComboCount + 1);
        }

        private void SetCombo(int value)
        {
            ComboCount = value;
            _comboDropAt = Time.time + comboDropTime;
            ComboChanged?.Invoke(ComboCount);
        }
    }
}
