# STAnchor3D

[Documentation home](../README.md)

`STAnchor3D` extends `Node3D`. It holds one or more manually-authored 3D nodes
(meshes, instances, anything) and, on `build()`, repositions **itself** to
match the current global position, height, rotation, and visibility of its
nearest 2D ancestry. Its children never need their own code: they only ever
carry a local offset relative to the anchor, so they automatically follow
along through Godot's ordinary `Node3D` parent-child transform inheritance.

This solves a specific problem: moving or rebuilding an `STContainer` normally
leaves any manually-placed 3D nodes under it behind, since there is no
automatic 2D-to-3D transform inheritance across that boundary. Nest an
`STAnchor3D` between the container and your manual 3D content, and rebuilding
the container keeps them aligned.

## Properties and methods

| Member | Default | Purpose |
| --- | --- | --- |
| `geometry_scale` | `32.0` | Drawing units per horizontal 3D unit, same meaning/default as every shaper Data resource's `geometry_scale` |
| `build() -> void` / Build button | N/A | Recomputes `position`, `rotation.y`, and `visible` from the current scene-tree context |

Unlike shapers and `STMarker`, `STAnchor3D` has no `parent_custom_node` /
`parent_sync_position` redirection and no fine-tuning offset export: it always
tracks whatever `Node2D` it is actually nested under, with zero extra
position, height, or rotation of its own.

## Position, height, and rotation

```text
position = Vector3(
    nearest_node2d_ancestor.global_position.x / geometry_scale,
    sum(ancestor_container.height_offset),
    nearest_node2d_ancestor.global_position.y / geometry_scale,
    )
rotation.y = -sum(ancestor_container.rotation)
```

The horizontal position comes from the nearest ancestor `Node2D`'s
`global_position`, which already bakes in the entire 2D ancestor chain's
position/rotation/scale via Godot's own transform computation — not just an
`STContainer`'s. Height and yaw instead specifically sum ancestor
`STContainer.height_offset` / `rotation`, the same `STUtilsHierarchy` helpers
every shaper and `STMarker` use (see [Containers](containers.md)). The yaw is
negated for the same reason `STMarker`'s is: see [Coordinates and
building](coordinates-and-building.md) for the sign convention.

If there is no `Node2D` ancestor at all, `build()` does nothing.

## Visibility sync

`build()` also sets `visible = nearest_node2d_ancestor.is_visible_in_tree()`.
If an ancestor `STContainer` (or anything above it) has its built-in `visible`
property turned off, the anchor and every manually-placed 3D node under it are
hidden too. This only happens when `build()` runs — toggling `visible` on a
container after the fact does not retroactively hide anything until you
rebuild, consistent with every shaper's "manual trigger only" building model.

This is unrelated to the transparency an `STContainer` applies to itself at
runtime after building (`modulate = Color.TRANSPARENT`): that only affects 2D
rendering alpha, not the `visible` property, so it does not hide an
`STAnchor3D` on its own.

## Participates in recursive building

Like the four shapers, `STAnchor3D` joins `STContainer`'s recursive build
dispatch: calling `build()` on an ancestor container also rebuilds every
descendant `STAnchor3D`. It also has its own **Build** tool button for
standalone manual triggering.

## Usage example

```gdscript
# Scene tree:
#   Level (STContainer)
#     Anchor (STAnchor3D)
#       Lamp (manually placed MeshInstance3D, offset however you like)

func _on_level_moved() -> void:
	level.position += Vector2(0, -64)
	level.build()  # Anchor, and Lamp along with it, follow automatically.
```

Add the anchor to the scene tree first, nested under the container; like every
shaper, its origin and ancestor offsets depend on tree context.
