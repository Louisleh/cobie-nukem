# Cobie Nukem visual art bible

The [Blue Hour brief](art-briefs/sc1-blue-hour.md) describes the current chase, later locations, art sources and rendering checks.

## Direction

Cobie uses **high-resolution retro 2.5D**: authored low-poly 3D spaces with illustrated or pre-rendered directional characters, modern readability, selective atmospheric effects, and no deliberate low-resolution pixelation as a default. The tone is rainy municipal absurdity seen through an action-comedy lens: dangerous shapes read instantly, quiet surfaces support the action, and jokes reward a second look.

This is an original project. Do not imitate protected shooter characters, performances, logos, layouts, dialogue, or trade dress. Real locations are evoked through original silhouettes and fictionalized details rather than copied photography, maps, floorplans, or branding.

## Visual hierarchy

Every canonical view should read in this order:

1. immediate threat, interactable, or route decision;
2. dominant landmark and intended direction of travel;
3. Cobie HUD state and current objective;
4. environmental story and jokes;
5. supporting texture and weather detail.

Critical progression uses a consistent golden-tennis-ball accent, strong silhouette, localized pulse, and authored cue. Enemy danger uses warm red/orange telegraphs; player/assist information uses pale cream, cool teal, and tennis-ball yellow. Cyan is reserved for technological weak points and recoverable systems. Do not communicate state through hue alone.

## Palette and value

- **Salmon Creek exterior:** storm blue, wet evergreen, dark turf, municipal sodium amber, cream field markings, hazard red.
- **Shed and tunnels:** charcoal, damp cedar/rust, practical amber, sparse cool utility light.
- **Laboratory:** blue-green shadow, bone-white panels, oxidized metal, restrained cyan systems, contaminated yellow accents.
- **Walker arena:** near-black steel and rain, amber structure light, red attack language, cyan weak point, golden finale reward.
- **Vancouver:** slate rain, seawall concrete, harbour green, ferry cream, warm storefront pockets, original neon used sparingly.

Keep threats at least one clear value step away from their background at intended combat distance. Avoid full-frame fog, bloom, particles, or dark overlays that flatten that separation.

## Mission environmental identities

Every mission must be recognizable from an unlabelled screenshot. The identity is a production constraint, not a post-process tint: geometry, materials, landmarks, weather, prop language, lighting, ambience, and jokes must reinforce the same place. Shared systems and interaction components remain reusable, but a later level may not read as a recolored Salmon Creek.

| Mission | Environmental identity | Signature landmarks and materials | Lighting and gameplay read |
| --- | --- | --- | --- |
| Salmon Creek | Rain-soaked Pacific Northwest sports complex and municipal animal-control facility | Wet turf, evergreen silhouettes, field fencing, scoreboard, floodlights, damp timber, laboratory panels | Storm blue/green with sodium amber route anchors; threats remain warm against cool rain |
| Rain City Run | Dense fictional Vancouver waterfront under steady rain | Glass towers, seawall concrete, harbour steel, ferries, terminal machinery, cranes, warm Rain City Slice storefront | Slate/harbour green with warm storefront shelter and cyan municipal systems; upper/lower lanes remain visually distinct |
| Mount Hood | Snowbound alpine pursuit around a historic lodge and mountain infrastructure | Snow banks, firs, exposed rock, timber lodge forms, chairlift/service machinery, fictional Sandy/Oregon route signs | Cold blue-white exterior with high-contrast silhouettes and warm refuge windows; snow cannot erase pickups or telegraphs |
| Moon | Airless lunar compliance outpost | Regolith, crater rims, black sky, hard modular habitats, rover tracks, antennas, Earth landmark | Hard white/cyan light with deep controlled shadow and safety amber/red; traversal boundaries remain unmistakable |
| Ventura | Sun-bleached coastal California showdown | Sand, surf teal, concrete promenade, palms, pier structure, marina/service props | Warm late-day sunlight and cool ocean fill; haze supports depth without hiding ranged threats |

Before a zone enters production, its art brief must name its identity row, dominant landmark, material families, route-value hierarchy, weather/ambience, and at least one location-specific environmental joke.

## Shapes and edges

- Cobie and friendly/progression elements favor rounded, energetic shapes.
- Compliance enemies favor boxes, clamps, warning stripes, rigid shields, lenses, and officious symmetry.
- Major landmarks need one identifiable silhouette at thumbnail size.
- Hero sprites use clean alpha, stable feet baselines, consistent world height, and no orientation snap during reactions.
- Edge wear, decals, puddles, markings, and jokes are separate layers; do not bake unique details into visibly repeating base tiles.

## Materials

Use consistent texel density within a zone. Each production material records tiling scale, albedo range, roughness range, normal intensity, packed-map channels, mipmaps/filtering, surface response, and source graph. Wetness darkens albedo and lowers roughness selectively; it is not a universal mirror coating.

Core families are wet turf, painted concrete, laboratory panels, rusted municipal metal, sports-field paint, tunnel masonry, rain-darkened wood, seawall concrete, harbour steel, and mud. Web/iPad materials must remain readable with fewer texture samples and without dynamic reflections.

### Mission material-family contracts

| Mission | Required production families |
| --- | --- |
| Salmon Creek | Wet turf, field paint, damp timber, utility concrete, laboratory panels, tunnel masonry, Walker-arena metal |
| Rain City | Wet asphalt, rain-darkened brick, glass panels, seawall concrete, harbour steel, painted municipal metal, terminal flooring, warm Slice tile/awning, wet wood, route decals |
| Mount Hood | Fresh powder, packed/plowed snow, icy slush, exposed rock, plowed asphalt, lodge timber, lodge stone, lift steel, frosted glass, warm windows |
| Moon | Charcoal regolith, pale crater dust, exposed lunar rock, habitat panels, pressure glass, rover tracks, antenna metal, cyan life-support systems, amber safety markings |
| Ventura | Sun-bleached asphalt, warm stucco, dry and wet sand, promenade concrete, marina steel, pier timber, surf foam, painted lifeguard metal, sunset glass |

Every family keeps an editable source graph plus deterministic Web-safe albedo, normal, and packed ORM output. Base textures tile; signs, jokes, road markings, puddles, footprints, and unique grime remain separate overlays. Production validation rejects a zone whose identity or manifested families are missing.

## Lighting, fog, and landmarks

Light establishes direction before mood. Each major zone has a dominant direction, at least two memorable landmarks, a restrained fog range, and a clear combat value structure. Prefer baked/static and authored emissive support; reserve dynamic lights and shadows for gameplay-relevant moments. Transparency is limited, especially on Web.

Mount Hood uses a persistent original mountain silhouette as an outdoor directional landmark. It has no collision/navigation ownership, uses a simplified far-distance representation, remains recognizable through restrained atmospheric depth, and is framed through intentional windows/doors rather than rendered implausibly through solid interiors.

## Character and animation contract

Major enemies use eight-direction presentation where memory permits. Required vocabulary: idle, locomotion, alert, telegraph, attack, hurt, stagger, milestone/phase, and death. Reaction states preserve the current orientation or use a transition designed to hide the change. Every atlas records orthographic camera, frame size, direction order, feet baseline, world height, FPS, distant FPS, alpha mode, compression, and provenance.

Enemy scale is gameplay data: the rendered silhouette must agree with collision and intended threat. A boss cannot render as a tiny atlas cell; a reaction cannot expose a full sheet.

All directional frames share one fixed cell grid, one feet baseline, and consistent transparent padding. Measure the opaque subject height in source pixels and calculate Godot `Sprite3D.pixel_size` as `intended_world_height / opaque_frame_height`; do not eyeball scale independently for desktop and tablet. The manifest records both values and the calculated result. Tablet and distance captures must prove that minor enemies remain targetable and bosses preserve their intended dominance.

### Persistent-kit and faction continuity

Cobie, the healthy/critical portraits, Pawstol/Barkshot/Fetch Launcher viewmodels, HUD, twin-stick controls, core pickups, and Golden Tennis Ball form one persistent kit. They do not receive unrelated redesigns per mission. Thin biome overlays such as frost or rain residue are allowed only when silhouette, scale, state readability, and provenance remain intact.

Compliance enemies share visual DNA without becoming clones: municipal teal structure, officious box/clamp shapes, warm threat telegraphs, cyan technological weak points, and one unmistakable role silhouette. Image generation produces concepts and turnarounds only. Blender owns deterministic final geometry, cameras, lighting, rigs, and directional renders. Character sheets use neutral lighting, transparent backgrounds, consistent padding, a fixed feet/hover baseline, and profile-driven atlas dimensions—never a globally hard-coded cell size.

## HUD, touch, and typography

UI uses bold condensed display type for identity and a highly legible sans-serif for instructions, captions, numbers, and touch labels. Hierarchy comes from size, spacing, containers, icons, and contrast—not repeated outlines or oversized text.

HUD and touch presentation must fit 16:9, 16:10, tablet 4:3, and ultrawide. Respect safe-area insets. Touch controls need authored idle, pressed, held, cooldown, and disabled states; left/right sticks remain visually distinct from action buttons. Controls may never cover health, ammo, current objective, captions, or boss health.

## VFX language

- enemy hit: compact warm spark/debris plus target reaction;
- weak point: cyan/gold flash with readable state change;
- shield: directional blue-white plane, stress cracks, then a bounded break burst;
- explosion: bright core, short debris, smoke that clears quickly;
- secret: tennis-ball gold pop, concise particles, and unmistakable caption/audio;
- player damage: directional indicator and portrait response, never only a full-screen red wash.

All effects have reduced-flash and lower-density variants, bounded lifetime, pooled or capped ownership, and a performance budget.

## Prohibited placeholder treatments

- visible unstyled CSG on the critical route;
- stretched spheres as final trees or vegetation;
- flat beige slabs with invisible damage behavior;
- duplicated locomotion cells represented as unique animation;
- baked text or field lines repeating inside tiling materials;
- generic labels where an authored sign/icon is required;
- procedural circles and fallback glyphs represented as final touch art;
- unmanifested one-off generated images without editable or reproducible source.

## Canonical review views

The fixed review set is title, mission selection, Salmon Creek opening, sports-field encounter, shed, laboratory, tunnel, Walker arena/defeat, Vancouver waterfront, Mount Hood foundry pilot, and 4:3 touch HUD. Capture before and candidate views at the same revision-controlled staging, seed, aspect, quality tier, and frame. Visual differences prompt review; only malformed captures, missing assets, safe-area failures, and measured budget violations fail mechanically.

## WCB-SC1 Salmon Creek route refinement (2026-11-11)

The mission identity stays rain-soaked Pacific Northwest municipal sports grounds concealing Animal Compliance infrastructure. The route progresses from staggered fir silhouettes and a warm cedar shed gateway to overhead utility trays, bone-enamel inspection bays and an ochre impound crane. Cream practical light separates interior paths from dark recesses; reduced interior fog preserves depth. The inspection arch stays open and all Foundry geometry is presentation-only. Verdict signage changes with Walker phase and becomes “GOOD DOG STATUS: UNDENIABLE” on defeat. The Golden Ball has a 3.5-second protected in-world victory beat before the results screen.

The new Walker is an authored industrial biped with broad teal torso, ochre armor, hydraulic legs, front sensor and cyan core. Its fixed-camera Blender atlas uses measured feet/opaque-height metadata instead of viewport-specific sizing. Its geometric finish is intentionally a candidate for human style review beside the older generated enemies. The November 17 Walker pass preserves facing through attacks, bracing, hits, stagger and collapse. Older enemy sheets still need scale measurement. See ASSET_MANIFEST and WORLD_CLASS_BUILDOUT_LOG for source and validation.

The Walker approach gains low industrial guardrails with ochre caps and steel ribs, authored in the facility source over separate gameplay-owned collision. Their purpose is to keep ordinary evasion on the narrow connector and its outer lab shoulders; they do not widen or bypass the gate.

### November 17 pursuit and facility pass

The turf theft and the arena claim use the same ochre felt ball with an inset ivory seam. The retrieval drone carries it toward the cedar shed while the player keeps control. At the shed a conduit runs from the power switch to the shutter motor. Molten ochre flanges and a six-rib pump mark the lower tunnel lane. In the lab the floor stripe turns toward the release station, where twin green accumulator cells feed the relay. Shutter and bay signs acknowledge the switches visually. These pieces share the eight existing facility material batches.

### December 11 • Afterlight, private local.7

The park belongs to one civic department, from open-air pitches to the final hearing. Use a dark teal structural line, varnished wood, stamped brass, warm enamel signs and a circular paw seal. Against the storm, the shed gable is the first destination. Keep the stolen ball clear of the brightest bulbs. Rain scatters light in a soft halo around the lamps. Outdoors the silhouettes step back through two layers of Douglas fir into the ridgeline. Indoors, low light at the wall bases should seat cabinets on the floor.

| Area | Most legible from a distance | Detail at walking distance |
| --- | --- | --- |
| Field | Amber gable, paired banks of floodlights, emerald ground | Clipped grass, seam of the gold ball, bolted sign frame |
| Equipment shed | Line of lockers, green and amber status lamps | Clear finish over offset maple, grain and floor fasteners |
| Maintenance | Cold pools along the raised lane | Pressed steel lozenges, recessed bolts and worn joins |
| Compliance | Pale floor against shaded gantry, turquoise route | Grout, glaze variation and repeated scanner teeth |
| Hearing | Gallery framing the Walker, light around the recovery point | Fitted dark panels, safety stripes and stamped tickets |

The Compatibility shader derives material relief from two slope channels. A third holds roughness. A small analytic reflection follows the camera beneath the practicals. The result approximates reflected light. It cannot mirror actors. The separate lamp layer keeps ordinary depth testing, so a wall can occlude it. Avoid full-screen bloom. Read the actual floor and sign from eye height at 4∶3 and widescreen before moving any prop. Keep unlit depth cues on the glove and the edge of the status plate.

The Compliance Hound uses eight views per pose, 192 px cells and a 156 px ground line. The nominal standing silhouette is 112 px high over 1.456 m. Its paws and collar set the stride. Leave that motion to the atlas. Rigid actors ease into a step by distance travelled. Keep the two wing roots independent. Movement on Cobie’s foreleg follows gait, sideways lean and landing and yields to the motion preferences. The player collision and camera keep ownership of movement.

In the beta routes, distinguish Rain City by its ferry and harbour lights, Hood by clearings between snowy firs and the chalet, the Moon by the service hull and exposed trusses, and Ventura by the passenger wheel and seaside kiosks. Rain City floors keep one filtered color map for Web. Every scene uses original architecture. Keep the scenery outside the playable lane and preserve the current mission order.
