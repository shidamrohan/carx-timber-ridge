# CARX road spline specification

The original 129.6 km² Timber Ridge world keeps its existing alignment. These game tuning values use the four requested profiles. The 107 km² reference does not change the world bounds.

| Tier and module | Cross section | Curve and bank targets | Dry / wet grip | Guardrail rule | Merge or intersection angle |
|---|---|---|---|---|---|
| 1 · Divided highway | 24 m total. Six 3 m lanes, 2 m painted median, two 2 m paved shoulders | Radius ≥500 m. Ease bank from 0° to 4° on fast bends | 1.00 / 0.78 | Both bridge edges and outside drops over 3 m. Place rail 0.35 m beyond shoulder. Leave ramps clear | 5–12° on ramps, no direct crossings |
| 2 · Rural and mountain asphalt | 14 m total. Two 3.5 m lanes and two 3.5 m paved verges | Radius ≥35 m. Bank up to 8° inward at hairpins, taper to level at portals and junctions | 1.00 / 0.78 | Bridge edges and exposed mountain bends. Extend 12 m past the hazard, 0.35 m outside pavement | 15–30° for merges, 75–90° for side roads |
| 3 · Urban and cobblestone | 9 m total. Two 3.25 m lanes plus 1.25 m margins. Minimum 6 m vertical tunnel clearance | Level crossings. Use a 6–10 m curb return | 0.88 / 0.64 | Use curbs along streets. Rails only on bridges, retaining walls and drops over 2 m. Keep sidewalks clear | 90° street intersections, 20–30° slip lanes |
| 4 · Dashed dirt trail | 8 m running surface plus 3 m soft run-off each side, 14 m total corridor | Follow grade with uneven noise. Preserve fords and jump shapes | 0.74 / 0.61 on gravel | Keep run-off open. Use outside rails only at cliffs over 4 m and bridge edges. Leave fords and jump landings clear | 20–45° trail forks, 70–90° paved crossings |

Angles measure the smaller angle between centerline tangents. A shallow merge should end parallel to the receiving lane. Guardrail offsets refer to the full paved edge. Grip is a game multiplier. Sand (0.56 / 0.63) and mud (0.49 / 0.32) override gravel in the upgrade.

## Crossvale and exploration

Press **F7** for the west end of the 8 km straight on Crossvale H4. The expressway spans 10.803 km between the Frontier anchors. Crossvale Parkway climbs 7.2 m over H4. Four loop ramps and four outside connectors link the levels. The elevated section has a 15.2% peak grade. H4 stays below 0.4%. The Orchard Lane interchange at (−1575, 50) adds a second 7.2 m overpass with four 287 m slips. Both decks are separated from H4 in GPS routing. The highway run compares the Evo with its level-road performance.

The M map and minimap share 60 m discovery sections. Drive along a section to reveal it. Fast travel does not reveal the intervening roads. Progress is saved locally every few seconds and on normal exit, separately for the two launchers.

| Tier | Unexplored | Driven |
|---|---|---|
| 1 | Heavy gray | Double white |
| 2 | Medium gray | Warm white |
| 3 | Fine gray | Fine white |
| 4 | Dashed charcoal | Dashed orange |

## Implementation

- [Profiles](road_profiles.gd) assign full widths and grip. Each spline stores half-width for road stamping. [Route survey](upgrade/road-survey.csv) lists lengths, nominal widths, grades and wet samples.
- Both scenes use the new widths, surface rendering, and dashed trails on the M map. The upgrade adds weather-dependent handling, soft trail verges, trail height variation and curvature-based banking on Red Ridge up to 8° before terrain interpolation. Its existing tunnel has a posted clearance of 6.5 m. No additional tunnel was built.
- Radius, angle and guardrail rules are design targets for new or revised splines. Rails cover bridge edges, both flyovers, Red Ridge and selected outside highway bends. Trees and solid rocks are excluded from the grass verge, with tighter clearance on protected edges. Existing highway medians remain painted. The road mask uses 2 m cells, with rounded returns at selected junctions. The open-world terrain uses a 10 m grid, so edge alignment and banking are approximate. Separate near-car strips sample dirt profiles at 1 m longitudinal spacing with a finer cross section at the two tyre paths. Highway mode uses a 1 m grid along the road and curvature-based banking on ghat sections.
- [Curve audit](upgrade/spline-audit.csv) samples three points 10 m apart every 5 m along each route. Review flags include junction approaches. A zero design radius means no minimum was specified. H1, H2, H3 and some Tier 2 routes have tight sections. The audit does not validate junction angles or lane-by-lane clearance.

## Loading and regeneration

Both launchers read compressed surface, height and map relief files. Keep the three .bake files in each scene folder. If inputs change or a file is missing, that part is generated at launch. Regenerate both sets from the project folder after editing terrain, routes or profiles. Include *.bake in export filters when packaging.

~~~powershell
& 'C:\Godot_v4.8-stable_win64_console.exe' --headless --path . --script bake_world.gd -- --bake
& 'C:\Godot_v4.8-stable_win64_console.exe' --path . --script bench_view.gd --resolution 1280x720 -- upgrade
~~~

The benchmark measures scene construction through first draw, then waits for the local tile and vegetation queues. It excludes Godot process startup and can vary with driver shader caches. Nine tiles load immediately. Remaining tiles stream one per rendered frame.
