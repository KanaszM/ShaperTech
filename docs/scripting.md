# Scripting

[Documentation home](../README.md)

ShaperTech classes register through `class_name`; no autoload is required.
Use the same node/data/material properties from GDScript as from the inspector.

## Build an existing subtree

Attach this script to a `Node` with an `STContainer` child named `Shapers`.
Set that container's `build_on_ready` to `false` in the inspector if this script
should be the only startup build:

```gdscript
extends Node

@onready var shapers: STContainer = $Shapers

func _ready() -> void:
	shapers.build()
```

Always add authoring nodes to the scene tree before calling `build()`. Origin
and ancestor offsets depend on tree context.

## Create a platform at runtime

Attach this example to an otherwise empty `Node3D` scene. Add a camera and light
separately. The output destination has an identity transform so placement is easy
to reason about.

```gdscript
extends Node3D

func _ready() -> void:
	var geometry_root: Node3D = Node3D.new()
	geometry_root.name = "Geometry"
	add_child(geometry_root)

	var container: STContainer = STContainer.new()
	container.name = "Shapers"
	container.build_on_ready = false
	container.height_offset = 1.0
	add_child(container)

	var platform: STPolygon = STPolygon.new()
	platform.name = "Platform"
	platform.polygon = PackedVector2Array([
		Vector2(0, 0), Vector2(128, 0),
		Vector2(128, 64), Vector2(0, 64),
	])
	platform.data = STPolygonData.new()
	platform.data.geometry_height = 2.0
	platform.data.collision_enabled = true
	platform.materials = STPolygonMaterials.new()
	platform.materials.top_reverse_faces_mode = ShaperTech.MaterialReverseFacesMode.AUTOMATIC
	platform.materials.bottom_reverse_faces_mode = ShaperTech.MaterialReverseFacesMode.AUTOMATIC
	platform.materials.sides_reverse_faces_mode = ShaperTech.MaterialReverseFacesMode.AUTOMATIC
	platform.parent_custom_node = geometry_root
	platform.parent_sync_position = false
	container.add_child(platform)

	container.build()
```

The resulting footprint is 4 by 2 units, with a bottom at Y `1` and top at Y `3`.
Mesh-node addition happens immediately inside `build()`; there is no startup
build or deferred step to account for.

## Configure a ramp

This is a method you can add to a scene script. Pass an in-tree parent:

```gdscript
func add_corner_ramp(authoring_parent: Node, output_parent: Node3D) -> STSlope:
	var ramp: STSlope = STSlope.new()
	ramp.points = PackedVector2Array([Vector2(0, 0), Vector2(128, 0)])
	ramp.data = STSlopeData.new()
	ramp.data.geometry_width = 2.0
	ramp.data.geometry_height = 2.0
	ramp.data.geometry_corner_left = 0.75
	ramp.data.geometry_corner_right = 0.0
	ramp.data.geometry_curve_value = 0.5
	ramp.data.geometry_curve_segments = 16
	ramp.materials = STSlopeMaterials.new()
	ramp.materials.back_enabled = true
	ramp.materials.bottom_enabled = true
	ramp.parent_custom_node = output_parent
	ramp.parent_sync_position = false
	authoring_parent.add_child(ramp)
	ramp.build()
	return ramp
```

## Position a 3D node with a marker

`STMarker` is not a shaper: it has no `build()` step and generates no mesh. Its
getters are always computed live from the marker's and its ancestors' current
state, so there is nothing to call before reading them:

```gdscript
func spawn_at_marker(marker: STMarker, scene: PackedScene, parent_3d: Node3D) -> Node3D:
	var instance: Node3D = scene.instantiate()
	parent_3d.add_child(instance)
	instance.transform = marker.get_transform_3d()
	return instance
```

Add the marker to the scene tree before reading its transform; origin and
ancestor offsets depend on tree context, exactly like the shapers.
[Markers](markers.md) covers the position/rotation/height formula in full.

## Keep a manually placed 3D node in sync with a container

`STAnchor3D` is not a shaper either: it generates no mesh, and its `build()`
only moves and shows/hides itself, never its children. Parent your own 3D
content under it once, then rebuild the anchor (or its ancestor container)
whenever the container moves:

```gdscript
func _ready() -> void:
	var anchor: STAnchor3D = STAnchor3D.new()
	level_container.add_child(anchor)  # level_container is an STContainer.

	var lamp: MeshInstance3D = preload("res://props/lamp.tscn").instantiate()
	anchor.add_child(lamp)

	level_container.build()  # Positions anchor; lamp follows as its child.
```

[Anchors 3D](anchors-3d.md) covers the position/height/rotation formula and the
visibility-sync rule in full.

## Change values and rebuild

Data/material resources can be shared between nodes. Mutating a shared resource
changes what every referencing shaper will read on its next build. For an
independent edit, make the resource unique in the inspector or duplicate it:

```gdscript
func raise_platform(platform: STPolygon, new_height: float) -> void:
	platform.data = platform.data.duplicate() as STPolygonData
	platform.data.geometry_height = new_height
	platform.build()
```

This example assumes `data` has already been initialized. For a newly constructed
node, assign a new data resource first. Duplicating the outer resource does not
necessarily duplicate every nested material/texture; choose deep duplication
deliberately if those must be independent too.

Node-owned Parent settings remain independent even when resources are shared.
There is no automatic rebuilding to configure: call `build()` again whenever
you want the change reflected.

## Read generated output

There is no public mesh getter. When necessary, inspect the output parent and
match the mesh's `shaper` reference:

```gdscript
func find_platform_mesh(platform: STPolygon) -> STMesh:
	var output_parent: Node = platform.parent_custom_node

	if output_parent == null:
		output_parent = platform

	for child: Node in output_parent.get_children():
		if child is STMesh and (child as STMesh).shaper == platform:
			return child as STMesh

	return null
```

Generated nodes are added immediately during `build()`, so the mesh is already
in the tree by the time `build()` returns; no waiting is required.

## Public shaper API

| Class | Method | Coordinate/result contract |
| --- | --- | --- |
| All four shapers | `build() -> void` | Recreates current output; does not return a mesh |
| `STContainer` | `build() -> void` | Builds its descendants recursively |
| `STRigidContainer` | `build() -> void` | Builds its descendants recursively onto a shared, generated `RigidBody3D` |
| `STRigidContainer` | `get_body() -> RigidBody3D` | The generated, physics-simulated body, or `null` before the first build |
| All four shapers | `get_collision() -> StaticBody3D` | Currently generated collision body, or `null` if none exists |
| All four shapers | `get_collision_shape() -> CollisionShape3D` | Currently generated collision shape, or `null` if none exists |
| `STPolygon`, `STFloor` | `get_random_point() -> Vector2` | Local drawn point, sampled by polygon area; zero if unusable |
| `STSlope` | `get_polygon_points() -> PackedVector2Array` | Last-built local rectangular footprint, four points |
| `STSlope` | `get_polygon_border() -> PackedVector2Array` | Same footprint, closed with a fifth point |
| `STWall` | `get_calculated_points() -> PackedVector2Array` | Last-built rotated/offset points before scale division |
| `STTerrain` | `build() -> void` | Rebuilds the heightmap grid; has no `get_random_point()` |
| All data classes | `get_top_position() -> float` | Distance plus nominal height, or distance alone for Floor; starting height plus height scale for Terrain |

`get_collision()` returns whatever `StaticBody3D` currently exists under the
generated mesh node, independent of whether collision is enabled; use it to
toggle collision on demand (for example, via `get_collision_shape().disabled`
or by zeroing its `collision_layer`/`collision_mask`) without calling
`build()`. `get_collision_shape()` is a shortcut for the body's
`CollisionShape3D` child, since `StaticBody3D` itself has no `disabled`
property.
Returns `null` before the first build, or whenever `data.collision_enabled`
(or its in-editor counterpart) was off during the last build.

A shaper built under an `STRigidContainer` also returns `null` from
`get_collision()` after a build: its `StaticBody3D` is harvested and freed, and
its `CollisionShape3D` is moved onto the container's shared `RigidBody3D`
instead. Use `STRigidContainer.get_body()` to reach it.
[Rigid containers](rigid-containers.md) covers this in full.

`STMarker` is not one of the four shapers and has no `build()` step:

| Class | Method | Coordinate/result contract |
| --- | --- | --- |
| `STMarker` | `get_transform_3d() -> Transform3D` | Always computed live from current node/ancestor state |
| `STMarker` | `get_position_3d() -> Vector3` | Horizontal origin divided by `geometry_scale`, plus `height` and ancestor offsets |
| `STMarker` | `get_rotation_3d() -> float` | Y-axis yaw in radians, negated relative to the raw 2D rotation |

`STAnchor3D` generates no mesh either, and its one method mutates itself
rather than returning a value:

| Class | Method | Coordinate/result contract |
| --- | --- | --- |
| `STAnchor3D` | `build() -> void` | Sets its own `position`/`rotation.y`/`visible` from its nearest `Node2D` ancestor and ancestor `STContainer` offsets; does nothing if there is no `Node2D` ancestor |

The top-position getters exclude container offsets, geometry Y offset, output
transforms, wall skew, and curve overshoot. They are not world-height queries.

To convert a Polygon/Floor random point to the unskewed horizontal mesh space,
use the same origin calculation as the builder, then geometry rotation/offset
and scale division. Finally use the actual mesh transform for world placement.
Do not pass the raw point directly as a world X/Z position. See
[Coordinates and building](coordinates-and-building.md) for the formula.

## Materials resource getters

Each material resource supplies `get_<group>_material()`,
`get_<group>_reverse_faces_mode()`, `get_<group>_rotation()`,
`get_<group>_tile_horizontal()`, `get_<group>_tile_vertical()`, and
`get_<group>_texture_direction()` for its surface groups.
These getters resolve overrides; the material getter can return null.

## Global enums and defaults

Enums live on `ShaperTech`:

| Enum | Values, in declaration order |
| --- | --- |
| `PresetType` | `NONE`, `CIRCLE`, `RECTANGLE`, `TORUS` |
| `MaterialType` | `SOLID`, `TRANSPARENT`, `DISABLED` |
| `MaterialReverseFacesMode` | `DISABLED`, `ENABLED`, `AUTOMATIC` |

Common constants are `DEFAULT_GEOMETRY_SCALE = 32.0` and collision layer/mask
defaults of `1`. Use enum names rather than saving assumptions about integer
positions in scripts.
