# STContainer

[Documentation home](../README.md)

`STContainer` extends `Node2D`. It organizes shapers into a recursively built
subtree, positions and tints them using its own built-in `Node2D`/`CanvasItem`
properties, and adds vertical offsets, all without modifying their data
resources. It does not generate a mesh of its own.

## Properties and commands

| Member | Default | Purpose |
| --- | --- | --- |
| `position: Vector2` (built-in) | `Vector2.ZERO` | Standard Godot 2D transform; moves all descendant shapers' authoring origin, same as any other `Node2D` parent |
| `rotation: float` (built-in) | `0.0` | Standard Godot 2D transform; also added to every descendant shaper's `geometry_rotation` so generated geometry rotates to match |
| `modulate: Color` (built-in) | `Color.WHITE` | Tints all descendant shapers' surfaces, blended with their own `_modulate` settings |
| `height_offset: float` | `0.0` | Adds a 3D-unit vertical offset to all descendant shapers |
| `build_on_ready: bool` | `true` | Whether the outermost container builds its subtree on startup |
| `build() -> void` / Build button | N/A | Immediately requests builds throughout the subtree |

`position`, `rotation`, and `modulate` are the regular built-in
`Node2D`/`CanvasItem` properties, not custom exports. `position` cascades to
descendant shapers the normal Godot way: a shaper's `global_position` already
reflects every `Node2D` ancestor's `position`/`rotation`/`scale`, including any
`STContainer` between it and the scene root. `rotation` additionally needs an
explicit cascade, since the conversion code builds geometry from local drawing
points rather than a full authoring transform;
`STUtilsHierarchy.get_container_rotation()` sums every ancestor
`STContainer`'s `rotation` and adds it to each descendant shaper's
`geometry_rotation` at build time. `height_offset` has no built-in equivalent
(there is no third 2D axis), so it remains a dedicated plugin property read
explicitly at build time.

Unlike shaper startup settings, the container's `build_on_ready` is a Boolean.
It does not have separate editor-only/runtime modes.

> **Migration note:** existing scenes that saved an `STContainer` node as type
> `Node` must have that node's type changed to `Node2D` (and `position`
> re-applied if it was previously offset through some other means), since
> Godot requires a saved node's type to match its script's base class.

## Recursive traversal

```text
Level (STContainer, height_offset = 2)
|-- Floor (STFloor, distance = 0)                  -> mesh reference Y = 2
|-- Room (Node)
|   `-- Walls (STWall, distance = 0)               -> mesh reference Y = 2
`-- UpperSection (STContainer, height_offset = 3)
    |-- Landing (STPolygon, distance = 1)          -> mesh reference Y = 6
    `-- Ramp (STSlope, distance = 0)               -> mesh reference Y = 5
```

The traversal passes through ordinary nodes and recognizes Polygon, Floor,
Slope, and Wall shapers. A nested container handles its own descendants.
Shaper children are traversed too, so another shaper nested beneath a shaper is
not excluded.

This follows the actual scene-tree ancestry, not `parent_custom_node`. A shaper
can send its output to a different branch and still receive the offsets of the
containers that contain the authoring node.

## Height arithmetic

For each shaper:

```text
mesh reference Y =
    data.geometry_distance
    + data.geometry_position_offset.y
    + sum(height_offset of every ancestor STContainer)
```

Individual vertex heights are added to that reference. A normal ramp whose
reference Y is `5` and height is `2` has nominal endpoints at `5` and `7`.
Any transforms inherited by the output mesh apply afterward.

Offsets can be positive or negative. They are read from ancestors on **every**
build, including a shaper's own automatic rebuild. A nested container built on
its own still includes its outer containers' offsets. No adjusted height is
written into shared resources.

## Horizontal position

There is no separate X/Z offset mechanism to learn: a shaper's authoring
origin already comes from its own `global_position` (see
[Coordinates and building](coordinates-and-building.md)), and Godot computes
that the normal way for any `Node2D`. Since `STContainer` is a `Node2D`,
moving, rotating, or scaling it moves every descendant shaper's authoring
origin exactly like any other `Node2D` parent would, with no plugin code
involved. Nested containers compose the same way Godot always composes nested
2D transforms.

Editing `height_offset` does not itself trigger a build. Press Build on the
container to update the whole subtree, or allow existing shaper timers to update
their outputs individually.

## Modulate blending

For each surface group on each shaper:

```text
effective modulate =
    group's own _modulate (or Override's, if applied)
    * product(modulate of every ancestor STContainer)
```

`modulate` is the built-in `CanvasItem.modulate` property, so colors combine by
component-wise multiplication, the same rule Godot already uses to cascade
`modulate` through a parent chain when rendering. `Color.WHITE` is the neutral
value, so an unset container `modulate` or group `_modulate` never changes the
result. Nested containers each contribute their own `modulate`, so a shaper
under two containers that both set a tint receives both tints blended
together.

Unlike Godot's own 2D rendering cascade, this blended value is not read live
every frame: meshes are built once, so `get_container_modulate()` walks
ancestor containers explicitly at build time and bakes the result into vertex
colors. Like `height_offset`, this is read from ancestors on every build and
never written into shared resources, so the same material can be reused by
shapers under different containers without side effects.

## Startup precedence

Godot readies child nodes before parents. Every shaper checks for a container
ancestor and skips its own startup build when one exists. Nested containers also
skip their own `_ready()` build when another container is above them.

| Outermost container | Descendant startup settings | Startup outcome |
| --- | --- | --- |
| `build_on_ready = true` | Any | Builds the whole subtree, including nested containers whose flag is false |
| `build_on_ready = false` | Any | No descendant startup builds through these `_ready()` policies |

Calling `build()` manually always builds that subtree, independent of all
`build_on_ready` settings.

The override covers **startup only**. Child `build_mode` and
`build_automatic_interval` still govern their timers once they have been built.
An outer container set to false is not a master pause switch for timers already
running or saved with generated nodes.

## Recommended usage

Use one outer container to control level initialization. Use nested containers
for floors, platforms, or sections that need a common elevation. Keep generated
output under a stable destination rather than moving its authoring nodes or
changing output parents after generation.

Use manual builds while making a large batch of edits, then rebuild the
container once. If automatic editor rebuilding is useful, choose an interval
appropriate to the number and complexity of shapers.
