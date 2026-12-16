# Architecture and integration reference

[Documentation home](../README.md)

This page describes the current implementation for integrations and maintenance.
For normal editor usage, start with [Getting started](getting-started.md).

## Class responsibilities

| Class | Base | Responsibility |
| --- | --- | --- |
| `ShaperTech` | Implicit `RefCounted` | Shared enums, default resources, numeric thresholds, and the build method name |
| `STUtilsHierarchy` | Implicit `RefCounted` | Static container-ancestry and parent-origin helpers |
| `STUtilsNodes` | Implicit `RefCounted` | Static generated-node/collision lifecycle helpers |
| `STUtilsMaterials` | Implicit `RefCounted` | Static material resolution and UV helpers |
| `STUtilsMesh` | Implicit `RefCounted` | Static surface/mesh-building helpers |
| `STUtilsPolygon` | Implicit `RefCounted` | Static polygon math helpers |
| `STUtilsPresets` | Implicit `RefCounted` | Static preset shape point generators |
| `STContainer` | `Node2D` | Recursive build dispatch, startup ownership, and position/modulate cascading |
| `STMarker` | `Node2D` | Live 2D-to-3D transform conversion for positioning external 3D nodes |
| `STAnchor3D` | `Node3D` | Syncs its own transform and visibility to its nearest 2D ancestry, so manually-placed 3D children follow along |
| `STPolygon` | `Polygon2D` | Extruded polygon generation and polygon-editing tools |
| `STFloor` | `Polygon2D` | Flat polygon generation and polygon-editing tools |
| `STSlope` | `Line2D` | Two-point profile/width generation and footprint preview |
| `STWall` | `Line2D` | Polyline surface generation |
| `STTerrain` | `Sprite2D` | Heightmap grid generation from a noise or image texture |
| `STCable` | `Line2D` | Two-point sagging tube generation with optional GPU wind-sway shading |
| `STClutter` | `Polygon2D` | Randomized 3D node scattering across a drawn polygon area, with optional raycast snapping |
| `STPolygonData` | `Resource` | Polygon geometry and collision settings |
| `STFloorData` | `Resource` | Floor geometry and collision settings |
| `STSlopeData` | `Resource` | Slope geometry, curve, corners, and collision settings |
| `STWallData` | `Resource` | Wall geometry, skew, and collision settings |
| `STTerrainData` | `Resource` | Terrain starting height, height scale, grid resolution, and collision settings |
| `STCableData` | `Resource` | Cable geometry (independent per-point heights, sag), tube, wind, and collision settings (collision disabled by default) |
| `STClutterData` | `Resource` | Clutter fill packs, min/max count, margin, seed, and snap settings; no height, no Materials resource |
| `STPolygonMaterials` | `Resource` | Top, Bottom, Sides settings and override resolution |
| `STFloorMaterials` | `Resource` | Top, Bottom settings and override resolution |
| `STSlopeMaterials` | `Resource` | Slope, Sides, Back, Bottom settings and visibility flags |
| `STWallMaterials` | `Resource` | Front, Back settings and override resolution |
| `STTerrainMaterials` | `Resource` | Top-only settings; no Bottom or Override group |
| `STCableMaterials` | `Resource` | Cable-only settings; no Bottom or Override group |
| `STMesh` | `MeshInstance3D` | Generated mesh node with stored `shaper: Node2D` association |
| `STPivot3D` | `Node3D` | Generated, animation-safe transform handle inserted between a shaper's output and its parent |

The shapers are independent concrete classes, not subclasses of a common custom
shaper base. Shared static logic lives in the `utils/` helper classes (see
[Utility classes reference](#utility-classes-reference)) while each shaper
retains its own ordered build stages.

All classes have custom SVG class icons under `resources/icons`. Tool buttons
use built-in editor-theme icon names through `@export_tool_button`.

## Data flow

```mermaid
flowchart LR
    A["2D polygon or line points"] --> D["Shaper build()"]
    B["Data resource: geometry and collision"] --> D
    C["Materials resource: faces and UVs"] --> D
    E["Ancestor containers: height offsets"] --> D
    D --> F["Converted points / profile"]
    F --> G["SurfaceTool triangles, UVs, normals, tangents"]
    G --> H["ArrayMesh on STMesh"]
    H --> I["Optional static trimesh collision"]
```

If a Markdown viewer does not render Mermaid, the pipeline is:
2D points plus resources and ancestor offsets enter `build()`, geometry and UVs
become `SurfaceTool` triangles, those form an `ArrayMesh`, and optional static
collision is derived from that mesh.

## Build stages

Each shaper resets its previous calculated arrays and mesh references, then:

1. Initializes missing Data and Materials resources.
2. Selects the output parent and calculates the horizontal origin.
3. Creates/reuses its mesh node.
4. Validates input and calculates transformed geometry.
5. Emits each enabled material group into its own surface work.
6. Assigns the resulting mesh, vertical placement, and visibility.
7. Replaces generated collision according to current settings.

Polygon and Floor use `Geometry2D.triangulate_polygon`.
Slope samples its two edges at the configured subdivisions.
Wall builds each adjacent point pair independently.
Terrain samples one elevation per grid vertex (directly from a `Noise`
resource, or from a decompressed `Image`'s red channel) and emits one quad
per grid cell, instead of triangulating a drawn outline.
Cable samples its sagging centerline at even `t` steps between its two
(independently heighted) endpoints, expands each sample into a tube ring, and
optionally swaps in a `ShaderMaterial` that animates wind sway on the GPU
every frame, instead of rebuilding geometry per frame.

STUtilsMesh surface completion skips empty vertex arrays, generates normals and
tangents, and commits to the target ArrayMesh. Its triangle helper omits
exactly zero-area triangles. This is not a general repair system for invalid
or nearly degenerate input.

## Utility classes reference

Static methods are grouped here by purpose. Read the source signatures before
using these lower-level integration helpers; the public shaper methods are a
simpler interface for normal usage.

Each `utils/` file declares its own `class_name`, and call sites call that
class directly (for example `STUtilsMaterials.get_uv(...)`,
`STUtilsMesh.add_triangle(...)`) — there is no shared `STUtils` umbrella class.

| Class | File | Methods |
| --- | --- | --- |
| `STUtilsHierarchy` | `utils/st_utils_hierarchy.gd` | `has_container_ancestor`, `get_container_height_offset`, `get_mesh_height_offset`, `get_container_modulate`, `get_container_rotation`, `get_parent_origin`, `get_node2d_ancestor` |
| `STUtilsNodes` | `utils/st_utils_nodes.gd` | `add_generated_node`, `add_generated_collision_node`, `update_mesh_node`, `update_collision`, `get_collision`, `get_collision_shape`, `build_children` |
| `STUtilsMaterials` | `utils/st_utils_materials.gd` | `get_material`, `get_modulated_material`, `get_reverse_faces`, `get_polygon_reverse_faces`, `get_uv`, `get_rotated_uv`, `rotate_uv` |
| `STUtilsMesh` | `utils/st_utils_mesh.gd` | `add_triangle`, `add_quad`, `finish_surface` |
| `STUtilsPolygon` | `utils/st_utils_polygon.gd` | `get_triangle_area`, `get_triangle_point`, `get_random_polygon_point`, `get_offsetted_polygon`, `get_flipped_polygon`, `get_merged_polygon`, `get_clipped_polygon` |
| `STUtilsPresets` | `utils/st_utils_presets.gd` | `get_circle_points`, `get_rectangle_points`, `get_torus_points` |

`get_triangle_point` and `get_random_polygon_point` accept an optional
trailing `rng: RandomNumberGenerator` argument. When omitted, they fall back
to the global random functions; `STClutter` passes its own seeded instance for
reproducible fills.

Generated node helpers look for matching `shaper` references under the selected
parent when the cached reference is invalid. Generated mesh and collision nodes
(`StaticBody3D` and `CollisionShape3D`) are added as immediate children and are
never given scene ownership, so they never appear in the editor's Scene tree
and are never saved with the scene.

These helpers are not a scene-wide registry. They do not migrate output when
a custom parent changes or remove external output when its authoring node is
deleted.

## Animation pivots

`STWall`, `STFloor`, `STPolygon`, `STSlope`, `STTrigger`, `STTerrain`,
`STCable`, and `STClutter` each expose an opt-in `Pivot` export group (`pivot_enabled`,
`pivot_external`) and a `get_pivot()` getter.
When `pivot_external` is assigned, generated output is parented under that node
instead of the shaper's own resolved parent; otherwise, when `pivot_enabled` is
`true`, a found-or-created `STPivot3D` serves the same role. A pivot's own
transform is never reset by `build()`, so external code (an `AnimationPlayer` or
`Tween`) can move, rotate, or scale it at any time without fighting a rebuild.
Leaving both settings at their defaults keeps the resolved parent identical to
the pre-pivot behavior. `STContainer` can cascade one `pivot_shared_node` to the
direct pivot-eligible children it builds, so a multi-shaper assembly (for
example a door built from a frame, slab, and handle) can share a single
animatable pivot.

## Resource and lifecycle boundaries

Parent configuration lives on nodes; geometry and collision live on
Data resources; surface selection and UVs live on Materials resources.
Shared resources are not mutated by container offsets.

Property changes are not wired to resource `changed` signals for rebuilding.
Calling `build()` explicitly (directly, via the tool button, or through an
`STContainer`) is the only update mechanism.
Editor visibility notifications synchronize mesh visibility when enabled;
runtime visibility is copied during builds, not continuously guaranteed by
these notification handlers.

The library depends on Godot classes and resources inside this folder, not the
legacy game shapers or game-specific globals. It still has UID preloads and an
explicit `res://ShaperTech` texture path, so physical extraction must preserve or
update resource references. The library does not provide a demo project,
EditorPlugin, exporter, runtime camera, or lighting rig.
