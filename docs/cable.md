# STCable

[Documentation home](../README.md)

`STCable` extends `Line2D`. Exactly two points define its two anchors. The
builder sweeps a round tube along the sagging centerline between them,
optionally animated by a GPU wind shader. It does not accept more than two
points and does not triangulate an arbitrary path like `STWall`.

## Shape and placement

Unlike every other two-point shaper, a cable's endpoints can sit at
independent heights: `geometry_height_start` and `geometry_height_end` are
each added on top of the shared `geometry_distance` baseline, so a single
`STCable` can span, for example, a ground anchor to a wall-mounted anchor at
a different height, without reversing point order implying anything about
which end is "up". There is no `geometry_reverse_points`; point order only
affects longitudinal UV direction and wind phase, not height.

Horizontal placement, rotation, and scale resolution match `STSlope`/`STWall`:
`geometry_position_offset`, `geometry_rotation`, ancestor
`STContainer` height offset/rotation/modulate cascades, and division by
`geometry_scale` all apply the same way.

## Sag

The centerline is sampled at `geometry_tube_segments` (clamped to at least 1)
evenly spaced steps `t` from `0` to `1`. At each step:

```text
height(t) = lerp(geometry_height_start, geometry_height_end, t)
	- geometry_sag * sin(t * PI)
```

`sin(t * PI)` is zero at both anchors and peaks at the midpoint, giving a
smooth parabolic-like droop that vanishes exactly at `t = 0` and `t = 1`
regardless of how different the two endpoint heights are. `geometry_sag` is a
pure vertical (local -Y) offset; it does not change horizontal placement.

## Tube cross-section

Each sampled centerline point is expanded into a ring of `geometry_tube_sides`
points (clamped to at least `ShaperTech.MIN_CABLE_SIDES`, 3) around a fixed
radius `geometry_tube_radius`. The ring's circular cross-section always lies
in the plane spanned by one **constant** horizontal axis (perpendicular to the
overall start-to-end horizontal direction, computed once) and world up —
**not** a per-sample tangent/Frenet frame that rotates along the curve.

This is a deliberate simplification: because a cable's radius is tiny
relative to its length, the difference from a properly twist-minimizing frame
is visually indistinguishable, and the fixed-axis approach entirely avoids
frame-flipping/degeneracy edge cases on a perfectly vertical cable (where a
tangent-derived horizontal axis would be undefined). If you need a tube that
visibly twists along a strongly curved or spiraling path, `STCable` is not the
right tool.

Enable `geometry_tube_caps_enabled` (default `true`) to close both tube ends
with a triangle fan; disable it for an open tube, for example when both ends
are hidden inside connected geometry.

If the tube renders inside-out or invisible from outside, toggle
**Materials > Cable > Reverse Faces Mode** to `Enabled` — the same escape
hatch every other shaper exposes for this exact class of winding ambiguity.

## UVs

The whole tube is treated as one unrolled flat strip, continuously across the
full span (like `STSlope`, not reset per segment like `STWall`): the U axis is
accumulated centerline distance from the start anchor, and the V axis is the
angular fraction around the circumference times `TAU * geometry_tube_radius`.
This reuses `STUtilsMaterials.get_rotated_uv()` directly; see
[Materials and UVs](materials-and-uvs.md) for the shared tile/direction/
rotation controls `STCableMaterials`'s single `Cable` group exposes.

## Wind sway

When `geometry_wind_enabled` is `true` (the default), the resolved `Cable`
material is wrapped in a `ShaderMaterial` (`st_cable_wind.gdshader`) instead of
being used directly. This is a **GPU vertex-shader animation**, not a per-frame
CPU rebuild: `build()` still only runs once, and the sway happens every frame
for free in the vertex shader using the engine's own `TIME`.

The shader reads a per-vertex sway weight baked into `UV2.x` during the build
— the exact same `sin(t * PI)` weight used for sag, so the sway (like the sag)
vanishes exactly at both anchors and peaks at the midpoint — and displaces each
vertex along `geometry_wind_direction` (normalized in script, treated as a
local-space direction since generated `STMesh` nodes are only ever translated,
never rotated or scaled):

```text
sway = (sin(TIME * speed + phase) + sin(TIME * speed * 2.7 + phase * 1.3) * turbulence)
	* geometry_wind_strength * sway_weight
```

`phase` is derived from each vertex's own local position, so parallel cables
placed at different positions do not sway in perfect unison. `geometry_wind_
strength`, `geometry_wind_speed`, and `geometry_wind_turbulence` (a secondary,
faster "gust" layer mixed into the primary sway) control the effect; set
`geometry_wind_enabled` to `false` to use the resolved material directly, with
no animation and no shader indirection.

The wind shader extracts `albedo_color`/`albedo_texture` from the resolved
material when it is a `BaseMaterial3D`, falling back to a cached 1x1 white
texture otherwise — so swapping in the wind shader does not require a
specially authored material, but any feature beyond albedo (normal maps,
roughness, rim, etc.) on the original material is not reproduced while wind
sway is enabled.

## Collision default

`collision_enabled` defaults to `false` on `STCableData`, unlike every other
shaper's `true` default. A thin swaying tube is an unusual thing to collide
with by default, and a static trimesh collider cannot track per-frame GPU
vertex-shader sway in the first place — the generated collision shape always
reflects the un-swayed, built-time centerline. Enable it explicitly if you
want collision anyway (accepting that mismatch while wind is active), for
example with wind disabled or at low strength.

## Resources

| Resource | Contents |
| --- | --- |
| `STCableData` | Distance, independent per-point heights, sag, rotation, position offset, visibility, scale, tube radius/sides/segments/caps, wind settings, collision (disabled by default) |
| `STCableMaterials` | Cable settings only |

Unlike the other shapers' Materials resources, `STCableMaterials` has a single
Cable group only, matching `STTerrainMaterials`; there is no Bottom or
Override group.

## Public methods

| Method | Result |
| --- | --- |
| `build() -> void` | Rebuilds the tube, its wind material, and its collision |
| `get_centerline_points() -> PackedVector3Array` | Local 3D centerline samples from the most recent build, excluding `_mesh.position` placement |
| `get_collision() -> StaticBody3D` | Currently generated collision body, or `null` if none |
| `get_collision_shape() -> CollisionShape3D` | Currently generated collision shape, or `null` if none |
| `get_pivot() -> Node3D` | `pivot_external` if assigned, otherwise the generated `STPivot3D`, or `null` if pivoting is disabled |
| `STCableData.get_top_position() -> float` | `geometry_distance + max(geometry_height_start, geometry_height_end) + geometry_tube_radius` |
