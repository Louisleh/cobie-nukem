# Blue Hour sporting goods

Original artwork made for Cobie Nukem during the Blue Hour production pass. The Python master draws all thirteen silhouettes, bevels, colour regions and emblems from local geometry. No downloaded models, fonts or texture atlases enter the GLB. The duck wears a club pennant, the jacket echoes Cobie's portrait and the two food rewards use a toasted biscuit and a heart-stamped paper bag.

## Editable source

- `blue_hour_supplies.py` is the deterministic model and colour master.
- `blue_hour_supplies.blend` contains the corresponding editable shelf in metres. The preview material displays the painted face corners. The game adds the enamel finish.
- `assets/models/props/blue_hour_supplies.glb` holds the same meshes at their local origins. Each mesh name matches the pickup resource basename, plus `compliance_token`.
- `assets/materials/blue_hour_supplies/enamel.gdshader` interprets the glTF linear colours and two finish values. UV.x stores polish and UV.y stores luminous pigment. The exporter flips the Blender V coordinate. The broad reflection follows the view and object orientation.
- `mini_ball.tres` and `mini_ball.gdshader` in the same material folder implement the mini collectible separately. The original 16-segment, nine-ring sphere shares a felt material across all instances. The seam and paw are analytic. Fibre grain reuses the project's existing `assets/textures/materials/afterlight/pitch_surface.png`.

## Rebuild

From the project root with Blender 5.2 LTS, pass a new output directory outside the checkout. For example, from an isolated authoring environment run

```sh
blender --background --factory-startup --disable-autoexec --python-exit-code 1 --threads 3 \
  -P assets/source/blender/blue_hour_supplies.py -- ../blue-hour-supplies-export
cmp assets/models/props/blue_hour_supplies.glb ../blue-hour-supplies-export/blue_hour_supplies.glb
```

The GLB is the reproducibility target. The Blender file preserves editable shelf placement and may contain save-session metadata. For changes, review both generated files and retain the runtime import settings. The models use neither tangent-space maps nor shadow passes. Mesh LOD generation stays enabled.

## Runtime costs

| Mesh | Full-detail triangles |
| --- | ---: |
| `treat` | 736 |
| `premium_treat` | 976 |
| `water_bowl` | 1,105 |
| `squeaker` | 1,488 |
| `zoomies` | 438 |
| `access_collar` | 1,606 |
| `golden_tag` | 372 |
| `compliance_token` | 212 |
| `leather_padding` | 636 |
| `tennis_balls` | 990 |
| `barkshot_weapon` | 904 |
| `fetch_launcher_weapon` | 784 |
| `shells` | 392 |
| Total | 10,639 |

The two equipment rewards are sealed sports cases. Every model has one opaque surface. `CombatPickup.dress` supplies the cached mesh and material for both launch warmup and play. `tests/unit/blue_hour_supplies_test.gd` checks model identity, material sharing, bounds and the full 50-mini set.
