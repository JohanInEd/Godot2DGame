using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>
    /// Data-driven definition of a single attack. Designers author these as assets
    /// (Create > NeonEclat > Attack Data) and wire them into a branching combo graph
    /// via <see cref="nextOnLight"/> / <see cref="nextOnHeavy"/>. The combat controller
    /// only ever walks this graph — no attack logic is hard-coded in the controller.
    /// </summary>
    [CreateAssetMenu(menuName = "NeonEclat/Attack Data", fileName = "Attack_")]
    public class AttackData : ScriptableObject
    {
        [Header("Identity")]
        public string attackName = "New Attack";
        [Tooltip("Animator state name played via CrossFade when this move starts.")]
        public string animationState = "Attack";

        [Header("Damage & Feel")]
        public float damage = 10f;
        [Tooltip("Frames of hit-stop (at 60fps) applied on a clean hit. Heavier moves freeze longer.")]
        public int hitStopFrames = 4;
        [Tooltip("Base style points granted on a clean hit. Scaled down by the variety system on repeats.")]
        public float stylePoints = 120f;

        [Header("Timing — normalized 0..1 over 'duration'")]
        [Tooltip("Total length of the move (seconds) before it returns to neutral.")]
        public float duration = 0.42f;
        [Tooltip("Frames where the hitbox is live.")]
        [Range(0f, 1f)] public float activeStart = 0.20f;
        [Range(0f, 1f)] public float activeEnd   = 0.40f;
        [Tooltip("When the move can be canceled into the next action (the 'combo window').")]
        [Range(0f, 1f)] public float cancelWindowStart = 0.30f;
        [Range(0f, 1f)] public float cancelWindowEnd   = 0.92f;

        [Header("Motion")]
        [Tooltip("Horizontal lunge applied at startup, in facing direction (units/sec).")]
        public float forwardMomentum = 3.5f;
        [Tooltip("Aerial move: zeroes gravity while active so the player hangs for juggles.")]
        public bool isAerial = false;

        [Header("Launch / Juggle")]
        public bool isLauncher = false;
        [Tooltip("Impulse applied to a hit enemy. Launchers send up; slams send down.")]
        public Vector2 launchForce = new Vector2(0f, 14f);
        [Tooltip("Extra hang-time granted to the victim so air combos connect.")]
        public float victimFloatTime = 0.35f;

        [Header("Cancel permissions (which techs this move allows)")]
        public bool canDashCancel    = true;
        public bool canJumpCancel    = false;   // launchers/aerials set this true
        public bool canSpecialCancel = true;
        public bool canSwitchCancel  = true;

        [Header("Combo graph — next move in the string")]
        public AttackData nextOnLight;
        public AttackData nextOnHeavy;

        [Header("VFX")]
        [Tooltip("Neon burst prefab spawned at the contact point (pooled at runtime).")]
        public GameObject hitVfxPrefab;
        [Tooltip("Signature color this hit tints particles, the spawned Light2D, and the screen flash with.")]
        public Color signatureColor = new Color(0f, 0.9f, 1f, 1f);
        [Tooltip("HDR multiplier for the weapon trail so post-process bloom catches it.")]
        public float trailIntensity = 4f;
    }
}
