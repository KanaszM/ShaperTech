# STRigidContainer

[Documentation home](../README.md)

`STRigidContainer` extends `Node2D`. Like `STContainer`, it recursively builds
the shapers nested under it, but instead of leaving each shaper's generated
mesh/collision under its own resolved parent, it forces every direct
pivot-eligible child onto a single generated `RigidBody3D`
(`STRigidBody3D`) and harvests their generated collision onto that same body.
The result is one physics-simulated rigid object built from any mix of
shapers — useful for crates, rubble, doors on hinges, or anything else meant
to move under `RigidBody3D` physics or be pushed around at runtime.

`STContainer` and `STRigidContainer` are independent sibling classes; neither
extends the other. Use `STContainer` for static, non-physical groups and
`STRigidContainer` when the assembled result needs to be a single
`RigidBody3D`.

## Properties and methods

| Member | Default | Purpose |
| --- | --- | --- |
| `height_offset: float` | `0.0` | Adds a 3D-unit vertical offset, same meaning as `STContainer.height_offset` |
| `build_on_ready: bool` | `true` | Whether the container builds its subtree on startup |
| `data: STRigidContainerData` | auto-created | One-time position seed, `RigidBody3D` tunables, and collision layer/mask |
| `build() -> void` / Build button | N/A | Builds (or rebuilds) the generated body, its children, and harvested collision |
| `get_body() -> RigidBody3D` | N/A | Returns the generated `STRigidBody3D`, or `null` before the first `build()` |

`position` and `rotation` are the regular built-in `Node2D` properties. They
only matter for **seeding** the body's starting transform (see below) — once
the body exists, Godot's physics engine owns its position and rotation, and
moving the `STRigidContainer` node itself after that has no further effect.

## `STRigidContainerData`

| Group | Fields |
| --- | --- |
| `Geometry` | `geometry_distance`, `geometry_position_offset: Vector3`, `geometry_scale` — same meaning as every shaper Data resource, used only when seeding the body's starting position |
| `Body` | `mass`, `gravity_scale`, `linear_damp`, `angular_damp`, `physics_material_override`, `freeze`, `lock_rotation`, `continuous_cd`, `can_sleep`, `contact_monitor`, `max_contacts_reported` — applied straight onto the generated `RigidBody3D` on every build |
| `Collision` | `collision_layer`, `collision_mask` — applied straight onto the generated `RigidBody3D` on every build |

Unlike `STFloorData`/`STTriggerData`, there is no `geometry_rotation` field:
the container's own built-in `Node2D.rotation` already serves that role when
seeding the body (see below).

## One-time position seed, every-build properties

The generated body's starting position and rotation are computed only once,
the first time `build()` creates it:

```text
origin = global_position + Vector2(
    data.geometry_position_offset.x, data.geometry_position_offset.z
    )
body.position = Vector3(
    origin.x / data.geometry_scale,
    data.geometry_distance + data.geometry_position_offset.y
        + height_offset + sum(ancestor STContainer/STRigidContainer height_offset),
    origin.y / data.geometry_scale,
    )
body.rotation.y = -(rotation + sum(ancestor STContainer/STRigidContainer rotation))
```

This uses the same `STUtilsHierarchy` ancestor-offset helpers as every shaper
(see [Containers](containers.md)), so an `STRigidContainer` nested under an
`STContainer` still starts at the right height and yaw. Rebuilding afterward
never re-seeds this transform, so physics motion, an `AnimationPlayer`, or a
script moving the body is never overwritten by a later `build()` call. Only
`Body` and `Collision` fields from `data` are reapplied on every build, since
those are configuration, not transform.

## Forced pivot and collision harvesting

Every direct pivot-eligible child (`STPolygon`, `STSlope`, `STWall`,
`STFloor`, `STTrigger`, `STTerrain`) is built with its `pivot_external` forced
to the generated body, overriding whatever that child's own
`pivot_enabled`/`pivot_external` settings are. Their generated meshes and
`STArea` triggers end up parented directly under the body, so they move with
it through ordinary Godot parent-child transform inheritance — no extra code
is needed for `STTrigger`'s `Area3D` to follow along.

Because a `CollisionShape3D` only affects physics when it shares a body with
its `RigidBody3D`/`StaticBody3D`/`Area3D` parent, generated collision needs to
move from each child's own `StaticBody3D` wrapper onto the shared body. After
every build, `STRigidContainer` walks the body's subtree, finds every
generated `StaticBody3D`, reparents its `CollisionShape3D` children onto the
body (preserving their world transform), and frees the now-empty
`StaticBody3D` wrappers.

A nested `STContainer` or `STRigidContainer` child is built independently
instead (it manages its own pivot and, if it is itself an
`STRigidContainer`, its own body), so its output is never pulled into the
harvest.

`get_collision()` on a harvested child therefore returns `null` after a build:
its `StaticBody3D` no longer exists. Use `STRigidContainer.get_body()` to
reach the shared `RigidBody3D` and its `CollisionShape3D` children directly
instead.

## Runtime transparency

Like `STContainer`, once a build finishes outside the editor
(`not Engine.is_editor_hint()`), the container sets its own
`modulate = Color.TRANSPARENT`. The 2D polygons/lines used for authoring are
only meant to be seen and edited in the editor; the generated 3D body is the
actual runtime representation.

## Usage example

```gdscript
# Scene tree:
#   Crate (STRigidContainer)
#     Body (STPolygon)   <- becomes part of the shared RigidBody3D
#     Lid (STPolygon)    <- also parented under the same shared body

func _ready() -> void:
	var crate: STRigidContainer = $Crate
	crate.build()
	crate.get_body().apply_central_impulse(Vector3.UP * 4.0)
```
