# Timber Ridge upgrade · Godot 4.8

[Crossvale interchange](crossvale.png) · [Driving map](explore.png) · [Close-up](detail.png) · [Regional atlas](Timber-Ridge.png) · [Per-route survey](road-survey.csv) · [Game map](world_map.png)

Use **Play Timber Ridge Upgrade.bat** in the CARX folder, or open **upgrade/valley.tscn** in Godot and press F6. The regular launcher and the original project main scene use the base scene. Both versions share the new map renderer and 50 additional routes. The upgrade depends on the original scripts and textures, so keep it in the project.

## Scope and controls

The existing bounds are 6,000 m east and west by 5,400 m north and south of the origin. The playable rectangle is 129.6 km². The brief described 10.7 km north to south. This build keeps the original 10.8 km and its eight circuit anchors. Only Frontier was previously named as a highway. Skyline and South Pines now carry H2 and H3. Juniper Lake and three built settlements were added using the existing map as a guide.

| Key | Destination or action |
|---|---|
| F1 | Red Ridge tunnel approach |
| F2 | Cedar Hollow approach |
| F3 | Juniper Lake Road |
| F4 | Dune Traverse before the first jump |
| F5 | Red Basin |
| F6 | Skyline H2 |
| F7 | Crossvale H4 straight, facing east |
| F8 | Basin Spur river bridge |
| L | Toggle headlights while driving or labels on the map |
| T | Toggle dry and wet conditions |
| M | Open the free-roam map. Click to set GPS, then use Enter for fast travel to the nearest dry road |
| Wheel / drag | Zoom at the pointer / pan |
| L / F / Home | Toggle labels / center on the car / fit the whole map |
| R | Recover on a nearby dry road without changing the GPS destination |
| C / H | Change camera / show driving controls |

## Region changes

[Riverbank](land_river.png) · [Northern highlands](land_upland.png) · [Open grassland](land_prairie.png) · [Woodland trail](land_forest.png) · [Eastern dunes](land_dunes.png)

The two scenes share branching trees, wind-driven grass that bends under the truck, textured rock outcrops and dry brush. The northern slopes use ridged elevation noise, mountain rock faces and conifer groves. River width varies along the channel, with reed beds, stones, silt and moving water. The meadow has small patches of wildflowers. A low-resolution mesh extends the view of the actual terrain beyond the detailed tiles, followed by decorative sky ridges. They do not extend the playable area.

| Region | Changes | Landmark |
|---|---|---|
| Cedar highlands | Timber houses, pitched roofs, fuel canopy, parking and a country link to Frontier. Mixed tree heights, mist and fallen logs extend through the western forest. | Cedar Lookout |
| North and Red Ridge | Summit trail retained. Red Ridge links H2 to Red Basin via hairpins, roadside rails and a rock-covered tunnel. | Summit Beacon |
| Heartland | Crossvale H4, Parkway flyover, four cloverleaf loops, four outer slip roads, existing dirt ford, river spray, resurfaced paths, a Ridge Junction spur and Elk circle. | Ridge Radio |
| West lake | A shallow irregular lake, shoreline plants and a country link between South Pines and Pine Valley Road. | Lake Tower |
| South Pines | H3 follows the southern loop. Juniper Vale has light plaster buildings, blue roofs, sidewalks and parking. | Vale Silo |
| Amber Basin | Warm masonry, a filling station, an east approach and a roundabout at the basin junction. | Amber Stack |
| Sunfire | Dune Traverse, three jump locations, layered sand, blowing particles, dry scrub, rock outcrops and a canyon. Cedar Run has the fourth jump. | Sunfire Spire |

## Road dimensions and slope

See the [four road profiles and build commands](../ROAD-SPLINES.md) and [curve audit](spline-audit.csv).

| Tier | Full width | Steepest sampled grade |
|---|---:|---:|
| H1–H4 | 24 m | 7.98% |
| Rural and mountain asphalt | 14 m | 15.20% |
| Urban and cobblestone | 9 m | 6.75% |
| Dirt trails | 8 m | 30.61% |

The [survey](road-survey.csv) covers 71 centerlines totaling 313.80 km. H4, the Parkway and the eight connecting ramps account for 21.47 km. Red Ridge now uses circular arcs with a sampled minimum centerline radius of 44.3 m. Grade is absolute rise divided by horizontal route distance, sampled at intervals of up to 4 m. Widths are authored values. The road mask has 2 m texels, so rendered edges and surface changes can differ locally. Wet samples count individual positions, not separate crossings. Route lengths include shared or intersecting segments. The river pass counted 16 approach markers, some on adjacent roads.

## Handling

| Surface | Dry multiplier | Wet multiplier |
|---|---:|---:|
| Asphalt | 1.00 | 0.78 |
| Cobblestone | 0.88 | 0.64 |
| Gravel | 0.74 | 0.61 |
| Sand | 0.56 | 0.63 |
| Mud | 0.49 | 0.32 |
| Grass | 0.64 | 0.40 |

These are arcade handling values. They modify steering, acceleration, handbraking and lateral grip. Wet sand has slightly higher grip to suggest compaction. Low-speed assistance helps the truck climb. Wet conditions change the cloud cover, sunlight, surface sheen and fog. There is no rainfall simulation.

## Asset list

- **Map** — backroads.gd provides the additional routes. The satellite.gdshader backdrop combines generated aerial artwork and terrain shading. The coastline beyond the driving bounds is decorative. Road lines and GPS paths use game coordinates.

- **Roads** — [highway](paving_motorway.png), [mountain pass](paving_pass.png), [dirt](paving_trail.png) and [wet surface](paving_rain.png) previews. The shared road_surface.gdshaderinc uses a baked junction mask to interrupt painted lines. Road fittings stream with terrain tiles. The road system includes spline controls, road coverage texture, distance tables, patched asphalt, dashed and solid lines, tyre wear, gravel borders, ruts and shaded drainage strips.
- **Infrastructure** — bridge decks, piers and rails, reflector posts, kilometer boards, guardrails, portal and tunnel shell, two roundabout islands, overhead cables, poles and timber fences.
- **Town kits** — three wall and roof palettes, window panels, doors, awnings, pavements, parking stripes, lamp posts, four pooled local lights, three APEX town stations and four highway stops with lit canopies, pump islands, market fronts and price signs and seven landmark assemblies.
- **Landscape** — procedural hills and dunes, canyon outcrops, tunnel boulders, lake plane, animated river, reeds, grass, dry scrub, logs, ferns, palm fronds, canopy cards and simplified distant tree clusters.
- **Shared assets** — the existing pickup, GPS graph, procedural vegetation meshes, spray particles, foliage atlas and [credited surface textures](../textures/CREDITS.md). No external road layouts or racing-game assets were copied.
- **Upgrade files** — routes.gd controls alignment. terrain.gd handles height, chunk streaming and ground cover. regions.gd builds scenery. valley.gd handles driving and weather. atlas.gd and hud.gd drive navigation. overview.gd renders the atlas. The two shaders control the ground and lake.

## Build and verification order

1. Load the original CARX project and its texture library. Keep the upgrade scene separate.
2. Generate the eight loops, original links, local detours, new links and junction rings. Stamp the shared road mask.
3. Grade the centerlines, blend embankments, shape water and jump locations and cache the terrain grid.
4. Generate bridge decks, the tunnel, town kits, landmark meshes, collision proxies and highway fixtures.
5. Stream terrain in 400 m tiles and near vegetation in 24 m plots. Tree crowns switch to simplified clusters at 650 m. Local fixtures are grouped by area and culled by distance. Road data, the height cache and landmark groups remain resident.
6. Build GPS from the sampled routes, then bind the map, handling, weather and excursion controls.
7. Run the following from the CARX folder to regenerate the survey and images in a graphical Godot session.

~~~powershell
& 'C:\Godot_v4.8-stable_win64_console.exe' --path . --script upgrade/check.gd --resolution 1280x720 --quit-after 800
~~~

The checks cover terrain bounds, pavement and trail coverage, route midpoint connectivity from the start, centerline contacts with registered regional collision proxies, dry paved centerlines, weather switching, jump lift and camera follow. They do not certify every lane or every approach at racing speed.

## Prototype limits

The scene contains original procedural structures. F9 cycles through the four highway stops. Select a gold pump on the world map for GPS directions. Motion blur increases automatically above 54 km/h and fades as you slow down. Fuel stations are scenery, buildings have no interiors, and collision shapes approximate the main structures. Decorative fences and rocks are not all solid. River bridges use a continuous asphalt ribbon aligned to the driving height field, with raised curbs, piers, metal rails and approach boards. The [Basin Spur crossing](bridge_drive.png) is the F8 stop. The lake is shallow. The tunnel is a covered road with a rock shell. The east and west ramp links are at grade. Several original intersections remain, and the network does not simulate traffic. Crossvale is the grade-separated interchange. The tighter H3 bends follow the original course. Jumps use a short vertical impulse. Ditches and tyre ruts use shader detail rather than wheel-deforming terrain.
