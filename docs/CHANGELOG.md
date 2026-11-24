# Changelog

[Documentation home](../README.md)

## [Unreleased]

- Fixed generated collision nodes (`StaticBody3D`/`CollisionShape3D`) not
  appearing or persisting in the editor: they now receive scene ownership
  under the same condition as the generated mesh/timer nodes
  (`build_nodes_in_editor` enabled), instead of always staying unowned.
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
