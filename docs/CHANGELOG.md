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
