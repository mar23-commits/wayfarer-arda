# Rendering techniques and graphics settings

Marcus asked on 25 December 2026 for industry techniques and best practice, those that fit the game,
with settings to choose them (ray tracing, motion blur and the other usual ones). This file says what
the game uses, where it is, and what was left out and why.

## Where things are
- `world/graphics.gd`: every choice, its values at Low, Medium, High and Ultra, and what it sets. A new
  one is a line in `OPTIONS` and its use in `apply`; the page and the tests follow by themselves.
- `world/graphics_page.gd`: the page (menu, settings, "All graphics settings").
- `world/quality.gd`: the four presets by name. A player's own choice is kept over the preset's until a
  preset is picked anew.
- `shaders/water.gdshader`, `world/water_look.gd`: all water.
- `shaders/camera.glsl`, `world/camera_effects.gd`: motion blur, chromatic aberration, vignette, grain.
- `shaders/rays.glsl`, `shaders/rays_smooth.glsl`, `world/ray_shade.gd`, `world/ray_land.gd`: ray tracing.
- To see any choice: a seventh word in a line for `tools/land_shot.gd`, such as `ray=2,blur=2,pan=2`.

## In use
| Technique | Where |
| --- | --- |
| Physically based materials: normal, roughness and ambient occlusion maps, triplanar mapping, procedural noise | since stage 1 |
| Soft shadows (four cascades, a sun with a real width) | setting |
| Global illumination: SDFGI, or screen-space (SSIL) | setting |
| Ambient occlusion: SSAO | setting |
| Ray-traced ambient occlusion | setting, off |
| Subsurface scattering (skin), translucent leaves, rim light on cloth, clearcoat on eyes | setting for skin |
| Water: Fresnel reflection, screen-space rays with the sky behind them, absorption by depth, refraction, caustics, foam | settings |
| Screen-space reflections on wet ground | setting |
| Volumetric fog with sunbeams | setting |
| Bloom, tone mapping (AgX, ACES, Filmic), HDR screens, brightness | settings |
| Anti-aliasing (FXAA, SMAA, TAA, FSR 2, MSAA), upscaling, sharpening | settings |
| Motion blur (tiles of the fastest speed, McGuire 2012 and Jimenez 2014), depth of field in talk, film grain, vignette, chromatic aberration | settings; only depth of field is on unasked |
| Levels of detail, visibility ranges, anisotropic filtering | settings |

## Ray tracing
Godot 4.7 has the way to the card's ray tracing, but no effect that uses it, so this one is ours. A few
rays from every second dot go out up to 8 m (1.4 m indoors) and one goes to the sun, against the real
meshes within 70 m; smoothed, and laid over the picture where the sky's light is kept out. Leaves, grass,
water, people and beasts are not in it (SSAO goes on beside it for those). It is right but quiet: shade
under eaves, at the foot of walls and in lanes. A GTX 1080 can run it only without ray tracing hardware,
so slowly. No speed has been measured on a real card.
Reflections and bounced light by rays would need every material reachable from one shader, which the
engine cannot do yet.

## Left out, and why
- Planar reflections: the land would be drawn twice, and Godot cannot cut a mirrored camera at the
  water's face. Screen-space rays give the same picture for a tenth of the cost, but what is outside the
  view is not mirrored (the sky is, there).
- Automatic exposure: the light is set by hand for each hour; it would fight with that.
- Parallax mapping on the ground: the grass covers it.

## Next, if wanted
- Ray-traced sun shadows; area lights in lit windows at night.
