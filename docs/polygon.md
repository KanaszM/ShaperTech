# STPolygon

[Documentation home](../README.md)

`STPolygon` extends `Polygon2D`. Its `polygon` points define a closed footprint;
the builder triangulates the top and bottom and connects adjacent outline points
with side faces. Use it for platforms, blocks, and extruded level outlines.

## Inputs and resources

Use at least three points forming a valid triangulatable polygon. Concave simple
outlines can be triangulated; self-intersections and degenerate outlines should
be avoided. Closure is implicit: you do not need to repeat the first point.
There is no general multiple-contour/hole editor in this class.

| Resource | Purpose |
| --- | --- |
| `STPolygonData` | Geometry and collision |
| `STPolygonMaterials` | Top, Bottom, Sides, and per-group overrides |

Missing resources are created during initialization/building.
Build and output-parent settings belong to the node; see
[Coordinates and building](coordinates-and-building.md).

## Height and skew

`geometry_height` defaults to **0.0**. Set it above zero for an extrusion.
The bottom vertices are at local Y `0`; the top vertices are at local Y
`geometry_height`. The mesh's vertical placement is added afterward.

| Property in Data | Effect |
| --- | --- |
| `geometry_skew_top_x` | Shifts the entire top footprint along 3D X |
| `geometry_skew_top_y` | Shifts the entire top footprint along 3D Z |
| `geometry_skew_bottom_x` | Shifts the entire bottom footprint along 3D X |
| `geometry_skew_bottom_y` | Shifts the entire bottom footprint along 3D Z |

All skew defaults to `0.0` and is in 3D units, after drawing-scale conversion.
The `_y` suffix on polygon skew refers to the footprint's second axis, **3D Z**,
not vertical height. Different top and bottom shifts create leaning sides.

`tool_offset_ring_points_top` / `tool_offset_ring_points_bottom` are optional
full alternate outlines (index-aligned with `polygon`) used only by the top or
bottom ring instead of the shared `polygon` outline. They are normally managed
by the Expand/Shrink and Jitter tools (see [Polygon tools](#polygon-tools))
rather than edited by hand; leaving them empty keeps both rings identical to
`polygon`, same as before this feature existed.

## Surface selection

Top, Bottom, and Sides independently select material type, winding, UV tiling,
texture direction, and rotation. Set a group's type to `DISABLED` to omit it.
Use automatic reverse-face handling when you need the builder to account for
polygon winding. Material overrides apply an entire set of surface settings to
selected groups, not just a replacement material.

See [Materials and UVs](materials-and-uvs.md) for the exact rules.

## Polygon tools

The Horizontally/Vertically flip tools and the whole-outline Expand/Shrink
behavior are also available on [STFloor](floor.md). Top/bottom ring
targeting, Jitter, and Subdivide below are STPolygon-only (STFloor has no
top/bottom ring distinction). Expand/Shrink, Flip, Jitter, Subdivide, and
preset **Apply** all call `build()` right after running, so results are
visible immediately; see [Coordinates and building](coordinates-and-building.md).

| Button | Inputs | Result |
| --- | --- | --- |
| Expand | `tool_offset_delta`, `tool_offset_join_type`, ring targeting below | Pushes the targeted outline(s) outward by the absolute delta |
| Shrink | Same | Pushes the targeted outline(s) inward by the absolute delta |
| Horizontally | None | Mirrors local X about the outline's bounding-box center |
| Vertically | None | Mirrors local Y about the outline's bounding-box center |

Offset distance is in drawing units. Join type is a Godot
`Geometry2D.PolyJoinType`, defaulting to `JOIN_SQUARE`.

### Expand/Shrink ring targeting

`tool_offset_target_top` and `tool_offset_target_bottom` select which ring
Expand/Shrink affects:

| `top` | `bottom` | Behavior |
| --- | --- | --- |
| off | off | Whole outline: replaces `polygon` via `Geometry2D.offset_polygon` (Clipper), same as before targeting existed; clears both ring overrides |
| on | off | Offsets only the top ring's current outline (`tool_offset_ring_points_top`, or `polygon` if empty), storing the result back into `tool_offset_ring_points_top` |
| off | on | Same, for `tool_offset_ring_points_bottom` |
| on | on | Treated the same as off/off: whole outline, both ring overrides cleared |

If offsetting produces multiple polygons, only the first result is used. If a
single-ring offset's point count no longer matches `polygon.size()` (can
happen on sharp/concave shapes), that click is silently skipped and the ring
keeps its previous shape. A ring override is a full alternate outline in the
same pre-rotation/pre-scale space as `polygon`; an empty override means that
ring just uses the shared `polygon` outline.

### Jitter

Jitter nudges every vertex of the targeted outline along its own normal by a
random amount, for irregular/organic-looking shapes:

| Export | Effect |
| --- | --- |
| `tool_jitter_min` / `tool_jitter_max` | Random per-vertex push range along each vertex's own normal |
| `tool_jitter_seed` | Seed for the `RandomNumberGenerator` used, for reproducible results |
| `tool_jitter_target_top` / `tool_jitter_target_bottom` | Same ring-targeting rules as Expand/Shrink above |

Large ranges relative to edge length can self-intersect the outline; inspect
the result, especially on narrow or highly concave shapes.

### Subdivide

Subdivide inserts one midpoint vertex into every edge of `polygon` per click
(doubling its point count), giving Jitter finer vertices to work with. Since
this changes `polygon`'s point count, both ring overrides are cleared.

These tools modify `polygon` and/or the ring override arrays, not the
generated mesh directly; the automatic trailing `build()` call reflects the
change immediately. The buttons do not create explicit editor undo/redo
actions.

## Presets

Set `preset_type` (`ShaperTech.PresetType`), fill in its settings, then press
**Apply**. The resulting points replace the outline if there are at least three
(also clearing both ring overrides, since point count changes). Preset
dimensions and `preset_center_point` are in drawing units.

| Preset | Properties | Requirements and behavior |
| --- | --- | --- |
| `NONE` | None | Leaves the current outline unchanged |
| `CIRCLE` | `preset_circle_radius`, `preset_circle_angle_from`, `preset_circle_angle_to`, `preset_circle_detail` | Positive radius, detail at least 3; angles are radians, with `TAU` as default end; starts at the upward direction when the start angle is 0 |
| `RECTANGLE` | `preset_rectangle_size`, `preset_rectangle_corner_radius`, `preset_rectangle_corner_segments` | Both size components positive; radius is clamped to half the smaller size; positive radius enables rounded corners |
| `TORUS` | `preset_torus_radius`, `preset_torus_thickness`, `preset_torus_detail` | Positive radius/thickness, detail at least 3, and radius greater than thickness |
| `BLOB` | `preset_blob_radius`, `preset_blob_radius_variance`, `preset_blob_detail`, `preset_blob_noise_frequency`, `preset_blob_seed` | Positive radius, detail at least 3; a `FastNoiseLite` sampled around a circle perturbs each point's radius by up to `radius_variance`, for an organic rock/blob outline; also available on [STFloor](floor.md) |

A new node's preset dimensions/detail values are zero unless an explicit default
is declared; fill them in before applying. For a full circle, leave
`preset_circle_angle_from = 0` and `preset_circle_angle_to = TAU`.
When the end angle differs from `TAU`, the circle helper also adds the center
point to form a sector.

The torus helper creates a **flat ring outline**, not a curved 3D donut.
Its outer radius is `radius + thickness`; inner radius is `radius - thickness`,
so the radial band width is twice `thickness`. It produces a connected point
sequence for triangulation. Inspect the result: this is not a general hole/CSG
operation.

The blob helper samples noise at `(cos(angle) * radius, sin(angle) * radius)`
for each of `detail` evenly spaced angles, so the result loops seamlessly with
no seam at the start/end. `preset_blob_noise_frequency` controls how quickly
the radius varies around the outline; `preset_blob_seed` reseeds the noise for
a different result with the same other settings.

## Public methods

| Method | Result |
| --- | --- |
| `build() -> void` | Rebuilds output and collision from current settings |
| `get_random_point() -> Vector2` | Samples the local drawn polygon by triangle area; returns zero if no positive area is available |
| `get_collision() -> StaticBody3D` | Currently generated collision body, or `null` if none |
| `get_collision_shape() -> CollisionShape3D` | Currently generated collision shape, or `null` if none |

`get_random_point()` does not require a prior build. Its result has not been
rotated, divided by `geometry_scale`, skewed, or placed in 3D.
`STPolygonData.get_top_position()` returns only
`geometry_distance + geometry_height`, not a final world-space height.
