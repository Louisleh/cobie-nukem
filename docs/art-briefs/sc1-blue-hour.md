# WCB-SC1 • Blue Hour

## One chase, five postcards

Start with a small, ridiculous theft. The ball should be the brightest object at eye height. Let Cobie reach for it. The flying bailiff closes its arms around it, the scoreboard turns over and the nearest objective changes. Use the paw at the far gable to lead the eye back to the route. Save the second two-paw pose for the recovery.

The opening needs to survive a moving camera. Keep the empty strip above the crosshair, the goal opening and the interaction rays clear. Preserve each of the fifty existing Mini Ball IDs. Separate cover, prize and hazards with shape and movement before using colour. Compare a regular run with an early retry at both 16:9 and 4:3.

Use cobalt cloud banks and warm reflected stadium light on the way in. Lead through the amber shed into cold service lighting, then through the registry to a ceremonial hearing. Repeat the paw in the ironwork, alert labels, cuff enamel and the physical ball. Check the weather at the camera near plane. A drop should disappear before it occupies a meaningful part of the view.

## Four trips beyond the field

* Rain City has the working harbour at night. The moon sits behind a fractured ridge. Keep the ferry’s deck warm against the tide. Wet pavement reflects a baked view of each district.
* Mount Hood has a station people could use. Follow the cable from the snowy eaves past the return chairs into the lit machine hall. Keep the floor and the low chair route clear.
* The lunar colony has a blue planet, linked rotating antennae, service markings and rough violet basalt. Check silhouettes against the stars.
* Ventura has the last light of the day. Let alternating canopies lead past racks of rental boards, sweets and carnival prizes toward the pier.

## Source and reproduction

Original digital illustration plates were created with the built-in image generator for this project. They consist of the Doghouse, `last_light`, `halftime`, `comeback`, `champion`, `burrard`, `palmer`, `umbra` and `channel`. Stage geometry, characters, effects, interface and interactions remain editable. The wordmark and Civic Brass type, portrait set, pictograms and location graphics live under `assets/ui/blue_hour`. The [asset ledger](../ASSET_MANIFEST.md) records paths, origin and file digests.

Use Blender with factory settings and disabled auto-execution. The scripts under `tools/blender` and `assets/source/blender` describe their arguments at the top. Keep the named assemblies in the editable file and use the batched meshes at runtime. For example, regenerate the two Ventura modules together with the following command.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/blender/build_afterlight.py -- /tmp/cobie-midway coast midway
```

Use the rendered `tools/bake_blue_hour_probes.gd` scene script to rebake static reflections after changing those rooms. Compare views at matching fields of view. The probes, waterline and glints are approximations. Changes to moving actors do not belong in a probe.

The [score notes](../../assets/audio/source/README.md) cover the original music, room sound and effects. Preserve headroom over the close-range mix, a separate warning budget and the transition from the title theme to play. Check browser playback through more than one complete loop, including a pause at a transition.
