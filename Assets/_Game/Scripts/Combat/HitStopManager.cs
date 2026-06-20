using System.Collections;
using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>
    /// Global hit-stop ("hit-pause") — the single biggest contributor to impact feel.
    /// Freezes time for a few frames on a clean hit so both attacker and victim snap
    /// to a halt before motion resumes. Frame counts are authored per-attack.
    ///
    /// Uses unscaled time so the freeze itself is immune to the very Time.timeScale
    /// it is manipulating. Overlapping calls take the longer remaining freeze.
    /// </summary>
    public class HitStopManager : MonoBehaviour
    {
        public static HitStopManager Instance { get; private set; }

        [Tooltip("timeScale during a freeze. 0 = full stop; 0.02 = a hair of motion (often feels juicier).")]
        [SerializeField] private float frozenTimeScale = 0.0f;

        private float _restoreAt = -1f;
        private Coroutine _routine;

        private void Awake()
        {
            if (Instance != null && Instance != this) { Destroy(gameObject); return; }
            Instance = this;
        }

        /// <summary>Freeze for N frames (assumes a 60fps reference).</summary>
        public void Freeze(int frames)
        {
            float seconds = frames / 60f;
            float end = Time.unscaledTime + seconds;
            if (end <= _restoreAt) return;          // an existing, longer freeze wins
            _restoreAt = end;

            if (_routine == null)
                _routine = StartCoroutine(FreezeRoutine());
        }

        private IEnumerator FreezeRoutine()
        {
            float cached = Time.timeScale;
            Time.timeScale = frozenTimeScale;
            while (Time.unscaledTime < _restoreAt)
                yield return null;
            Time.timeScale = cached <= 0f ? 1f : cached;
            _restoreAt = -1f;
            _routine = null;
        }
    }
}
