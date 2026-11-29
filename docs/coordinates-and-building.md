# Coordinates and building

[Documentation home](../README.md)

## From drawing space to 3D

![Drawing X and Y map to horizontal 3D X and Z, with height on 3D Y](images/coordinate-mapping.svg)

Drawing coordinates describe the horizontal footprint:

| Input | Output |
| --- | --- |
| 2D X | 3D X |
| 2D Y | 3D Z |
| Geometry height/profile | 3D Y |

Let `S` be `geometry_scale`, `R` the rotation from `geometry_rotation` plus the
sum of ancestor `STContainer.rotation`, `p` a local polygon or line point, and
`O` the selected authoring origin:

```text
horizontal_point = (O + Vector2(offset.x, offset.z) + R * p) / S
mesh_y = geometry_distance + offset.y + sum(ancestor_container.height_offset)
```

Here `offset` is `geometry_position_offset`. Wall points are cached before division
by `S`, but their mesh vertices use the same horizontal conversion.

`geometry_scale` must be positive and defaults to `32.0`. Increasing it makes the
same drawn footprint smaller. Heights and slope width are already in 3D units:
they are **not** divided by this scale.

## Shared geometry settings

These settings live in each shaper's **Data** resource:

| Property | Default | Meaning |
| --- | --- | --- |
| `geometry_distance` | `0.0` | Vertical placement of the shape's reference plane |
| `geometry_rotation` | `0.0` | Rotation in degrees of local drawing points before conversion |
| `geometry_position_offset` | `Vector3.ZERO` | X/Z offsets before scale division; Y offset in 3D units |
| `geometry_sync_visibility` | `true` | Copies authoring visibility when building; also handles visibility notifications in the editor |
| `geometry_scale` | `32.0` | Drawing units per horizontal 3D unit |

For a desired horizontal move of 2 units at the default scale, use an X or Z
geometry offset of `64`, not `2`. For a vertical move of 2 units, use Y offset
`2`, distance `2`, or a container height offset of `2`.

Node2D rotation and scale on the shaper itself are not applied as a complete
authoring transform by the conversion code; use `geometry_rotation` and the
explicit geometry controls for predictable local output. An ancestor
`STContainer`'s `rotation` is the one exception: it is added to
`geometry_rotation` for every descendant shaper, so rotating a container also
rotates the generated geometry's orientation, not just its position.

## Parent and origin

The following settings belong to the shaper **node**, not its data resource:

| Property | Default | Meaning |
| --- | --- | --- |
| `parent_custom_node` | `null` | Output destination; `null` means the shaper itself |
| `parent_sync_position` | `true` | Selects the origin calculation described below |

With position synchronization disabled, `O` is the shaper's `global_position`.
With it enabled:

| Output parent's type | Origin `O` |
| --- | --- |
| `Node2D` | Output parent's 2D global position |
| `Control` | Output parent's 2D global position |
| `Node3D` | Shaper's 2D global position plus output parent's global X/Z divided by `S` |
| Other `Node` | Shaper's 2D global position |

The Node3D case has an additional scale division inside the origin calculation;
the final horizontal conversion still divides the entire result by `S`.
This is the current placement rule, not a general world-to-local transform.
The output parent's own 3D transforms also affect its mesh children.

Start with an identity-transform output parent. If you want each shaper's own
2D position to drive placement under a shared output parent, consider disabling
`parent_sync_position`. Rebuild after changing parent settings. Changing output
parents after generated nodes already exist is not a relocation workflow:
recreate/clean up the generated nodes deliberately rather than expecting a build
to reparent them automatically.

## Building

All four shaper nodes build only on demand: call `build()` directly, press the
node's **Build** tool button in the inspector, or let an ancestor
`STContainer.build()` call it for you. Nothing builds automatically on
`_ready()`, on a timer, or in response to a property change.
[Containers](containers.md) covers `STContainer.build_on_ready`, the only
automatic-build option in the library.

On `STPolygon` and `STFloor`, the Expand/Shrink, Flip, Jitter, Subdivide
(STPolygon only), and preset **Apply** tool buttons also call `build()`
themselves right after running, so their effect is visible immediately. This
is still a direct result of pressing a button, not an automatic rebuild.

## Generated output

Each shaper manages an `STMesh` (`MeshInstance3D`). Its stored `shaper`
reference associates it with the authoring node, allowing several shapers to
use one output parent.

On each build, mesh surfaces are reconstructed from the current inputs. Treat
this node as generated output, not as the place to make permanent manual edits.
Generated nodes are added immediately (never deferred) and are never given
scene ownership, so they never appear in the editor's Scene tree or get saved
with the scene; a build always starts from scratch on the next run.

## Collision

All data resource classes expose:

| Property | Default | Purpose |
| --- | --- | --- |
| `collision_enabled` | `false` | Generates a static triangle-mesh collision body |
| `collision_enabled_in_editor` | `false` | Also permits generation while editing |
| `collision_layer` | `1` | Physics layer bitmask |
| `collision_mask` | `1` | Physics mask bitmask |

The builder creates a `StaticBody3D` and `CollisionShape3D` below the mesh, using
`Mesh.create_trimesh_shape()`. This is static, concave mesh collision, not a convex
or dynamic-body representation.

Collision comes from **emitted mesh surfaces**, not from a separate sealed volume.
Disabled faces do not contribute triangles. A transparent surface can still
contribute collision because it still exists in the mesh.

Every collision update first removes existing direct `StaticBody3D` children from
the generated mesh. Disabling collision and rebuilding therefore clears previous
collision. Do not put unrelated bodies under a generated `STMesh`.
Runtime visibility changes do not disable physics; manage collision separately.
