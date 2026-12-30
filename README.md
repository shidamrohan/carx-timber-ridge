# CARX · Timber Ridge

An open-world off-road driving game built in Godot 4. Explore **129.6 km²** of forest, grassland, mountain passes and dunes. Set your own GPS destination or leave the road and follow the river.

![Driving past Westfield Fuel on the Crossvale highway](upgrade/fuel_preview.png)

## Start driving

Use **Godot 4.8 Standard** with the GL Compatibility renderer. The project uses GDScript and includes its textures.

1. Clone this repository and import `project.godot` in Godot.
2. Open [upgrade/valley.tscn](upgrade/valley.tscn) and press **F6** for the full Timber Ridge map. **F5** starts the original base scene.
3. Press **M** to choose a destination. Try **F7** for a high-speed run or **F9** to visit a highway service station.

The Windows launchers expect Godot at `C:\Godot_v4.8-stable_win64.exe`. With Godot on your PATH, you can also launch the upgrade from the project root.

```sh
git clone https://github.com/shidamrohan/carx-timber-ridge.git
cd carx-timber-ridge
godot --path . res://upgrade/valley.tscn
```

## Controls

| Input | Action |
| --- | --- |
| W / A / S / D · Space | Drive and steer · handbrake |
| C · R · H | Change camera · recover · show controls |
| M · click · Enter | Open map · set GPS destination · fast travel |
| Wheel · drag · F · Home | Zoom · pan · center on car · fit map |
| L · T · B | Headlights or map labels · weather · speed blur |
| F1–F6 | Jump to regional starting points |
| F7 · F8 · F9 | Highway straight · river bridge · cycle highway stations |

## Explore Timber Ridge

The upgrade includes 71 routes, a highway interchange, mountain switchbacks, river crossings, dirt trails and seven fuel stations. Stations are landmarks for free roaming. Fuel does not deplete. Speed-based radial blur starts above 54 km/h and leaves the instruments clear.

![Highway driving with peripheral motion blur](upgrade/speed_preview.png)

Browse the [regional field guide](upgrade/FIELD-GUIDE.md), [road specifications](ROAD-SPLINES.md), [route survey](upgrade/road-survey.csv) and [texture credits](textures/CREDITS.md).

## Development

Keep the root scripts and `upgrade/` together. Both scenes share navigation, road materials, roadside objects and vehicle effects. The upgrade has its own terrain, routes and settlements.

Terrain caches are generated locally. To speed up startup, run the following from the repository root before playing or after changing road or terrain generation.

```sh
godot --headless --path . --script bake_world.gd -- --bake
```

Run the driving checks with a graphical display. These scripts write preview images into the project, so run them on a clean working tree.

```sh
godot --path . --script upgrade/check.gd
godot --path . --script test_fuel.gd -- upgrade
```
