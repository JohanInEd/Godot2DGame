using System.Collections;
using UnityEngine;
using UnityEngine.Rendering.Universal;   // URP 2D — Light2D. Remove if not using URP.

namespace NeonEclat.Combat
{
    /// <summary>
    /// Spawns the "every hit is a burst of light" feedback: a neon particle prefab,
    /// a short-lived dynamic Light2D tinted to the attacker's signature color, and a
    /// hook for a screen flash. In production every spawn should come from an object
    /// pool — instantiate/destroy per hit will GC-stutter during big combos.
    /// </summary>
    public class CombatVFX : MonoBehaviour
    {
        public static CombatVFX Instance { get; private set; }

        [Header("Dynamic hit light")]
        [SerializeField] private float lightIntensity = 6f;     // HDR > 1 so bloom blooms
        [SerializeField] private float lightOuterRadius = 3.5f;
        [SerializeField] private float lightLifetime = 0.18f;

        private void Awake()
        {
            if (Instance != null && Instance != this) { Destroy(gameObject); return; }
            Instance = this;
        }

        public void SpawnHit(Vector2 position, AttackData attack)
        {
            if (attack.hitVfxPrefab != null)
            {
                var fx = Instantiate(attack.hitVfxPrefab, position, Quaternion.identity);
                TintParticles(fx, attack.signatureColor);
                Destroy(fx, 2f);
            }
            StartCoroutine(PulseLight(position, attack.signatureColor));
        }

        private static void TintParticles(GameObject root, Color c)
        {
            foreach (var ps in root.GetComponentsInChildren<ParticleSystem>())
            {
                var main = ps.main;
                main.startColor = c;     // particle material should be Additive for neon
            }
        }

        private IEnumerator PulseLight(Vector2 pos, Color color)
        {
            var go = new GameObject("HitLight");
            go.transform.position = pos;
            var light = go.AddComponent<Light2D>();
            light.lightType = Light2D.LightType.Point;
            light.color = color;
            light.pointLightOuterRadius = lightOuterRadius;

            float t = 0f;
            while (t < lightLifetime)
            {
                t += Time.unscaledDeltaTime;                 // unscaled so it animates through hit-stop
                light.intensity = Mathf.Lerp(lightIntensity, 0f, t / lightLifetime);
                yield return null;
            }
            Destroy(go);
        }
    }
}
