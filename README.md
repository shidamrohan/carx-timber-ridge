# CARX · Timber Ridge

An open-world off-road driving game built in Godot 4. Explore **129.6 km²** of forest, grassland, mountain passes and dunes. Set your own GPS destination or leave the road and follow the river.

![Driving past Westfield Fuel on the Crossvale highway](upgrade/fuel_preview.png)

## Start driving

Use **Godot 4.8 Standard** with the GL Compatibility renderer. The project uses GDScript and includes its textures.

1. Clone this repository and import `project.godot` in Godot.
2. Press **F5** to choose a drive. **1** opens the existing world and **2** starts Highway Road. Click a card or use the arrow keys and Enter. Press **Esc** while driving to return to the menu. The Windows launchers use the local Godot install. **Play CARX.bat** selects the original world for option 1 and **Play Timber Ridge Upgrade.bat** selects the upgraded world.
3. In Open World, press **M** to choose a destination. Try **F7** for a high-speed run or **F9** to visit a highway service station.

### Highway Road

**2** starts the 10 km petrol run. Reach the illuminated canopy on the right before the tank empties. The timer begins with the first throttle input. Repeated hard acceleration and sustained high speeds use more fuel. **Backspace** recovers the car, **R** restarts the same route and **Esc** returns to the menu. The result shows time and peak speed.

Press **F** at the drive menu for the endless free drive with refuelling and shop visits. Both drives apply a final colour grade after ACES and motion blur, with the HUD drawn last.

A fresh route generates each time you enter. Drive either direction on one road with two lanes each way, paved shoulders and tapered fuel lanes. Cross river bridges, climb winding ghats and drive through illuminated mountain tunnels. Cedar Valley, Sunstone Canyon, Golden Prairie and North Pass cycle every 3.07 km per region. Seasons advance about every 2 km along the route. Rain and snow reduce grip. Reversing course takes you back through the same scenery and weather.

In free drive the first APEX station is about 640 m ahead. More appear roughly every 2 km. Pull off the road, stop between pump islands and hold **F** until full. To visit the market, follow the side lane, pull into a white-lined bay beside a blue P sign and stop. Press **P** to park and step out. Use **WASD** and the mouse or arrow keys to walk through the central entrance. Press **P** or **Esc** to return to the car. An empty tank limits power so you can reach the next stop. **R** returns you to the road. **H** shows driving controls. Fuel and trip distance reset when you leave Highway Road.

Highway Road starts at dusk with headlights enabled. Heavy rain turns to snow in winter. A custom depth pass adds contact shade, while the road shader masks puddles and eight GPU emitters generate tyre mist and spray. The sky and reflections use [Qwantani Dusk 2 (Pure Sky)](https://polyhaven.com/a/qwantani_dusk_2_puresky) from Poly Haven (CC0), stored as `public/dusk.hdr`. Godot filters the sky radiance for material lighting.

The highway streams 256 m sections around the car, with up to nine active at once. A worker prepares mesh arrays while driving. Nearby objects use detailed geometry and instancing, with shorter draw distances for branches, grass and small props.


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
| Hold ← / → · ↓ · ↑ | Left or right exterior · look back · bonnet view. Release to return to chase. |
| G · Q / E | Toggle automatic or manual · downshift / upshift in manual |
| C · R · H | Change camera · recover · show controls |
| M · click · Enter | Open map · set GPS destination · fast travel |
| Wheel · drag · F · Home | Zoom · pan · center on car · fit map |
| L · T | Headlights or map labels · weather |
| F1–F6 | Jump to regional starting points |
| F7 · F8 · F9 | Highway straight · river bridge · cycle highway stations |

## Explore Timber Ridge

The Evo starts in automatic mode. Hold S to brake, then keep holding briefly to reverse. W brings the car back to forward drive the same way. The speedometer displays the current gear and engine RPM. Manual mode protects against over-revving on downshifts.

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
