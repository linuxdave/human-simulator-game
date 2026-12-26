# Public source v0.20.0 — test report

The exact gameplay source and original authorized audio recording were retained from V20. The public source was imported into Godot 4.8 using an independent QA save namespace.

- **165/165 native automated gameplay regression tests passed**, including single-player and split-screen physics, original deep encounters, farm/jungle missions, save/reload/reset, ten simulated minutes of chaos, wardrobe/home and controller access, graphics checks and the soundtrack.
- Original music verified sample-for-sample: 168.8 seconds, the original 150-second continuous loop, uninterrupted across 17 area transitions, audio levels/mute and area crossfades.
- Windows x64 export succeeded with official Godot 4.8 export templates. All 2,316 packed resources independently checked for exact entry lengths and MD5 digests.
- The unsigned offline NSIS installer was independently decompressed and all 21 embedded payload files matched their source bytes, including the game executable, PCK, credits and license notices.
- These are automated native headless tests and binary/package verification, **not a physical Windows GPU or installer execution test**. Hardware performance and all real-world controller/driver combinations are not guaranteed. Known Godot teardown Resource/ObjectDB/RID diagnostics remain; no GDScript runtime errors were observed.

To rerun: Godot 4.8, open the project; from a terminal run `godot --headless --fixed-fps 60 --path . res://tests/run_all.tscn -- --test-save --report report.json`. Test execution takes several minutes.
