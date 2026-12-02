# STTerrain

[Documentation home](../README.md)

`STTerrain` extends `Sprite2D`. It turns the assigned `texture` into a 3D
heightmap grid: each sampled pixel (or, for a `NoiseTexture2D`, each directly
sampled noise value) becomes one vertex's elevation. Use it for ground terrain
driven by a noise texture or any other greyscale-like image, rather than a
hand-drawn outline.

## A deliberate exception to the rest of the module

Every other shaper ignores its own node's native `rotation`/`scale`/`skew` in
favor of custom `geometry_rotation`-style fields, because each one has its own
bespoke point-editing tool fully decoupled from the transform gizmo.
`Sprite2D` has no such tool: the sprite's rectangle, as positioned, rotated,
and scaled in the 2D editor (honoring `centered`, `offset`, `region_rect`, and
`flip_h`/`flip_v`), **is** the footprint STTerrain builds in 3D. Translation
still goes through the same `parent_custom_node`/`parent_sync_position`
mechanism as every other shaper; only rotation/scale/skew are read directly
from the node instead of from the Data resource.

## Shape and placement

Assign a `texture` before building; `STTerrain` has no fallback shape and logs
an error and skips the build if none is set. The grid spans the sprite's own
drawn rectangle, subdivided into `grid_resolution_x` by `grid_resolution_z`
cells (so `(grid_resolution_x + 1) * (grid_resolution_z + 1)` vertices). Each
vertex's elevation is:

```text
geometry_starting_height + sample * geometry_height_scale
	+ geometry_position_offset.y + ancestor container offsets
```

where `sample` is normalized to roughly `0.0..1.0`. Horizontal placement and
scale division match every other shaper: divide by `geometry_scale` to convert
drawing pixels to 3D meters.

## Noise sampling

When `texture` is a `NoiseTexture2D`, STTerrain samples its assigned `Noise`
resource directly with `Noise.get_noise_2d()`, remapped from `-1..1` to
`0..1`. This is synchronous and does not depend on the texture's own
background image generation having finished, but it does **not** reproduce
`NoiseTexture2D`'s internal normalization, `seamless` blending, or color-ramp
remapping pixel-for-pixel — the built terrain closely resembles, but is not
mathematically identical to, the texture's rendered preview when those
options are used.

For any other `Texture2D`, STTerrain instead reads a decompressed `Image` from
the texture and samples the red channel per vertex. This path requires
`texture.get_image()` to succeed; some procedural or viewport textures cannot
provide image data, in which case the build logs an error and stops.

## Resources

| Resource | Contents |
| --- | --- |
| `STTerrainData` | Starting height, height scale, position offset, visibility, scale, grid resolution, collision |
| `STTerrainMaterials` | Top settings only |

Defaults include starting height `0`, height scale `10`, grid resolution
`32`x`32`, scale `32`, synchronized visibility enabled, and collision enabled.

Unlike the other shapers' Materials resources, `STTerrainMaterials` has a
single Top group only; a heightmap has exactly one continuous surface, so
there is no Bottom or Override group to configure. See
[Materials and UVs](materials-and-uvs.md) for the shared tiling/direction/
rotation/winding controls this group still exposes.

## Elevation texture blending

The Top Blend group (`top_blend_enabled`, `top_blend_layers`,
`top_blend_smoothness`) lets the terrain surface smoothly transition between
several textures based on each vertex's normalized elevation sample, instead
of a single flat `top_material`. This is useful for a water/sand/grass/rock/
snow-style gradient driven directly by the same noise or image data used to
build the grid.

Each entry in `top_blend_layers` is an `STTerrainBlendLayer` resource:

| Property | Meaning |
| --- | --- |
| `texture` | The layer's albedo texture |
| `height_threshold` | Normalized elevation (`0.0..1.0`, before `geometry_height_scale`/`geometry_starting_height`) where this layer is fully opaque |
| `tile_scale` | Extra per-layer UV tiling multiplier, applied on top of the Top group's own tile/direction/rotation settings |

Blending is enabled only when `top_blend_enabled` is `true` **and**
`top_blend_layers` is non-empty (`STTerrainMaterials.is_top_blend_enabled()`);
otherwise the terrain falls back to the single `top_material` exactly as
before. Up to `ShaperTech.MAX_TERRAIN_BLEND_LAYERS` (8) layers are supported;
assigning more logs a warning and ignores the extras rather than failing the
build. At each vertex, every layer's weight falls off with `smoothstep` as the
elevation sample moves away from that layer's `height_threshold`, scaled by
`top_blend_smoothness`; the weights are normalized so they sum to `1.0`
(nearest layer wins outright if every weight would otherwise be ~`0`), then
the layer textures are sampled and combined using those weights. `top_modulate`
(and any ancestor container modulate) still multiplies the final blended
color, same as the flat-material path.

This first pass is intentionally scoped to albedo-only blending with a single
shared `top_blend_smoothness` for every layer — not per-layer smoothness —
since combining arbitrary full material/shader pipelines (normal maps,
roughness, etc.) generically isn't practical with one shared shader pass.

## Tools and building

STTerrain has no Expand/Shrink, Flip, or preset tools: the texture is the only
shape input, so none of the point-manipulation tools used by the polygon/line
shapers apply. Changing the texture, any Data/Materials property, or the
node's own Transform still requires a manual `build()` call (directly, via the
tool button, or through an `STContainer`); nothing rebuilds automatically.

## Collision and overlap

Collision is generated from the grid's triangles via a static trimesh shape,
identical in mechanism to every other shaper. A high grid resolution produces
a correspondingly detailed (and more expensive) collision mesh; lower
`grid_resolution_x`/`grid_resolution_z` if collision generation becomes slow.

## Public methods

| Method | Result |
| --- | --- |
| `build() -> void` | Rebuilds the terrain grid and its collision |
| `get_collision() -> StaticBody3D` | Currently generated collision body, or `null` if none |
| `get_collision_shape() -> CollisionShape3D` | Currently generated collision shape, or `null` if none |
| `get_pivot() -> Node3D` | `pivot_external` if assigned, otherwise the generated `STPivot3D`, or `null` if pivoting is disabled |
| `STTerrainData.get_top_position() -> float` | `geometry_starting_height + geometry_height_scale` |

The data height getter excludes geometry offsets, container offsets, and scene
transforms, matching the other shapers' `get_top_position()` convention.
