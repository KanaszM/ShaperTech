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
| `Geometry` | `geometry_position_offset: Vector3`, `geometry_scale` — same meaning as every shaper Data resource, used only when seeding the body's starting position |
| `Body` | `mass`, `gravity_scale`, `linear_damp`, `angular_damp`, `physics_material_override`, `freeze`, `lock_rotation`, `continuous_cd`, `can_sleep`, `contact_monitor`, `max_contacts_reported` — applied straight onto the generated `RigidBody3D` on every build |
| `Collision` | `collision_layer`, `collision_mask`, `collision_convex_max_hulls` — applied straight onto the generated `RigidBody3D` (and its descendants' generated collision, see below) on every build |

There is no `geometry_distance` field: unlike the ordinary per-shaper Data
resources, `STRigidContainerData` only needs one non-propagating vertical
seed knob, which `geometry_position_offset.y` already covers. Use the
container's own `height_offset` for a vertical offset that should also
cascade to every descendant shaper.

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
    data.geometry_position_offset.y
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

Harvesting is idempotent: any `CollisionShape3D` already sitting directly on
the shared body from a previous build is removed before the walk above runs,
so calling `build()` any number of times (e.g. the editor "Build" button)
never accumulates duplicate, overlapping collision shapes.

`get_collision()` on a harvested child therefore returns `null` after a build:
its `StaticBody3D` no longer exists. Use `STRigidContainer.get_body()` to
reach the shared `RigidBody3D` and its `CollisionShape3D` children directly
instead.

## Convex collision for nested shapers

Ordinary shapers build their collision as a single `ConcavePolygonShape3D`
(trimesh), which is correct for static-vs-static level geometry but cannot
resolve contact response against another concave shape at all — Godot's
physics engine does not support concave-vs-concave collision. Since a
harvested shape ends up on a moving `RigidBody3D`, leaving it concave caused
the body to silently pass through other, statically built concave geometry
(reported as `solve_static: Collisions between two concave shapes are not
supported`).

To fix this, any shaper whose nearest ancestor is an `STRigidContainer`
automatically builds its collision via `MeshInstance3D
.create_multiple_convex_collisions()` instead, decomposing the mesh into up
to `data.collision_convex_max_hulls` convex pieces (default `8`) rather than
one single enclosing hull — this keeps concave shapes (L-shaped floors,
walls with cut-outs, etc.) reasonably well approximated instead of
over-filled. Shapers with no `STRigidContainer` ancestor are unaffected and
keep using the trimesh path exactly as before. `collision_layer`/
`collision_mask` continue to apply the same way in both cases, and the
harvesting step above needs no special handling either way, since it already
walks and reparents however many `CollisionShape3D` children exist under
each generated `StaticBody3D`.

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
