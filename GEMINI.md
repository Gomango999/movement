# Project Overview & Architecture: Movement Game
A comprehensive developer and AI assistant guide for the Godot 4.6 2D Platformer Movement game.

---

## 🎮 Game Concept & Vision
This is a **physics and momentum-focused 2D platformer** built in Godot 4.6 (using the Forward+ renderer). The gameplay centers around building, maintaining, and redirecting momentum through fluid movement mechanics: ground acceleration/reverse boosts, variable airborne gravity, wall kicks, omnidirectional dashes, and high-speed surface sliding.

---

## 📂 Project Directory Structure
```
movement/
├── .editorconfig
├── .gitattributes
├── .gitignore
├── project.godot                # Godot Engine Configuration (inputs, physics, resolution)
├── GEMINI.md                    # This developer guide (AI context & instructions)
├── graphics/                    # Texture & Background Assets (.svg, .png, .jpg)
│   ├── background.jpg
│   ├── blue.png
│   ├── brown.png
│   ├── gray.png
│   ├── green.png
│   ├── icon.svg
│   ├── purple.png
│   └── red.png
├── notes/                       # Project documentation and developer logs
│   ├── log.md                   # Dev history & design decision log
│   └── todo.md                  # Development roadmap and next features
├── scenes/                      # Scene Trees
│   ├── block.tscn               # Environment ground blocks
│   ├── level.tscn               # Core test level containing player & environment
│   └── player.tscn              # Player character with state machine
└── scripts/                     # GDScript files
    ├── debug_label.gd           # Overlays player speed/state on UI
    ├── level.gd                 # Handles basic level events (e.g. quit game)
    ├── enemies/
    │   └── grounded_enemy.gd    # Grounded enemy script with stun/bounce mechanics
    └── player/
        ├── camera_2d.gd         # Dynamic camera shake
        ├── player.gd            # Core Player script (CharacterBody2D)
        └── states/              # State Machine nodes extending StateBase
            ├── state_base.gd    # Abstract parent state class
            ├── grounded.gd      # Common ground logic
            ├── idle.gd          # Idle state
            ├── running.gd       # Running state
            ├── airborne.gd      # Airborne physics (jumps, gravity, dashes)
            ├── sliding.gd       # Slide & momentum physics
            └── aerial_attack.gd # Burst attack & knockback logic
```

---

## 🎛️ Input Mappings
Custom inputs defined in [project.godot](file:///c:/Dev/Godot/Projects/movement/project.godot):
- **Movement**: `left` (A), `right` (D), `up` (W), `down` (S)
- **Jump**: `jump` (Space)
- **Dash**: `dash` (L)
- **Attack**: `attack` (J)
- **Exit Game**: `ui_cancel` (Escape)

---

## 🧱 Player State Machine Architecture
The Player controller utilizes a hierarchical State Machine. The [Player](file:///c:/Dev/Godot/Projects/movement/scripts/player/player.gd) script loads all child nodes of `$StateMachine` that subclass [StateBase](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/state_base.gd) and connects to their `transitioned` signals.

### State Transitions Diagram
```mermaid
stateDiagram-v2
    [*] --> Idle
    
    Idle --> Running : Input Left/Right
    Idle --> Airborne : Jump / Fall / No Floor
    
    Running --> Idle : No Input
    Running --> Airborne : Jump / Fall / No Floor
    Running --> Sliding : Diagonal-Down Dash (just landed)
    Running --> AerialAttack : Attack
    Idle --> AerialAttack : Attack
    
    Airborne --> Idle : Land on floor (no speed)
    Airborne --> Running : Land on floor (with speed)
    Airborne --> Sliding : Dash-Collides with Surface (Floor/Wall/Ceiling) inside CanAttachTimer window
    Airborne --> AerialAttack : Attack
    
    AerialAttack --> Idle : Timer Expires (on floor, no speed)
    AerialAttack --> Running : Timer Expires (on floor, with speed)
    AerialAttack --> Airborne : Timer Expires (in air) / Dash
    
    Sliding --> Airborne : Jump / Surface disappears / Ceiling Slide Timeout
    Sliding --> Idle : Speed < threshold / Hit Wall (on Floor)
    Sliding --> Airborne : Hit Wall (Not on Floor)
```

### Detailed State Breakdown

#### 1. [StateBase](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/state_base.gd)
Abstract base state providing life-cycle methods:
- `enter(previous_state: StateBase, data: Dictionary)`
- `exit()`
- `handle_input(event: InputEvent)`
- `process(delta: float)`
- `physics_process(delta: float)`

#### 2. [StateGrounded](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/grounded.gd) (Parent of Idle & Running)
- Restores player dash count (`num_dashes = max_num_dashes`).
- Applies deceleration / drag.
- Manages transition window (`slide_initiate_window = 0.04s`) to allow sliding immediately after landing by inputting a diagonal-down dash.
- Handles reverse-boosting: If player changes directions, `max_acceleration` is multiplied by `reverse_boost_multiplier` (1.7x) to make turns feel snappy.

#### 3. [Idle](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/idle.gd)
- Extends `StateGrounded`. Handles the stationary state.

#### 4. [Running](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/running.gd)
- Extends `StateGrounded`. Handles ground movement and transitions back to `Idle` when movement inputs cease.

#### 5. [Airborne](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/airborne.gd)
- Handles gravity and jump mechanics.
- **Variable Jump Height**: When holding the jump action, gravity is reduced by `jump_boost` (0.5x), resulting in higher jumps.
- **Dashing**: Pressing `dash` decrements `num_dashes` and accelerates the player in the direction inputted.
- **Wall Kick**: Jump input while on a wall pushes the player away from the wall with horizontal speed `wall_kick_x_speed`.
- **Slide Preparation**: Starts `CanAttachTimer` (duration: `can_attach_duration` = 0.12s) when dashing. If the player collides with a floor, wall, or ceiling in this window, it transitions into `Sliding`. If the collision happens in the initial `max_boost_window` (0.04s), it awards a **Perfect Boost** (1.2x speed multiplier).

#### 6. [Sliding](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/sliding.gd)
- The core momentum-preserving mechanic.
- Determines slide direction along the surface tangent using `dash_direction.slide(surface_normal).normalized()`.
- Projects the velocity forward at `slide_speed` (2600) multiplied by `boost_multiplier`.
- Duration is controlled by `MaxSlideTimer` (0.3s). After this timer, slide velocity lerps down (drag is applied) to zero.
- **Visual Feedback**:
  - Regular Slide: Sprite changes to `graphics/purple.png`
  - Perfect Slide (boosted): Sprite changes to `graphics/red.png`
  - Slowdown (after timer expires): Sprite changes to `graphics/brown.png`
- **Camera Shake**: Shakes the screen relative to current slide speed percentage.
- **Slide Jump**: Pressing `jump` during slide transitions to `Airborne` with a momentum boost: `slide_vector * slide_speed * slide_boost` (0.3x).

#### 7. [AerialAttack](file:///c:/Dev/Godot/Projects/movement/scripts/player/states/aerial_attack.gd)
- Handles the "J" key-bound burst attack.
- Halts vertical velocity while retaining horizontal momentum for the duration of the attack (0.2s).
- Enables an area-of-effect hitbox (`AttackHitbox`) and visuals (`AttackVisual`) to hit nearby enemies.
- Applies a knockback multiplier to affected enemies.
- Can be activated while airborne or grounded (if grounded, applies a significantly weaker knockback, 0.2x multiplier vs 0.8x default).

---

## 📈 Key Tuning Variables (Inspector Settings)
If adjusting physics or feel, modify these exports:

| Node Path | Variable | Default | Purpose |
| :--- | :--- | :--- | :--- |
| `Player` | `acceleration` | `0.07` | Ground/Air acceleration rate |
| `Player` | `max_acceleration` | `150` | Maximum change in velocity per frame |
| `Player` | `reverse_boost_multiplier`| `1.7` | Turnaround speed multiplier on ground |
| `StateMachine/Running` | `max_ground_speed` | `2000` | Target maximum running speed |
| `StateMachine/Running` | `ground_drag` | `0.15` | Friction rate when above max speed |
| `StateMachine/Airborne` | `gravity` | `120` | Gravity acceleration per frame |
| `StateMachine/Airborne` | `jump_speed` | `1500` | Initial vertical speed when jumping |
| `StateMachine/Airborne` | `wall_kick_x_speed` | `2000` | Horizontal speed boost on wall kicks |
| `StateMachine/Airborne` | `jump_boost` | `0.5` | Gravity scale when holding jump |
| `StateMachine/Airborne` | `dash_speed` | `3200` | Instantaneous velocity applied on dash |
| `StateMachine/Sliding` | `slide_speed` | `2600` | Slide velocity |
| `StateMachine/Sliding` | `max_slide_duration` | `0.3` | Time in seconds before deceleration |
| `StateMachine/Sliding` | `slide_drag` | `0.1` | Deceleration rate after max slide duration |
| `StateMachine/Sliding` | `slide_boost` | `0.3` | Speed percentage added on slide-jump |

---

## 👾 Enemy Mechanics
### Grounded Enemy (`scripts/enemies/grounded_enemy.gd`)
The `grounded_enemy.gd` script implements a basic enemy with a state machine consisting of `NORMAL` and `STUNNED` states.
- **Knockback and Stun**: When hit by the player's attack, the enemy takes knockback based on the player's horizontal velocity and enters the `STUNNED` state, turning white briefly.
- **Bouncing**: While `STUNNED`, the enemy will bounce off walls by reversing its horizontal velocity.
- **Teleportation Fix**: To prevent the player from passing through or missing the enemy when attacking at high speeds, the enemy momentarily teleports in front of the player before knockback is applied.
- **Recovery**: The enemy returns to the `NORMAL` state once its horizontal velocity drops below the `stun_speed_threshold`.

---

## 🎯 Development Roadmap (Next Tasks)
As detailed in [notes/todo.md](file:///c:/Dev/Godot/Projects/movement/notes/todo.md), upcoming features are:
1. **Dashing/Sliding into Grounded Enemies**:
   - Create an enemy scene and assign `scripts/enemies/grounded_enemy.gd`.
   - Implement slide collision detection with the enemy.
   - Knock back the enemy (based on player velocity) along the path of a jump.
   - Prevent player from attacking again for the duration of the slide (requires slide attack lockout boolean).
2. **Airborne Enemies**:
   - Add airborne enemies.
   - Dashing/attacking through them resets player's dash count.
3. **Melee Attack / Parry**:
   - Implement a lightweight aerial melee attack.
   - Does not alter momentum but damages enemies.
   - Potential foundation for a parry mechanic.

---

## 🤖 AI Guidelines for modifying this repository
When working on scripts or scenes, adhere to these rules:
1. **State Machine Integrity**: Do not bypass the State Machine. Always use `transitioned.emit(state_name, data)` from within a state to switch active states.
2. **Signal Connections**: Check connections in `player.tscn` (like `MaxSlideTimer` timeout connecting to `_on_max_slide_timer_timeout`). If creating timer-dependent actions, connect signals programmatically or within the scene editor.
3. **Velocity Handling**: Note that Godot's `CharacterBody2D.velocity` is updated directly. In states, perform modifications to `player.velocity` followed by `player.move_and_slide()`.
4. **Collision Layers**:
   - Layer 1: Player
   - Layer 2: Ground / Solid Geometry

## Coding Style
- Prioritise readability and simplicity above complexity and abstraction.
    - Prefer writing small functions.
    - Non-trivial booleans should be assigned to meaningful variable names before being used in if statements