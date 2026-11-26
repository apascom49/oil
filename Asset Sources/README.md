# Asset sources

All models are by Quaternius. These files are staged for Godot import. They have not been assembled into scenes.

| Local copy | Upstream source | Distribution |
|---|---|---|
| men/GLB | [Ultimate Modular Men](https://quaternius.com/packs/ultimatemodularcharacters.html) | 11 GLBs without animation clips from the [Quaternius Showcase](https://github.com/trebeljahr/quaternius-showcase/blob/main/LICENSES.md) |
| women/GLB | [Ultimate Modular Women](https://quaternius.com/packs/ultimatemodularwomen.html) | 10 GLBs without animation clips from the same showcase |
| nature/GLB | [Simple Nature](https://quaternius.com/packs/simplenature.html) | 13 converted GLBs from the same showcase |
| buildings/GLB | [Ultimate Buildings](https://quaternius.com/packs/ultimatetexturedbuildings.html) | 9 GLBs from the showcase. The full upstream pack lists 76 models and Google Drive returned a download quota error for the original files. |
| Cars Pack.zip | [Cars](https://quaternius.itch.io/lowpoly-cars) | Creator's itch.io download |
| Farm Buildings Pack.zip | [Farm Buildings](https://quaternius.itch.io/lowpoly-farm-buildings) | Creator's itch.io download |
| Public Transport GLB Pack.zip | [Public Transport](https://quaternius.com/packs/publictransport.html) | [Eclair Assets GLB conversion](https://eclair-assets.itch.io/public-transport-glb-pack-12-free-cc0-3d-models) |
| Work Vehicles | [Pickup Truck](https://poly.pizza/m/qn4grQgHm8) and [Truck](https://poly.pizza/m/cXw6oiFtZ8) | Quaternius GLBs from Poly Pizza |
| Downtown City MegaKit - Standard.zip | [Downtown City MegaKit](https://quaternius.com/packs/downtowncitymegakit.html) | Creator's free Standard edition on itch.io |

The linked pack pages list CC0. Downtown City is best suited to the late-game urban core. Use smaller residential and industrial pieces for the early basin town.

## Models used in the rendered basin

- The workshop uses Kenney’s [City Kit (Industrial)](https://kenney.nl/assets/city-kit-industrial) v2.0 `building-m` with the included Variation B palette (CC0 1.0).
- Construction uses tevy’s [Cement Mixer Truck](https://tevy.dev/models/cement-mixer-truck) and [Road Roller](https://tevy.dev/models/road-roller), both free under CC0 1.0. The game uses v1 LOD2 for both, with their geometry and textures converted to Godot-compatible GLB.
- Town mine track: [Kenney Train Kit](https://kenney.nl/assets/train-kit), CC0 1.0. The underground crew frames were rendered from the two Quaternius worker rigs. The side-view landscapes, cave rock wall, mineral veins, timber supports, lanterns, ore stacks, cart, cutaway silo, side-view track, shaft guide and lift platform are original raster art generated for the game. The landscape textures and separated sprites are in `game/ui/extraction`.
- The miners' hand tool uses Kenney's [CC0 Pickaxe](https://poly.pizza/m/UHZH2OoWCS). The GLB is in `game/models/props/mine-pickaxe.glb`. The two workers' swing frames are rendered with the tool following the right-hand joint.
- The city landmark uses [Grab3D's Mine Entrance](https://grab3d.com/models/buildings/mine-entrance/) in its Light GLB variant (CC0 1.0). The entrance, sleepers, and rails are authored in one model, with the rock surface tinted for the basin.
- Dedicated city ore stores use [Grab3D's Industrial Silo](https://grab3d.com/models/buildings/silo/) in its Light GLB variant (CC0 1.0). The ore hauler uses [tevy's Articulated Dump Truck](https://tevy.dev/models/dump-truck), v1 LOD2 (CC0 1.0), unpacked into Godot-compatible GLB. Workshops collect their inputs with the Quaternius Delivery Truck listed above.

- Roads and intersection use [Downtown City MegaKit Standard](https://quaternius.com/packs/downtowncitymegakit.html).
- River tiles and wheat are from [Kenney Nature Kit](https://kenney.nl/assets/nature-kit), via the [CC0 GLB conversion](https://eclair-assets.itch.io/nature-kit-glb-pack-329-free-cc0-3d-models). The game adjusts the color palette to match the basin.
- The utility pole is [Power Pole by Grab3D](https://grab3d.com/models/city/power-pole/) (CC0).
- The oil pump is [Pump Jack by Gaitkit](https://gaitkit.com/asset/pump-jack), used under its free game asset license.
- The refinery is [Refinery Column Unit by tevy](https://tevy.dev/models/refinery-unit), CC0 1.0, pinned to v2 LOD2 (3,090 triangles).

- The desert and parcel surfaces use Kenney Nature Kit terrain meshes with an in-game palette. Roads use the Downtown City asphalt, sidewalk, marking and intersection models.
- [Grab3D](https://grab3d.com/developers/) CC0 GLBs supply the wheat stalk, corn plant, tilled soil, solar array, construction scaffolding, excavator, generator, fuel tank, refinery chimney and pipe section. The slimmer cable uses the pipe barrel. The service meter combines a battery enclosure panel with a power pole fitting.
- The drill tower comes from [1DesignTool's free Oil Rig model set](https://1designtool.com/3d/models/oil-rig-drill-tower). Early corn stages use Kenney Nature Kit.

The expanded basin uses two stone bridges and detailed palm meshes from Kenney Nature Kit (CC0). The requested [Low Poly City Pack by Boris731](https://skfb.ly/oqxNP) is listed as [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The signed-in browser downloaded the glTF ZIP. Its extracted source and original license are stored in Boris731 Source. The archive contains 88 mesh nodes, 75 materials and no image textures. The full city scene stays in the source folder. Its extracted water, suspension bridge and forest tree meshes are used in the playable map. The selected meshes were separated from the combined scene and rescaled. The water and trees were retinted for the basin.

Credit: The reservoir is based on [Low Poly City Pack](https://skfb.ly/oqxNP) by [Igor Tretyakov / Boris731](https://sketchfab.com/vdv77), licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The school and hospital are the lightweight CC0 [school building](https://grab3d.com/models/buildings/school-building/) and [hospital](https://grab3d.com/models/buildings/hospital/) models by Grab3D. The extraction fence uses Quaternius Farm Buildings. Electrical poles use Grab3D's pole and the wire runs reuse slim imported segment geometry.
Ground materials from ambientCG (CC0): Grass001, Ground102 and Concrete034.

Quaternius [Ultimate Crops Pack](https://quaternius.com/packs/ultimatecrops.html) (CC0) is archived locally as Quaternius Ultimate Crops - GLB.zip with all 102 models. Google Drive's original files returned a quota error, so the archive uses the [CC0 GLB conversions](https://github.com/trebeljahr/quaternius-showcase/tree/main/public/glb/crops_pack). Playable wheat and corn use the four upright growth meshes. The previous Kenney and Grab3D crops remain available in the source collections.


- Wind turbine: tevy, CC0 1.0, v2 LOD2. https://tevy.dev/models/wind-turbine
- Battery rack: 3DAssets.dev, CC0 1.0. Creator discloses AI tools. https://3dassets.dev/assets/off-grid-power-and-controls-battery-rack-e6343be4
- Battery storage building: [Battery Storage Container](https://3dassets.dev/assets/wind-and-solar-energy-farm-battery-storage-container-8b8f8557), 3DAssets.dev, CC0 1.0. Creator discloses AI tools. The game uses the closed unit on a concrete pad, with a muted finish.
