# Lancer Evolution V | Godot 4

Place evo_v under the project root and let Godot import the GLBs. Instance res://evo_v/EvoV.tscn under a vehicle controller. The scene populates its parts at runtime. Open EvoV_LOD0.glb for an editor preview. Use a sky or reflection probe for the clear coat. Studio images use Blender Cycles.

The origin lies on the ground halfway between axles. Metres, +Y up, −Z forward, +X vehicle right. Wheelbase 2.510 m, tracks 1.510 / 1.505 m. See inspection.json for measured extents and all local pivot positions.

| Mesh | Triangles | Moving away | Returning |
| --- | ---: | ---: | ---: |
| LOD0 | 134,712 | through 18 m | at 16 m |
| LOD1 | 53,812 | through 50 m | at 46 m |
| LOD2 | 30,608 | beyond 50 m | beyond 46 m |

All three meshes are resident. Switching preserves part transforms. To override, set automatic_lod to false and call set_detail(0), set_detail(1) or set_detail(2). Example after the scene enters the tree

~~~gdscript
$EvoV.set_open("Door_FR", 0.6)
$EvoV.set_open("Bonnet", 1.0)
$EvoV.set_open("Boot", 0.0)
~~~

Door_FL, Door_FR, Door_RL and Door_RR rotate about Y. The bonnet and boot rotate about X. Spin Wheel_FL, Wheel_FR, Wheel_RL and Wheel_RR around local X. Steer the front wheels and corresponding Caliper nodes together about Y. Keep calipers independent of wheel spin.

This visual asset includes a right-hand-drive cabin, simple engine bay and luggage tub. The lamp housings are unpowered. Collision, controller bindings and lighting logic belong to the host vehicle. The generated surfaces include separate panel patches, thin glazing and trim. They are intended for rendering. The engine, instruments, light clusters and door interiors approximate the originals. The GLBs use material factors and UV0 islands with no baked texture maps.

## Reproduce and check

Run build.py with Blender 5.3 in background mode to regenerate the three GLBs and source/EvoV.blend. Run studio.py the same way to render the high mesh. Run python evo_v/verify.py to measure the GLBs and compare origins and UVs. After import run godot --headless --script evo_v/check.gd --quit-after 30 from the project root. Tested with Godot 4.8.

The geometry was built from scratch using the supplied photos, a [four-view reference](https://getoutlines.com/blueprints/27395/1998-mitsubishi-lancer-evolution-v-sedan-blueprints) and the [1998 GSR brochure](https://www.nengun.com/oem/mitsubishi/lancer-evolution-v-cp9a/lancer-evolution-v-january-1998-brochure).
