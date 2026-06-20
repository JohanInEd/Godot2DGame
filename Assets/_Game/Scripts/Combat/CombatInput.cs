using UnityEngine;

namespace NeonEclat.Combat
{
    /// <summary>Logical combat buttons. Decoupled from physical keys/pads.</summary>
    public enum CombatButton
    {
        Light, Heavy, Launch, Dash, Jump, Special, SwitchWeapon, Ultimate
    }

    /// <summary>
    /// Input source abstraction. Swap the implementation for the new Input System,
    /// a replay/ghost driver, or an AI without touching the combat controller.
    /// </summary>
    public interface ICombatInput
    {
        Vector2 Move { get; }
        bool WasPressed(CombatButton button);  // edge — true only on the frame of press
        bool IsHeld(CombatButton button);
    }

    /// <summary>
    /// Zero-setup keyboard implementation using the legacy Input Manager.
    /// (Player Settings > Active Input Handling = "Both" or "Input Manager (Old)".)
    /// Replace with an InputSystem-backed class for production / rebinding.
    /// </summary>
    public class KeyboardCombatInput : MonoBehaviour, ICombatInput
    {
        public Vector2 Move => new Vector2(Input.GetAxisRaw("Horizontal"), Input.GetAxisRaw("Vertical"));

        public bool WasPressed(CombatButton b) => Input.GetKeyDown(Key(b));
        public bool IsHeld(CombatButton b)     => Input.GetKey(Key(b));

        private static KeyCode Key(CombatButton b) => b switch
        {
            CombatButton.Light        => KeyCode.J,
            CombatButton.Heavy        => KeyCode.K,
            CombatButton.Launch       => KeyCode.I,
            CombatButton.Dash         => KeyCode.L,
            CombatButton.Jump         => KeyCode.Space,
            CombatButton.Special      => KeyCode.U,
            CombatButton.SwitchWeapon => KeyCode.Tab,
            CombatButton.Ultimate     => KeyCode.O,
            _ => KeyCode.None
        };
    }
}
