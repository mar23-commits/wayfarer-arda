# Rendering techniques and graphics settings

Marcus asked on 25 December 2026 for industry techniques and best practice, those that fit the game,
with settings to choose them (ray tracing, motion blur and the other usual ones). This file says what is
done and what is next, so that the work can be taken up again from here.

## Done and next
- [ ] 1. Water: one shader for every river, pool and sea (`shaders/water.gdshader`, `world/water_look.gd`)
- [ ] 2. Settings: presets plus a choice for each part (`world/graphics.gd`, `world/graphics_page.gd`)
- [ ] 3. Camera effects: motion blur, depth of field, film grain, vignette, sharpening
- [ ] 4. Ray tracing (off by default)
- [ ] 5. Smaller things: screen-space reflections on wet ground, exposure slider, HDR screens, area lights in windows
- [ ] 6. Tests, pictures, cost, a build
