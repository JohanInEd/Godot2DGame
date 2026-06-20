using System;
using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>DMC-style grade ladder. Names are on-theme (light/fashion).</summary>
    public enum StyleRank { D, C, B, A, S, SS, SSS }

    /// <summary>
    /// Drives the grade ladder (D..SSS). Style rises from clean, *varied* hits and
    /// decays when the player stops attacking. Taking damage knocks the rank down.
    /// The grade is both a score multiplier and the fill-rate for the Ultimate gauge.
    /// </summary>
    public class StyleMeter : MonoBehaviour
    {
        [Header("Thresholds — cumulative points to reach each rank")]
        [SerializeField] private float[] thresholds = { 0, 800, 2000, 4200, 7600, 12500, 19000 };

        [Header("Decay")]
        [Tooltip("Points bled per second once the player stops landing hits.")]
        [SerializeField] private float decayPerSecond = 950f;
        [Tooltip("Grace period after a hit before decay starts (seconds).")]
        [SerializeField] private float decayGrace = 1.1f;

        [Header("Variety — repeating the same move earns less")]
        [Range(0.05f, 1f)] [SerializeField] private float repeatFalloff = 0.45f;
        [SerializeField] private int varietyMemory = 3;     // how many recent moves we track

        [Header("Damage penalty")]
        [Tooltip("Fraction of current points kept after being hit (0.4 = lose 60%).")]
        [Range(0f, 1f)] [SerializeField] private float damageKeepFraction = 0.4f;

        public StyleRank CurrentRank { get; private set; }
        public float Points { get; private set; }
        /// <summary>Score / ult-gain multiplier, 1.0 (D) .. 3.0 (SSS).</summary>
        public float ScoreMultiplier => 1f + (int)CurrentRank * 0.33f;

        public event Action<StyleRank> RankChanged;
        public event Action<float> PointsChanged;     // normalized 0..1 toward next rank

        private readonly string[] _recent = new string[8];
        private int _recentCount;
        private float _timeSinceHit;

        /// <summary>Call from PlayerCombatController when an attack lands cleanly.</summary>
        public void RegisterHit(AttackData attack)
        {
            float gain = attack.stylePoints * RepeatPenalty(attack.attackName);
            Points += gain;
            Remember(attack.attackName);
            _timeSinceHit = 0f;
            Recompute();
        }

        public void RegisterTaunt(float amount = 400f)
        {
            Points += amount;       // taunts are pure reward-for-risk
            _timeSinceHit = 0f;
            Recompute();
        }

        public void OnDamageTaken()
        {
            Points *= damageKeepFraction;
            Recompute();
        }

        private void Update()
        {
            _timeSinceHit += Time.deltaTime;
            if (_timeSinceHit > decayGrace && Points > 0f)
            {
                Points = Mathf.Max(0f, Points - decayPerSecond * Time.deltaTime);
                Recompute();
            }
        }

        private float RepeatPenalty(string move)
        {
            int repeats = 0;
            for (int i = 0; i < _recentCount; i++)
                if (_recent[i] == move) repeats++;
            return Mathf.Pow(repeatFalloff, repeats);   // 1, 0.45, 0.20, ...
        }

        private void Remember(string move)
        {
            for (int i = Mathf.Min(_recentCount, varietyMemory - 1); i > 0; i--)
                _recent[i] = _recent[i - 1];
            _recent[0] = move;
            _recentCount = Mathf.Min(_recentCount + 1, varietyMemory);
        }

        private void Recompute()
        {
            StyleRank rank = StyleRank.D;
            for (int i = thresholds.Length - 1; i >= 0; i--)
            {
                if (Points >= thresholds[i]) { rank = (StyleRank)i; break; }
            }

            if (rank != CurrentRank)
            {
                CurrentRank = rank;
                RankChanged?.Invoke(rank);
            }

            int idx = (int)CurrentRank;
            float lo = thresholds[idx];
            float hi = idx + 1 < thresholds.Length ? thresholds[idx + 1] : lo + 1f;
            PointsChanged?.Invoke(Mathf.InverseLerp(lo, hi, Points));
        }

        /// <summary>UI label, e.g. "SSS — Supernova!!!"</summary>
        public static string Label(StyleRank r) => r switch
        {
            StyleRank.D   => "D — Dim",
            StyleRank.C   => "C — Casual",
            StyleRank.B   => "B — Bright",
            StyleRank.A   => "A — Adored",
            StyleRank.S   => "S — Stylish!",
            StyleRank.SS  => "SS — Stunning!!",
            StyleRank.SSS => "SSS — Supernova!!!",
            _ => "?"
        };
    }
}
