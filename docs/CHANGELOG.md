# Changelog

[Documentation home](../README.md)

## [Unreleased]

- Fixed `STRigidContainer` accumulating duplicate, overlapping
  `CollisionShape3D` nodes directly on its generated `RigidBody3D` across
  repeated `build()` calls (e.g. pressing the editor "Build" tool button more
  than once), which caused the body to jitter/oscillate even at rest on a
  flat surface. `_harvest_collision_shapes()` now clears any previously
  harvested shapes before re-harvesting, making it safe to call `build()` any
  number of times. See [Rigid containers](rigid-containers.md).
- Fixed `STRigidContainer` objects passing through other statically built
  geometry (with a `solve_static: Collisions between two concave shapes are
  not supported` warning): any shaper nested under an `STRigidContainer` now
  builds its collision via `MeshInstance3D.create_multiple_convex_collisions()`
  (convex decomposition, up to a new `STRigidContainerData
  .collision_convex_max_hulls` field, default `8`) instead of a single
  concave trimesh shape, since Godot's physics cannot resolve collision
  between two concave shapes. Shapers outside an `STRigidContainer` are
  unaffected. Also removed `STRigidContainerData.geometry_distance`, which
  was redundant with `geometry_position_offset.y` (both only ever affected
  the generated body's own seed height, never propagating to descendants);
  use `geometry_position_offset.y` instead. See
  [Rigid containers](rigid-containers.md).
- Added `STRigidContainer`, a new `Node2D`-based sibling to `STContainer` that
  recursively builds its descendant shapers onto a single generated,
  physics-simulated `RigidBody3D` (`STRigidBody3D`), forcing their pivot and
  harvesting their generated `StaticBody3D` collision onto that shared body.
  Added its `STRigidContainerData` resource (one-time position/rotation seed,
  `RigidBody3D` tunables, collision layer/mask) and a new `get_body()` getter.
  `STContainer`'s former private `_build_children()` is now the shared static
  `STUtilsNodes.build_children()`, used by both container classes. See
  [Rigid containers](rigid-containers.md).
- Added elevation-based texture blending to `STTerrain`: a new "Top Blend"
  group on `STTerrainMaterials` (`top_blend_enabled`, `top_blend_layers`,
  `top_blend_smoothness`) and a new `STTerrainBlendLayer` resource (`texture`,
  `height_threshold`, `tile_scale`) let the terrain surface smoothly blend up
  to `ShaperTech.MAX_TERRAIN_BLEND_LAYERS` (8) textures based on each vertex's
  normalized elevation sample, via a new `st_terrain_blend.gdshader`. Falls
  back to the existing single `top_material` path when disabled or empty.
  `STUtilsMesh.add_triangle`/`add_quad` gained optional trailing `aux_uv0..
  aux_uv3` parameters (backward compatible) to carry the elevation sample into
  the mesh's UV2 channel for the shader to read. See
  [Terrain](terrain.md#elevation-texture-blending).
- Added `STTerrain`, a new `Sprite2D`-based shaper that builds a 3D heightmap
  grid from an assigned noise or image texture, plus its `STTerrainData`
  (starting height, height scale, grid resolution, collision) and
  `STTerrainMaterials` (Top-only) resources. Unlike every other shaper,
  `STTerrain` reads its own node's native `rotation`/`scale`/`skew` directly
  instead of custom Data-resource fields, since `Sprite2D` has no bespoke
  point-editing tool to decouple from the transform gizmo — this gives a
  WYSIWYG footprint matching exactly what is drawn in the 2D editor. Sampling
  uses `Noise.get_noise_2d()` directly for a `NoiseTexture2D` (synchronous,
  but an approximation of its rendered preview), or an `Image`'s red channel
  for any other texture. `STContainer._build_children()` now also dispatches
  to and pivot-cascades into `STTerrain`. See [Terrain](terrain.md).
- Fixed the Expand/Shrink offset tool on `STPolygon`, `STFloor`, and
  `STTrigger` almost never applying: `Geometry2D.offset_polygon` (Clipper)
  essentially never preserves the outline's point count, which the tools
  relied on for validation, so most clicks were silently rejected.
  `STUtilsPolygon.get_offsetted_polygon()` now instead pushes every vertex
  along its own vertex normal by the offset distance (the same technique
  already used by Jitter), which always preserves point count by
  construction. The now-unused `tool_offset_join_type` export has been
  removed from all three classes.
- Replaced scattered magic numbers and strings across all four shapers,
  `STMarker`, `STContainer`, `STAnchor3D`, and their shared `utils/` helpers
  with named constants on `ShaperTech` (for example `MIN_POLYGON_POINTS`,
  `MIN_WALL_POINTS`, `SLOPE_POINT_COUNT`, `TRIANGLE_INDEX_COUNT`,
  `MIN_GEOMETRY_SCALE`/`MAX_GEOMETRY_SCALE`, the `ICON_TOOL_*` tool-button
  icon names, `ERROR_GEOMETRY_SCALE_MUST_BE_POSITIVE`, and the `STMarker`
  drawing constants). This is an internal, non-behavioral cleanup; no public
  API or defaults changed.
- Added `STAnchor3D`, a `Node3D` class meant to hold manually-authored 3D
  nodes under an `STContainer`. On `build()` it repositions and re-shows
  itself to match its nearest `Node2D` ancestor's global position plus the
  usual ancestor `STContainer` height offset/rotation cascade (and hides
  itself if that ancestor is not visible in tree), so its children follow
  along automatically via ordinary `Node3D` parent-child transform
  inheritance instead of being left behind when the container moves or
  rebuilds. It joins `STContainer`'s recursive build dispatch and has its own
  **Build** tool button. Added a new `STUtilsHierarchy.get_node2d_ancestor()`
  helper to support it. See [Anchors 3D](anchors-3d.md).
- Added `STMarker`, a `Node2D` class that converts its own position/rotation
  plus a new `height` export into a `Transform3D` (`get_transform_3d()`,
  `get_position_3d()`, `get_rotation_3d()`), for positioning external 3D nodes
  (for example, spawning something) from a 2D-placed marker. It reuses the
  same parent/origin and container-cascading rules as every shaper, has no
  `build()` step or caching (getters are always computed live), and draws an
  editor-only indicator for its rotation and height. See
  [Markers](markers.md).
- Removed automated build triggering from all four shapers: `build_on_ready`,
  `build_mode`, `build_automatic_interval`, `build_nodes_in_editor`, and
  `build_nodes_deferred` are gone, along with the `STTimer` class they used.
  Shapers now build only when `build()` is called explicitly, via script or
  the node's **Build** tool button. `STContainer.build_on_ready` is unchanged
  and remains the only automatic-build option in the library.
- Removed editor scene ownership from all generated nodes (mesh, collision
  body, collision shape): they are always added as plain immediate children
  and are never saved with the scene, in the editor or at runtime.
- Removed `call_deferred` usage from node/collision creation; generated nodes
  are always added to the tree immediately, so callers no longer need to wait
  a frame (or disable deferral) before reading them back.
- Added a `_modulate` tint color option to every material group (and the
  Override group) across all four shaper materials resources.
- Fixed `_modulate` having no visible effect: the builder now automatically
  enables `vertex_color_use_as_albedo` on a duplicate of the resolved
  `BaseMaterial3D` when a non-white tint is set, instead of requiring the
  material to already read vertex colors.
- Added `STContainer.modulate`, a tint `Color` applied recursively to all
  descendant shapers. It blends (multiplies) with each shaper's own
  `_modulate` settings, and with every ancestor container's `modulate` when
  containers are nested.
- Changed `STContainer` to extend `Node2D` instead of `Node`, so it now uses
  the built-in `CanvasItem.modulate` property instead of a custom export, and
  its built-in `position`/`rotation`/`scale` move all descendant shapers'
  authoring origin the normal Godot way (no plugin code involved). Existing
  scenes with an `STContainer` node saved as type `Node` must have that node's
  type changed to `Node2D`.
- Reorganized `STUtils` into a new `utils/` directory, split by concern into
  `STUtilsHierarchy`, `STUtilsNodes`, `STUtilsMaterials`, `STUtilsMesh`,
  `STUtilsPolygon`, and `STUtilsPresets`. There is no longer a single
  `STUtils` class; every call site now calls the relevant `STUtilsXxx` class
  directly instead of through a shared facade.
- Added `get_collision() -> StaticBody3D` to all four shapers (`STPolygon`,
  `STFloor`, `STSlope`, `STWall`), returning the currently generated
  collision body (or `null` if none exists), so collision can be enabled or
  disabled on demand without requiring a full rebuild.
- Added `get_collision_shape() -> CollisionShape3D` to all four shapers, a
  shortcut for the generated collision body's `CollisionShape3D` child (or
  `null` if none exists), since `StaticBody3D` itself has no `disabled`
  property to toggle.
- Fixed shapers ignoring an ancestor `STContainer`'s `rotation`: generated
  geometry's position already followed container rotation, but its
  orientation did not. `STContainer.rotation` is now added to
  `geometry_rotation` for every descendant shaper via a new
  `STUtilsHierarchy.get_container_rotation()` helper.
- Added top/bottom ring targeting to `STPolygon`'s Expand/Shrink tool: new
  `tool_offset_target_top`/`_bottom` bools restrict offsetting to one ring's
  outline instead of the whole polygon; checking both (or neither) falls back
  to the original whole-outline `Geometry2D.offset_polygon` behavior. A
  targeted ring's offset outline is stored in new `tool_offset_ring_points_top`/
  `tool_offset_ring_points_bottom` exports (index-aligned alternates to
  `polygon`, used only by that ring); a single-ring offset is skipped if its
  point count would no longer match `polygon.size()`. Added
  `STUtilsPolygon.get_polygon_centroid()` and `get_vertex_normal()` helpers.
- Added a Jitter tool to `STPolygon` (`tool_jitter_min`/`_max`/`_seed`,
  `tool_jitter_target_top`/`_bottom`, **Apply** button): nudges every vertex
  of the targeted outline along its own normal by a random amount, for
  irregular/organic shapes. Reuses the same ring-targeting rules and storage
  as Expand/Shrink. Added `STUtilsPolygon.get_jittered_polygon()`.
- Added a Subdivide tool to `STPolygon` (**Apply** button): inserts one
  midpoint vertex into every edge of `polygon` per click, doubling its point
  count and clearing both ring overrides. Added
  `STUtilsPolygon.get_subdivided_polygon()`.
- Added a `BLOB` preset type (`ShaperTech.PresetType`) to both `STPolygon` and
  `STFloor`: a noise-perturbed circular outline using new `preset_blob_radius`,
  `preset_blob_radius_variance`, `preset_blob_detail`,
  `preset_blob_noise_frequency`, and `preset_blob_seed` exports. Added
  `STUtilsPresets.get_blob_points()`, sampling a `FastNoiseLite` around a unit
  circle for a seamless, organic rock/blob shape.
- `STPolygon`'s and `STFloor`'s Expand/Shrink, Flip, Jitter (STPolygon only),
  and preset **Apply** tool buttons now call `build()` themselves right after
  running, so the effect is visible immediately instead of requiring a
  separate manual **Build** press. See
  [Coordinates and building](coordinates-and-building.md) and
  [STPolygon](polygon.md#polygon-tools).
