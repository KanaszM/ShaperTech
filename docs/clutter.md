# STClutter

[Documentation home](../README.md)

`STClutter` extends `Polygon2D`. Instead of building a single mesh, it
instances copies of one or more `PackedScene` references at randomized
positions inside the drawn polygon, optionally snapping each instance to the
nearest collision surface below, above, or either. Use it for scattering
rocks, foliage, props, or other repeated 3D objects across an area without
hand-placing every instance.

## Shape and fill

The drawn polygon is the fill area; `fill_margin` insets it
(`STUtilsPolygon.get_offsetted_polygon`) before sampling, so instances stay
clear of the outline's edge. `STClutter` has no `geometry_height` property: it
only has `geometry_distance`, and every instanced node's starting Y position
is placed at:

```text
geometry_distance + geometry_position_offset.y + ancestor container offsets
```

`build()` instances a random total count between `fill_min_count` and
`fill_max_count` (inclusive), picking a uniformly random entry from
`fill_packs` for each instance and a uniformly random point inside the
(margin-inset) polygon for its horizontal position. Entries left empty in
`fill_packs` are ignored; an instanced scene whose root is not a `Node3D` is
discarded. `fill_seed` seeds an internal `RandomNumberGenerator`, so the same
seed, polygon, and settings always reproduce the same fill.

## Snapping

`snap_mode` (`ShaperTech.SnapMode`: `DISABLED`, `BOTTOM`, `TOP`, `BOTH`)
casts a ray from each instance's placed position toward `Vector3.DOWN`,
`Vector3.UP`, or (for `BOTH`) a direction chosen per instance using
`snap_randomness_chance` as the probability of choosing `TOP` over `BOTTOM`.
The ray starts at the instance's position (so snapping is relative to
`geometry_distance`, not world origin or sampled terrain height) and travels
up to `snap_max_detection_range` along `snap_collision_mask`. If nothing is
hit, the instance keeps its originally placed position. When a hit is found
and `snap_align_to_normal` is enabled, the instance's basis is also rotated so
its up axis matches the surface normal.

## Resources

| Resource | Contents |
| --- | --- |
| `STClutterData` | Geometry (distance, rotation, position offset, scale), fill (packs, min/max count, margin, seed), and snap settings |

`STClutter` has no Materials resource: the instanced scenes provide their own
materials.

## Tools and building

STClutter shares the same Offset (Expand/Shrink), Flip, and Preset
(Circle/Rectangle/Torus/Blob) tools as `STPolygon`/`STFloor`/`STTrigger`, all
operating on the drawn polygon before a fill. Changing the polygon, any Data
property, or `fill_packs` still requires a manual `build()` call (directly,
via the tool button, or through an `STContainer`); nothing rebuilds
automatically. Every `build()` call clears and regenerates all instances from
scratch, so they are never saved with the scene.

## Public methods

| Method | Result |
| --- | --- |
| `build() -> void` | Clears previous instances and generates a new randomized fill |
| `get_random_point() -> Vector2` | A random point inside the drawn polygon |
| `get_instances() -> Array[Node3D]` | Currently generated instances |
| `get_pivot() -> Node3D` | `pivot_external` if assigned, otherwise the generated `STPivot3D`, or `null` if pivoting is disabled |
| `static STClutter.get_all_nodes() -> Array[STClutter]` | Every `STClutter` currently in the scene tree |
