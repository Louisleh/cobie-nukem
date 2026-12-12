# Blue Hour front-end artwork

Created for the Cobie project in December 2026. All vector drawings, letter shapes, font encoding and scenes are original work authored in this project. No external typeface, font outlines, photographs, stock graphics or copied game assets were used. The project's existing description of Cobie, the aviator glasses, named pendant, curly coat, leather jacket and the mission identity rows in the art bible informed the designs. Project use and distribution of this artwork and the Civic Brass font are permitted with the game. No third-party attribution is required for the new drawings.

## Editable masters

* `assets/ui/blue_hour/cobie.svg` is both editable master and runtime art. The layered head, ears, eyebrows, jacket, tag, sunglass reflections and seams are hand-authored paths in a 1,000-unit square. The illustration rasterizes at 1,500 square pixels. The field banks reflect in the lenses. The jacket reaches the bottom edge. A separate, optional glint in `scripts/ui/cascades.gd` follows the upper rim.
* `portraits.py` builds four 640-pixel square portraits from the same master. The alternate expressions are original authored path layers for the clenched jaw, cracked lens, dressing and tennis ball.
* `lettering.py` contains the Civic Brass uppercase display face, built from an original set of 100-unit quadratic contours. The script emits both the 1,000-unit TrueType font and the 1,440 × 864 stacked wordmark with custom O, split K, leaf highlights and drop layers. It has no font dependencies.
* `assets/ui/blue_hour/symbols.svg` is both editable master and runtime mask. This 384-pixel square holds sixteen hand-drawn monochrome menu icons. The symbol order matches `CivicFront.Icon`. Neither these marks nor the portraits are 3D directional characters.
* `parks.py` is the editable source for the six 1,920 × 810 panoramic drawings. The hand-placed architecture, silhouettes and color gradients are supplemented by deterministic seeded scatter for weather texture, stars, shadows and reflections. The selector depicts illustrated interpretations of the five fictional missions. The ferry, ski chair, wheel, two car colors and wheel support are six additional small, transparent drawings from this source. `scripts/ui/blue_hour_panorama.gd` assembles them in the panorama coordinate space and keeps each landmark visible in reduced motion.
* `assets/brand/bluehour_doghouse.png` is an original 1,918 × 820 painting generated for this project with OpenAI ImageGen and supplied by the project integration artist. The supplemental lamplight, rain, contrast veil and safe-area layout are independent layers in the game. The full image is kept unchanged. Its SHA-256 is `106940e0b460d954ce9086efa51a69b9bf719f3838ffe2ad5152fbdade7e6e84`.

## Reproduction

From the project root, run these commands with Python 3. No external modules, programmatic services, image models or network access are required for the vector art.

```sh
python3 assets/source/ui/blue_hour/lettering.py
python3 assets/source/ui/blue_hour/portraits.py
python3 assets/source/ui/blue_hour/parks.py
```

The runtime files live in `assets/ui/blue_hour/`. Preserve the imports for Godot 4.7 Compatibility. The Cobie compositions include mipmaps and use linear filtering. The panoramic backdrops retain their aspect ratio and crop at the edges. UI, decorative layer and motion code owns no gameplay, camera, navigation or collision state. Keep console identifiers off the player path. Human review of taste, comfort, contrast and physical touch ergonomics remains a separate gate.
