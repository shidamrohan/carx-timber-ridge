# CARX · Timber Ridge

An open-world off-road driving game built in Godot 4. Explore **129.6 km²** of forest, grassland, mountain passes and dunes. Set your own GPS destination or leave the road and follow the river.

![Driving past Westfield Fuel on the Crossvale highway](upgrade/fuel_preview.png)

## Start driving

Use **Godot 4.8 Standard** with the GL Compatibility renderer. The project uses GDScript and includes its textures.

1. Clone this repository and import `project.godot` in Godot.
2. Press **F5** to choose a drive. **1** opens the existing world and **2** starts Highway Road. Click an option or use the arrow keys and Enter. Press **Esc** while driving to pause and select Main menu. The Windows launchers use the local Godot install. **Play CARX.bat** selects the original world for option 1 and **Play Timber Ridge Upgrade.bat** selects the upgraded world.
3. In Open World, press **M** to choose a destination. Try **F7** for a high-speed run or **F9** to visit a highway service station.

### Interface and cameras

| Default control | Action |
| --- | --- |
| S at the title screen | Adjust graphics, frame limit, motion blur, audio, steering device and keyboard bindings |
| Esc or controller Start during a drive | Pause the simulation, open settings, switch cameras or leave the drive |
| M then / in Open World | Search for a place, road or fuel stop. Use arrows and Enter to set a route |
| Tab on the map outside search | Cycle through all roads, highways, backroads, dirt trails and fuel stops |
| F11 | Freeze for a photo. Drag or use arrows to orbit, scroll for distance, use minus and equals for lens angle and Enter to save a PNG |
| F12 | Track the moving car with a cinematic camera and hide the HUD |
| Esc in either camera | Return to driving |

The HUD shows speed, RPM, redline, gear, shift lights and ABS and traction control status. Open World estimates upcoming turns from route geometry. Highway Road gives a fuel lane approach cue.

Use the D-pad and A/B to navigate menus. With a wheel connected, choose **Settings → Controller → Wheel**, select the device, assign steering and pedal axes, then set pedal ranges, steering inversion and dead zone. Wheel input requires a device exposed as a joypad by Godot. Force feedback is unsupported.

Godot stores settings in `user://settings.cfg` and photos in `user://TR_*.png`. On Windows look under `%APPDATA%\Godot\app_userdata\CARX - Timber Ridge`. The title screen lives in `modes.gd`, shared in-game menus and cameras in `drive_ui.gd`, and control settings in `preferences.gd`. Run `godot --headless --script test_ui.gd` from the project root for UI checks. Omit `--headless` to test PNG capture and generate previews under `.godot/ui_*.png`.

### Performance and Windows builds

Choose **S → Graphics** on the title screen or **Esc → Settings** while driving. Resolution, anti-aliasing, ambient occlusion in Highway Road and sunlight shadows change immediately. Foliage and traffic detail distances update when new tiles or vehicles spawn. Restart the drive for a uniform change.

| Preset | Render scale | MSAA | Sun shadow range | Open-world ground cover |
| --- | --- | --- | --- | --- |
| Low | 75% | Off | 65 m | 36% |
| Medium | 90% | 2× | 110 m | 62% |
| High | 100% | 2× | 170 m | 85% |
| Ultra | 100% | 4× | 245 m | 100% |

Under **Performance overlay**, choose FPS or Detailed for frame time, half-second peak, draw calls, resident chunks and GPU memory when the renderer reports it. The built-in benchmark measures the first rendered scene, then samples 150 stationary frames after warm-up. Use the separate streaming test to check road availability at 100 m/s.

For a Windows x64 release, use a Git checkout, PowerShell, Godot 4.8 Standard and its matching Windows release template. Run the commands from the project root. The build script creates a separate import workspace under `.godot/export-*`, enables compressed mipmapped terrain textures, bakes both maps and embeds the game files in one executable. Old export workspaces may be cleared between builds.

```powershell
.\build_windows.ps1 -Godot C:\Godot_v4.8-stable_win64_console.exe
.\build\TimberRidge.exe
.\build\TimberRidge.exe -- --benchmark free
godot --headless --script test_streaming.gd
```

Benchmark options are `world`, `upgrade`, `mission` and `free`. For an ordinary session on the upgraded map use `TimberRidge.exe -- upgrade` and choose Open World. The executable is a local build artifact excluded from Git.

### Highway Road

**2** starts the 10 km petrol run. Reach the illuminated canopy on the right before the tank empties. The timer begins with the first throttle input. Repeated hard acceleration and sustained high speeds use more fuel. **Backspace** recovers the car, **R** restarts the same route and **Esc** pauses the drive. The result shows time and peak speed.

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

## My Garage

Press G on the mode selection screen. The original Series II rally sedan is equipped on first launch. Five original procedural builds share its wheelbase and driving controller. Each has its own mass, torque multiplier, centre of gravity, wheels and loose-surface grip.

| Control | Action |
| --- | --- |
| Q / E or click a vehicle | Switch between all six builds |
| Up / Down | Select a setting |
| Left / Right or click a setting’s arrows | Change the value |
| Mouse drag and scroll | Orbit and zoom |
| R | Restore the current vehicle’s factory build in preview |
| Enter | Save every build and equip the selected car |
| Esc | Leave without saving edits |

Paint, wheels, rim finish, body kit and rear aero are visual options. Ride height, engine stages, drive layout, differential lock and anti-roll rate affect handling. F10 adjustments during a drive remain temporary. Garage saves are local in `user://collection.cfg`. The existing rally sedan retains its original wing and animated wipers. The new bodies use simplified cabins and lights.

The project root contains `garage.tscn` and `garage.gd` for the workshop, `garage_panel.gd` for the menu, `collection.gd` for saved profiles and `collection_body.gd` for new vehicle geometry. Run `godot --headless --script test_collection.gd` for garage checks using a separate test save.

## Traffic and town life

Traffic runs automatically in both modes and the fuel mission. Cars, box trucks and buses follow local paved routes. Highway traffic targets 12 nearby vehicles in Cedar Valley, 7 in Sunstone Canyon, 10 in Golden Prairie and 6 in North Pass. The actual number depends on available space. Faster drivers can pass in a clear lane and return when the gap opens.

Look for signals at Red Basin and Sandstone Road, and at Pine Valley Road and Willow Parkway. Vale Market has parked cars and pedestrians. Highway stations reserve one parking bay for a parked car. The other side remains available to visit the shop.

- `traffic.gd` manages nearby traffic, pedestrian routes, signals, contacts and ambient sound.
- `traffic_models.gd` builds shared lightweight vehicle and pedestrian meshes in Godot.
- `vehicle_audio/bake.py` generates the original breeze, birds, rain, town and passing-engine loops alongside the vehicle sounds.
- Run `godot --headless --script test_traffic.gd` to check all modes.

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
