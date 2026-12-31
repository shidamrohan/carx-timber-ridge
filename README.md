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

A fresh route generates each time you enter. Drive either direction on one road with two lanes each way, paved shoulders and tapered fuel lanes. Each 20-section cycle has 12 straight grassland sections, six gentle hillside sections including a bridge and tunnel, and two steep ghat sections. The opening straight lasts 2.05 km. Full grassland runs span 3.07 km. Cedar Valley, Sunstone Canyon, Golden Prairie and North Pass cycle every 3.07 km per region. Seasons advance about every 2 km along the route. Rain and snow reduce grip. Reversing course takes you back through the same scenery while the weather clock keeps running.

In free drive the first APEX station is about 640 m ahead. More appear roughly every 2 km. Pull off the road, stop between pump islands and hold **F** until full. To visit the market, follow the side lane, pull into a white-lined bay beside a blue P sign and stop. Press **P** to park and step out. Use **WASD** and the mouse or arrow keys to walk through the central entrance. Press **P** or **Esc** to return to the car. An empty tank limits power so you can reach the next stop. **R** returns you to the road. **H** shows driving controls. Fuel and trip distance reset when you leave Highway Road.

### Weather and lighting

One game day lasts 24 minutes of driving. Open World starts at 15:30 and Highway Road at 17:27. Moving clouds, sunlight, moonlight and shadows follow the sky. Look for valley mist at sunrise and thicker fog at higher elevations. Town windows and station lights brighten towards evening.

Weather changes automatically. Storms include lightning flashes followed by delayed thunder. The Evo’s wipers follow rain intensity and park under cover. Automatic lights respond to low sun, rain, fog, snow and tunnels. Puddles and reduced grip persist as roads dry. Use U to advance the sun without skipping the weather or mission timer.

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
| C | Cycle far chase, close chase, cockpit, bonnet and bumper views |
| Hold right mouse button and drag | Orbit the car 360° and adjust height. Release to return to your chosen view. |
| I | Stop or start the engine while stationary |
| Hold N | Sound the horn |
| Hold B | Look directly behind from the rear camera |
| Hold ← / → · ↓ · ↑ | Left or right exterior · front-facing look back at the car · bonnet view |
| G · Q / E | Toggle automatic or manual · downshift / upshift in manual |
| V · J · K | Cycle AWD / RWD / FWD · toggle ABS · toggle traction control |
| R · H | Recover (Backspace in the mission) · controls and live engine output |
| M · click · Enter | Open map · set GPS destination · fast travel |
| Wheel · drag · F · Home | Zoom · pan · center on car · fit map |
| L | Override headlights or return to automatic lighting · map labels with map open |
| T · Y · U | Toggle rain · toggle thunderstorm · advance three hours |
| F1–F6 | Jump to regional starting points |
| F7 · F8 · F9 | Highway straight · river bridge · cycle highway stations |

## Vehicle sound

The engine starts automatically. Parking at a highway shop switches it off and returning restarts it. The cockpit filters exterior noise. Tunnel entrances blend in stereo echoes. RPM, throttle, slip, water contact and road material drive the mix. Run `python vehicle_audio/bake.py` to regenerate the original synthesized WAV bank with standard Python. The game uses the baked files directly.

Run `godot --headless --script test_vehicle_audio.gd` to check the mixer. Append `-- --preview` to capture an 11-second test drive in `.godot/vehicle_audio_preview.wav`.

## Camera

Chase views follow the direction of travel with corner preview, suspension motion and a short jolt on hard landings or collisions. The camera arm checks the terrain and the game’s obstacle contacts before extending. The field of view widens gradually with speed. Automatic peripheral blur starts above 54 km/h and fades out when looking around. The cockpit and bonnet have separate blur masks.

## Driving dynamics

The shared controller starts in AWD with a six-speed automatic, ABS, traction control and stability control. The simulated engine peaks at 383 Nm and about 279 hp. Hold Shift with W for 35% throttle on loose terrain or during a slide. Hold S to brake, then keep holding at rest to reverse. Use G for manual gears and Q / E to shift. Over-revving downshifts are blocked.

For a slide, select RWD with V, switch traction control off with K and tap Space on corner entry. Release the handbrake and countersteer as grip returns. In the 10 km mission use Backspace to recover after a rollover. R restarts the run.

The custom solver samples four contact patches, integrates independent spring and damper travel and limits combined longitudinal and lateral forces by tyre load. Terrain height and gravity determine flight and landing. Collisions use the map's existing contact probes with yaw and roll impulses. This is a driving-game approximation with no deformable body or vehicle damage simulation.

### Step 1 · Physics test

Open the folder containing `project.godot` in Godot 4 and press F5. Select either driving mode. Press F10 for live telemetry. Clutch shows engagement, so 0% means disconnected. Wheel load is shown as a percentage of static vehicle weight. Assists turn lime while intervening. Settings last for the current drive.

| Action | Keyboard | Standard gamepad |
| --- | --- | --- |
| Throttle, brake and reverse | W, S | Right and left triggers |
| Steer and handbrake | A / D, Space | Left stick, A |
| Disconnect clutch | Hold X | Hold X |
| Auto / manual, downshift / upshift | G, Q / E | Y, LB / RB |
| AWD / RWD / FWD | V | D-pad down |
| ABS, traction, stability | J, K, Z | D-pad left, right, up |
| Telemetry, ignition | F10, I | Back, left stick click |
| Differential locking | [ and ] | Keyboard |
| Front anti-roll rate | Comma and period | Keyboard |

1. On level ground, hold X and W. RPM should rise while the car stays still. Release X to engage the drivetrain. Shifts also operate the clutch automatically in both modes.
2. Use G and E to shift up. Check that Q rejects a downshift that would exceed the rev limit. For a launch on mixed surfaces, compare equal torque at 0% locking with the default 46% bias setting.
3. Brake firmly on wet asphalt. Watch the front wheel loads increase. Compare the same corner with Z on and off. ESC yields during a handbrake turn.
4. During jumps, throttle and brake adjust pitch, and steering adjusts roll and yaw.

Paths below start at the project root.

| File | Role |
| --- | --- |
| `evo_drive.gd` | Engine, clutch, torque bias, tyre forces, assists, springs and anti-roll |
| `wheel_rays.gd` | Finite vertical rays against the active terrain height field and optional layer 8 road colliders |
| `driver_input.gd` | Driving controls for keyboard and first connected gamepad |
| `valley.gd`, `upgrade/valley.gd`, `highway/drive.gd` | Connect controls to the shared solver |
| `hud.gd`, `instruments.gd` | Shared speedometer, tachometer, shift indicator and telemetry |
| `test_handling.gd`, `test_powertrain.gd`, `test_dynamics.gd`, `test_instruments.gd` | Run each from this directory with `godot --headless --script FILE.gd` |

The car uses terrain-following chassis height with separate vertical flight. Wheel rays adjust tyre contact, load and visual travel. Optional road colliders affect individual wheel contact only. The differential approximates torque bias using load, grip and wheelspin.

## Explore Timber Ridge

The Evo starts in automatic mode. Hold Shift with W for 35% throttle on loose terrain or during a slide. Hold S to brake, then keep holding briefly to reverse. W brings the car back to forward drive the same way. The speedometer reads ground speed in km/h. The lime needle smooths movement on a 0–300 scale while the digital readout follows speed directly. The cyan outer band tracks engine RPM, with marks every 1,000 RPM and a red zone from 7,000 to 7,650. SHIFT appears when an upshift is available. D and M identify automatic and manual gears, and R indicates reverse. Manual mode protects against over-revving on downshifts.

The upgrade includes 75 routes, two H4 interchanges, mountain switchbacks, river crossings, dirt trails and seven fuel stations. Stations are landmarks for free roaming. Fuel does not deplete. Speed-based radial blur starts above 54 km/h and leaves the instruments clear.

![Highway driving with peripheral motion blur](upgrade/speed_preview.png)

Browse the [regional field guide](upgrade/FIELD-GUIDE.md), [road specifications](ROAD-SPLINES.md), [route survey](upgrade/road-survey.csv) and [texture credits](textures/CREDITS.md).

## Landscape

Look for farm plots and water towers in the lowlands, shop awnings along South Market, and transmission lines across the grasslands. Watch for circling birds and rabbits near the verges. Dry gravel and sand kick up dust. Wind across the eastern dunes carries sand even when parked. Highway weather moves between dry, wet and snowy conditions.

Run `godot --headless --script test_environment.gd` to check the streamed scenery, market road, dune relief and fuel lots. Omit `--headless` to capture six in-game views under `.godot/environment_*.png`.

## Road details

Press **F7** in the open world and drive east along H4. Orchard Lane crosses above the expressway before Crossvale. Four slip roads connect the Orchard deck to H4. Look for green direction boards and amber bridge warnings. The open-world trails use raised mud ridges with lower wheel tracks. The car samples those heights at each wheel.

Highway mode keeps four lanes with a painted median, amber studs, gravel shoulders and marked fuel tapers. The ghat sections bank into bends and ease back to level before tunnels and service areas.

Run `godot --headless --script test_infrastructure.gd` for bridge levels, road contacts, ruts and banking. Omit `--headless` to save six road views under `.godot/roads_*.png`.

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
