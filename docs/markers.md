# STMarker

[Documentation home](../README.md)

`STMarker` extends `Node2D`. It places a single point in the 2D workspace and
converts its position, rotation, and an exported `height` into a `Transform3D`,
for positioning a 3D node (for example, something you want to spawn) without
drawing or building any geometry of its own.

## Properties and methods

| Member | Default | Purpose |
| --- | --- | --- |
| `position: Vector2` (built-in) | `Vector2.ZERO` | Standard Godot 2D transform; becomes the marker's horizontal 3D origin |
| `rotation: float` (built-in) | `0.0` | Standard Godot 2D transform; becomes the marker's 3D yaw (sign negated, see below) |
| `height: float` | `0.0` | 3D-unit vertical offset; the one custom export, since `Transform2D` has no third axis |
| `geometry_scale` | `32.0` | Drawing units per horizontal 3D unit, same meaning/default as every shaper Data resource's `geometry_scale` |
| `parent_custom_node` | `null` | Output reference node; `null` means the marker itself |
| `parent_sync_position` | `true` | Selects the origin calculation, identical to every shaper (see [Coordinates and building](coordinates-and-building.md)) |
| `get_transform_3d() -> Transform3D` | N/A | Combined position and rotation |
| `get_position_3d() -> Vector3` | N/A | Horizontal origin divided by `geometry_scale`, plus `height` and ancestor container height offsets |
| `get_rotation_3d() -> float` | N/A | Y-axis yaw in radians |

There is no `build()` method, no tool button, and nothing is cached: every
getter recomputes its result from the marker's and its ancestors' current
state each time it is called. Moving, rotating the marker, or changing
`height` is immediately reflected the next time you call a getter — there is
no separate step to trigger.

## Position, rotation, and height

`STMarker` reuses the exact parent/origin rule described in
[Coordinates and building](coordinates-and-building.md) (the `parent_custom_node` /
`parent_sync_position` table and the Node2D/Control/Node3D cases), by calling
`STUtilsHierarchy.get_parent_origin()` with its own `geometry_scale`. There is
no separate drawn point to offset by: the marker's resulting horizontal origin
*is* the 2D point.

```text
position_3d = Vector3(
    origin.x / geometry_scale,
    height + sum(ancestor_container.height_offset),
    origin.y / geometry_scale,
    )
rotation_3d = -(rotation + sum(ancestor_container.rotation))
```

The yaw is negated relative to the raw 2D rotation. [Coordinates and
building](coordinates-and-building.md) rotates 2D points by `R` before mapping
2D X/Y to 3D X/Z; turning that same `R` into a Y-axis `Basis` rotation requires
the opposite sign to keep the marker's facing direction consistent with how
every shaper's own generated geometry rotates.

## Container cascading

Like every shaper, an `STMarker` nested under one or more ancestor
`STContainer` nodes picks up their `height_offset` (added to `height`) and
`rotation` (added to the marker's own `rotation`) automatically, using the
same `STUtilsHierarchy` helpers described in [Containers](containers.md).
Moving or rotating an ancestor container is reflected the next time a getter
is called; there is nothing to rebuild.

## Editor indicator

In the editor, `STMarker` draws (runtime drawing is skipped):

- A small dot at the origin.
- A forward-facing arrow along local `+X`, showing `rotation`. It needs no
  extra redraw logic: content drawn in local space is transformed by the
  node's own transform when rendered, so the arrow turns automatically as you
  rotate the marker.
- A vertical bar and a numeric label showing the exact `height` value. These
  are counter-rotated by `-rotation` inside `_draw()` so they stay upright on
  screen regardless of the marker's own rotation, and are redrawn whenever
  `height` changes (its setter calls `queue_redraw()`).

## Usage example

```gdscript
func spawn_at_marker(marker: STMarker, scene: PackedScene, parent_3d: Node3D) -> Node3D:
	var instance: Node3D = scene.instantiate()
	parent_3d.add_child(instance)
	instance.transform = marker.get_transform_3d()
	return instance
```

Add the marker to the scene tree first; like every shaper, origin and
ancestor offsets depend on tree context.
