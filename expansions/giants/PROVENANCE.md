# Asset Provenance & Attribution — `res://expansions/giants/`

All code, 3D models, PBR textures, shaders, and audio in this expansion are **100% original procedural creations** generated specifically for *The Human Simulator v0.18.0* with **zero copyrighted third-party assets, zero external downloads, and zero network calls**.

## Reproducible Asset Generator
The single Python script `tools/generate_giants_assets.py` (included in this package; requires only Python 3, NumPy, and Pillow) deterministically reconstructs every binary asset in `res://expansions/giants/assets/`:

### Original 3D Models (glTF 2.0 Binary / `.glb`)
- `assets/models/pelagic_leviathan.glb` — ~84.6m sculpted articulated Pelagic Baleen Leviathan (`PelagicLeviathan`, `HeadUpper`, `LowerJaw`, `PectoralLeft`, `PectoralRight`, `TailSeg1`, `TailSeg2`, `TailFluke`) with embedded 1024×1024 PBR maps.
- `assets/models/forest_guardian.glb` — ~17.5m sculpted articulated Night Forest Guardian (`ForestGuardian`, `Torso`, `Head`, `ArmLeft`, `ArmRight`, `LegLeft`, `LegRight`) with embedded 1024×1024 PBR maps.

### Original PBR & VFX Textures (PNG)
- `assets/textures/leviathan_albedo.png`, `leviathan_normal.png`, `leviathan_roughness.png`, `leviathan_emission.png` (1024×1024, multi-octave fBm + pleated belly & bioluminescent flank constellations)
- `assets/textures/guardian_bark_albedo.png`, `guardian_bark_normal.png`, `guardian_bark_roughness.png`, `guardian_emission.png` (1024×1024, fissured cedar bark + emerald moss + glowing heartwood rune seams)
- `assets/textures/spray_mist.png`, `foam_ring.png`, `spore_glow.png`, `leaf_particle.png` (256×256 RGBA procedural VFX sprites)

### Original Procedural Audio (16-bit PCM WAV, 22050 Hz)
- `assets/audio/leviathan_call.wav` — synthesized sub-bass harmonic whale song
- `assets/audio/leviathan_gulp_splash.wav` — synthesized water-vortex rush & geyser splash
- `assets/audio/guardian_footstep.wav` — synthesized low mossy thud, timber creak & leaf rustle
- `assets/audio/guardian_chime_whoosh.wav` — synthesized woodland breeze & pentatonic hollow-wood chime

### Original Shaders & GDScript
- `shaders/water_swell_ring.gdshader`, `shaders/vortex_aura.gdshader`
- All scripts under `scripts/`, `demo/`, and `tests/`

## License / Usage
Original work created for *The Human Simulator*. This public source edition does not grant a new open-source license for original game code or assets.
