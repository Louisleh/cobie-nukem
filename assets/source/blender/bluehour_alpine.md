# Mount Hood workshop

Original art for the Blue Hour pass in Cobie Nukem. The patroller's paw mitten and the mountain crest on the service winches belong to the same municipal club. All forms were drawn in local code using Blender geometry. There are no external models, logos or downloads.

## Masters

- `bluehour_alpine.py` constructs the character, both expressions, the carrot, four lengths of wind-sculpted drifts, the lift housing and the drum. It imports the project's neighbouring `blue_hour_supplies.py` for its geometry helpers and shared palette.
- `bluehour_alpine.blend` contains the editable inspection shelf. Toggle the hidden `beaming` mesh in place of `curious` to preview the laugh and two tiny hearts in the goggles. The four hidden `_shell` meshes show the snowbanks at a distance.
- `assets/models/environment/bluehour_alpine.glb` is the reproducible runtime export. Each mesh has one opaque surface, local metre coordinates and its own pivot. Neither collision nor navigation nodes are exported.
- `assets/materials/bluehour_alpine/ridge.gdshader` and `ridge.tres` carry the finish. The glTF stores linear face-corner colours. UV.x selects a surface finish and UV.y controls the bounce in shade. The knit pattern comes from object coordinates. The powder grain reuses `assets/textures/materials/mount_hood/fresh_powder_albedo.png` already present in the project.

## Rebuild

From the project root with Blender 5.2 LTS, supply a fresh output path outside the checkout. In an isolated authoring environment run

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --threads 3 \
  -P assets/source/blender/bluehour_alpine.py -- ../bluehour-alpine-export
cmp assets/models/environment/bluehour_alpine.glb ../bluehour-alpine-export/bluehour_alpine.glb
```

Use the GLB for byte comparisons. The editable shelf is a Blender project and may carry save-session metadata. When changing the models, inspect both files and retain the runtime import settings. Mesh LOD generation and shadow meshes stay enabled.

## Staging

`scripts/level/bluehour_alpine.gd` supplies one presentation helper. Install it after the landmarks in the Mount Hood builder with the existing geometry and presentation roots. The first patroller turns about the nose switch and the second sits clear of the lodge façade. The switch terminal's meshes are hidden after assembly. Its shape, group membership, signal and reward stay with the level.

The smile and the winch lamps follow accepted switch states, including checkpoint restoration. Reduced motion preserves both visual cues, stops the carrot bounce and parks the three linked drums.

| Part | Full-detail triangles |
| --- | ---: |
| Patroller with clothing | 5,456 |
| Curious face | 1,026 |
| Beaming face with lens hearts | 884 |
| Carrot | 216 |
| Lift housing | 3,184 |
| Drive | 726 |
| Forest cut | 3,286 |
| Road cut | 3,394 |
| Lodge cut | 3,574 |
| Ridge cut | 3,106 |

The four cuts are fitted to the existing 34, 36, 40 and 36 metre snowbanks. Their mirrored partners share the same meshes. The three winches share the same two meshes and stay within the original three-metre housings.

Each road cut has a second model with 482 to 566 triangles, sampled from the same contour. It handles the distant view beyond 47 metres with a two-metre margin and casts a slightly inset shadow at all distances. Each winch uses its original box as a hidden shadow caster. The rotating drives and the changing expression cast no shadows.
