using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>
    /// Minimal target for the combat demo. Real enemies would layer AI, hitstun
    /// states and animation on top, but this is enough to make combos *land*,
    /// get launched, and hang in the air for juggles.
    /// </summary>
    [RequireComponent(typeof(Rigidbody2D))]
    public class Damageable : MonoBehaviour
    {
        [SerializeField] private float maxHealth = 500f;
        [SerializeField] private float defaultGravity = 3f;

        public float Health { get; private set; }
        public bool IsLaunched { get; private set; }

        private Rigidbody2D _rb;
        private float _floatUntil;

        private void Awake()
        {
            _rb = GetComponent<Rigidbody2D>();
            Health = maxHealth;
        }

        public void TakeDamage(float amount, Vector2 hitPoint)
        {
            Health = Mathf.Max(0f, Health - amount);
            if (Health <= 0f) gameObject.SetActive(false);   // pooled despawn in a real game
        }

        /// <summary>Apply a launch/knockback impulse and grant juggle hang-time.</summary>
        public void Launch(Vector2 force, float floatTime)
        {
            _rb.velocity = force;
            _rb.gravityScale = 0f;                 // freeze fall so air combos connect
            _floatUntil = Time.time + floatTime;
            IsLaunched = true;
        }

        private void Update()
        {
            if (IsLaunched && Time.time >= _floatUntil)
            {
                _rb.gravityScale = defaultGravity;  // gravity resumes — juggle decays
                IsLaunched = false;
            }
        }
    }
}
