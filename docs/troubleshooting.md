# Troubleshooting

[Documentation home](../README.md)

## Nothing appears in 3D

Check the input and trigger before changing materials:

| Check | Expected |
| --- | --- |
| Polygon/Floor points | At least three valid, nondegenerate outline points |
| Slope points | Exactly two distinct points |
| Wall points | Two or more, without unintended zero-length segments |
| Geometry scale | Greater than zero |
| Polygon height | Positive if you expect a block; default is zero |
| Material types | At least one relevant group is not DISABLED |
| Slope flags | Exterior or inward-face flags enabled for the desired group |
| Build trigger | Press Build (tool button or `build()` call); nothing builds automatically |
| Runtime view | A camera that sees the generated location and suitable lighting |

An invalid build resets cached geometry and can clear previous visible output;
it does not preserve the previous successful shape as a fallback.

## Visible in the editor, missing when running

Generated mesh and collision nodes are never owned/saved: they only exist for
the current editor or game session. Nothing builds at runtime unless something
calls `build()` there too.

Shapers never build on their own at startup; only `STContainer.build_on_ready`
(or your own script) can trigger a build when the scene enters the tree.
Check the **outermost** container's `build_on_ready`. If it is false, no
descendant startup builds are requested by these classes.

## A surface vanishes from one side

Check culling and triangle winding. Polygon/Floor groups support automatic
winding handling. Reverse the appropriate group if needed. Slope inward-face
flags explicitly emit reversed triangles. Wall Front and Back are separate
surface groups, and a floor's top and bottom have opposite winding.

Changing UV rotation will not fix face culling.

## The shape is offset, too small, or rotated unexpectedly

At scale `32`, drawing-space offsets of `32` move horizontally by one unit, while
height values are already in 3D units. Verify that geometry offset X/Z and Y have
not been treated as identical units.

Check `parent_custom_node`, `parent_sync_position`, ancestor container offsets,
and inherited output-parent transforms. Start with identity transforms. A
shaper's own Node2D rotation/scale is not converted as a complete transform,
but an ancestor `STContainer`'s `rotation` is added to `geometry_rotation`
automatically.

The [coordinate guide](coordinates-and-building.md) documents the exact origin
branches, including the Node3D-parent scale behavior.

## A marker's indicator is missing, or a spawned object doesn't match it

`STMarker`'s rotation/height indicator only draws in the editor; it is skipped
entirely at runtime (`Engine.is_editor_hint()`), by design, not a bug.

If a 3D node you positioned with `get_transform_3d()` doesn't match where the
marker's indicator points, check that you read the transform *after* adding the
marker to the scene tree (origin and ancestor offsets depend on tree context),
and that you didn't cache the `Transform3D` somewhere and reuse it after moving
the marker: there is no `build()` step here, so every call recomputes from
current state, but a value you stored earlier does not update itself.
[Markers](markers.md) covers the exact formula, including the rotation-sign
relationship between the marker's 2D rotation and the resulting 3D yaw.

## A manually-placed 3D node doesn't follow its container

Check that it is actually parented under an `STAnchor3D`, not directly under
the `STContainer` or some other plain `Node3D`: only an `STAnchor3D` repositions
itself to match its nearest `Node2D` ancestor. Then check that `build()` ran
after the move — on the anchor directly, its own **Build** tool button, or
through an ancestor container's `build()`, which rebuilds every descendant
`STAnchor3D` recursively. Moving the container alone does not retroactively
move anything; there is no automatic 2D-to-3D transform inheritance.

If it should also hide with the container, check that the container's
built-in `visible` property (not its post-build runtime transparency) is what
changed, and that `build()` ran afterward: `STAnchor3D` only copies
`is_visible_in_tree()` from its nearest `Node2D` ancestor during `build()`,
it does not track it continuously. [Anchors 3D](anchors-3d.md) covers this in
full.

## Textures stretch, restart, or do not repeat

Use `*_tile_horizontal` and `*_tile_vertical` on the correct material group, then
rebuild. Overrides can replace those group values. Direction is normalized; it
does not control density. Rotation occurs after projection.

The wall restarts its UV origin per segment. Polygon sides normalize against the
whole perimeter. A slope uses separate left/right arc lengths. These mappings
are intentionally not one universal unwrap. Ensure your material/shader sampler
supports repeating UVs when tiling.

## A transparent material looks completely invisible

The `TRANSPARENT` enum selects the bundled zero-alpha material. For visible
translucency, use `SOLID` with your own transparent Godot material.
Use `DISABLED` to remove triangles entirely, including their contribution to
generated collision.

## A corner ramp has an open end

The normal-mode front closure uses Sides settings. The far end uses Back, which
defaults to disabled. The flat face uses Bottom, also disabled by default.
Enable the required groups; an override does not replace these enable flags.

For flipped ramps, the flat face is at the high level. This is not the same
volume as a normal ramp with its points reversed. Negative curve values can also
overshoot nominal height. Review the [slope guide](slope.md).

## Flickering or seams

Avoid overlapping flat floors and duplicate geometry at the same elevation.
A flipped slope with both corner factors `1` collapses its volume; slope and
flat faces can coincide. A zero-height polygon likewise has coincident caps.

Nonzero wall Y skew applies per segment and can create different heights where
segments meet. Slope corners can create twisted quads, whose triangulation
diagonal is visible under some lighting. These are geometry properties, not
texture-filtering problems.

## Collision is absent or persists

Enable `collision_enabled`, and enable `collision_enabled_in_editor` when checking
inside the editor. Rebuild after changing either setting.
Generated collision uses the emitted surfaces and a static concave mesh; it is
not a dynamic/convex solid.

Generated `StaticBody3D`/`CollisionShape3D` nodes are added as immediate
children of the mesh and are never owned or saved with the scene, same as the
mesh node itself: collision works in the running editor/game session but is
regenerated on every build, never persisted.
Rebuilding with collision disabled removes generated direct static bodies.
Hiding a mesh does not disable physics.

## One edit changes several shapes

Check whether nodes share the same Data or Materials resource. Make it unique
or duplicate it before modifying values that should vary independently.
Containers add offsets without modifying those resources.

## Generated nodes appear late, accumulate, or stay in an old branch

Generated nodes are added immediately during `build()`, so they are available
as soon as it returns; match nodes by `STMesh.shaper` rather than assuming the
first child mesh belongs to a particular shaper.

Changing the custom parent is not an automatic move/cleanup operation. Generated
nodes are cached and reused; recreate/clean up the affected generated nodes
deliberately if changing destinations. Nodes placed under a separate custom
parent are not children of the authoring shaper and do not automatically share
its lifetime. When deleting such a shaper, clean up its external generated mesh
too.

## Large scenes rebuild slowly

Batch edits before rebuilding, then build the container once rather than per
shaper. Reduce curve segments/preset detail when the added geometry is not
needed. Disable unused surface groups and inward faces, and avoid generating
editor collision unless useful.

Every build regenerates surfaces and replaces collision; it is not an
incremental vertex update or a background geometry job.

## Imports, UIDs, or custom icons are missing

Keep the resource folder and `.uid` sidecars when copying the library. Let Godot
complete its filesystem scan and imports. If the folder was relocated, check
explicit resource paths as well as UID resolution. Do not copy only the scripts
and expect their preloaded default resources to exist.
