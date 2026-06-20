using System.Collections.Generic;
using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>
    /// A swing-scoped hitbox. The controller calls <see cref="Begin"/> when a move's
    /// active frames open and <see cref="End"/> when they close. While live it sweeps
    /// an overlap box each physics step and reports the first contact per target so a
    /// single swing can't multi-hit the same enemy.
    /// </summary>
    public class Hitbox : MonoBehaviour
    {
        [SerializeField] private Vector2 size = new Vector2(1.6f, 1.2f);
        [SerializeField] private Vector2 offset = new Vector2(0.9f, 0f);
        [SerializeField] private LayerMask targetMask;

        private PlayerCombatController _owner;
        private AttackData _attack;
        private bool _live;
        private readonly HashSet<Damageable> _struck = new HashSet<Damageable>();

        public void Init(PlayerCombatController owner) => _owner = owner;

        public void Begin(AttackData attack)
        {
            _attack = attack;
            _struck.Clear();
            _live = true;
        }

        public void End() => _live = false;

        private void FixedUpdate()
        {
            if (!_live || _attack == null) return;

            Vector2 center = (Vector2)transform.position + new Vector2(offset.x * _owner.Facing, offset.y);
            var hits = Physics2D.OverlapBoxAll(center, size, 0f, targetMask);
            foreach (var col in hits)
            {
                var target = col.GetComponentInParent<Damageable>();
                if (target == null || _struck.Contains(target)) continue;
                _struck.Add(target);
                _owner.NotifyHit(target, _attack, col.ClosestPoint(center));
            }
        }

        private void OnDrawGizmosSelected()
        {
            Gizmos.color = new Color(1f, 0.2f, 0.6f, 0.4f);
            float dir = _owner != null ? _owner.Facing : 1f;
            Gizmos.DrawCube((Vector2)transform.position + new Vector2(offset.x * dir, offset.y), size);
        }
    }
}
