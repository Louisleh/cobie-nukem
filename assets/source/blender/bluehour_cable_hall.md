# Summit Lift workshop

Original Mount Hood service architecture for Cobie Nukem. The alpine trusses, snow cap, insulated mains, work lights, overhead drive and paired windows were drawn directly in local Blender geometry. The numbered bays, lift marker and both gable signs use the project's Civic Brass outlines. The enamel mural on the boarding wall depicts Cobie returning by chair at sundown. Its paint layers are mesh faces in the gallery. No external imagery, geometry, fonts or downloads are required.

## Masters and export

- `bluehour_cable_hall.py` builds six reusable parts. It imports `bluehour_alpine.py`, `blue_hour_supplies.py` and `../ui/blue_hour/lettering.py` for the construction tools, club colours and lettering.
- `bluehour_cable_hall.blend` is an editable assembly with the roof, trusses, service bays, chair, rail and a single pulley at its spindle. Duplicate the pulley at the opposite spindle to inspect the full pair.
- `assets/models/environment/bluehour_cable_hall.glb` stores six mesh resources at local origins. Each has one opaque surface. The hall root is at world coordinates (0, 0, −116). The trusses and wall details stay between z = −134 and −98.
- `assets/materials/bluehour_alpine/hall.gdshader` interprets vertex colours and material coefficients. The warm work lamps and cool eave strips are constant. A separate band of lamp colours reflects the accepted chairlift power state.

From the root of the checkout, use an isolated Blender 5.2 LTS authoring environment and a fresh output directory.

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --threads 3 \
  -P assets/source/blender/bluehour_cable_hall.py -- ../cable-hall-export
cmp assets/models/environment/bluehour_cable_hall.glb ../cable-hall-export/bluehour_cable_hall.glb
```

Use only the GLB for byte comparisons. The Blender file retains authoring-session metadata.

| Part | Full-detail triangles | Instances |
| --- | ---: | ---: |
| Eaves and roof | 124 | 1 |
| Trusses and gables | 4,272 | 1 |
| Gallery and service fittings | 7,802 | 1 |
| Cable sheave | 610 | 2 |
| Passenger chair | 1,116 | 1 |
| Boarding rail and summit bracket | 116 | 1 |

## Installation

The hall uses the existing `BlueHourAlpine.install(geometry, presentation)` call. Remove the old Cable tunnel pieces from the companion highland artwork when rebuilding the site. Only the roof envelope casts a shadow. Three local lights fade with distance and never cast shadows. The drive, boarding lamps and winches all read the same accepted chairlift state. Reduced motion parks the ornamental moving parts while retaining those visual cues and normal transport.

The passenger model replaces the visible platform mesh on the existing chairlift. Its cushions, paw stamps, footrest, lamp and hanger travel with that body between (−8, 1.2, −129) and (−8, 1.2, −153). The boarding rail sits at (−7.134, 3.808, −141) under the separate high loop. The footrest stays below the rider and the support sits behind the camera. The five high chairs retain their independent path and suspension motion.

`tests/integration/bluehour_alpine_test.gd` checks the installed scene, physical boundaries, chair travel, proximity and direct nose prompts, saved boop and power states, and motion preferences. Run it through the project-safe headless wrapper with a fresh disposable `COBIE_TEST_SAVE_ROOT` and isolated HOME and CFFIXED_USER_HOME.
