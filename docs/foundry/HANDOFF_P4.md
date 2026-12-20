# BrickFrontier · Studio and city interaction

## Playing

- F10 or Back + Start opens FoundryStudio in gameplay. Use LB/RB to change tabs, Start or F10 to apply and close, B or Escape to cancel.
- Adjust clock, freeze, weather and fog on the scene page. Color controls include exposure, contrast, saturation, HDR tone mapping and bloom. These adjust scene rendering and do not switch Windows HDR on.
- Surface controls tune the live material uniforms. Quality includes camera FOV, sampling, render scale, shadow options and near stud visibility. Some controls depend on renderer support.
- Display choices are local in user://foundry_studio.cfg. Save world time and weather with F5. Repair Current Block is available in Creative.
- On a standard XInput controller, press a button to switch to that pad. Use LT to remove and RT to place, LB/RB to select slots. Hold Back for slower right-stick aiming. Back + R3 is still the city shuttle. Drive with RT and brake or reverse with LT.

## Integration

- Retain the schema 2 archive and version 3 city delta. New parts carry optional fractional offsets for exact face contacts. Picking, mesh transforms and physics use them. Decorative shapes use bounding boxes and occupancy masks.
- Old broken roads with stored hit coordinates recover the deck around the cut when loaded at near detail. Use repair for damage without coordinates. Moving buildings or changing procedural layouts can affect the appearance of older worlds.
- The city uses instanced street details, additional shop fronts and roof profiles, varied light emission and weather-reactive materials. Wheel contact follows graded streets and wet/snow grip transitions progressively.
- tests/city_interaction.gd covers inventory trigger releases, plate seating, stripe cuts, recovery and vehicle exits. tests/studio.gd covers all pages, live preview and cancellation. The verification workflow also runs the studio test in software OpenGL.
- The local headless audit counted 483,528 tags and 494 resident batches. Visible draw calls, frame pacing and process RAM still require hardware measurement.
