# V0.26.0 release validation

Version 0.26.0 family runtime was installed and verified on an RTX 3090. Actual testing included crash and player ejection, shop interactions, destructible props, copied-save migration, and second-player simulation wake. The repaired first-use shader preparation was tested from the V25 cache: longest first crash stall 0.19 s, ten shop checks maximum 0.20 s, first-use tests 4/4 (maximum 0.21 s). The copied save carried over all 356 values; clean launch, play and exit verified. Original 541 real-profile files remained unchanged. Public installer is separately packaged offline; no private updater or credentials are included. The new game features, textures and quality settings match the tested release.

Original candidate 3440×1440 High city drive 54 → 75 FPS, split screen 33 → 47 FPS; 1% lows 41 → 60 and 22 → 32. Ultra 52 → 73 and 31 → 44 FPS. The repaired build focused on first-use shader stalls rather than rerunning the performance suite. Guest wake passed 28/28; isolated café clutter passed after the test put the guest at the table rather than 61 metres away. This is a targeted regression, not exhaustive compatibility, photosensitivity, controller, audio or long-play certification. Tidecrown remains disabled.

## Previous testing

# V0.25.0 release verification

The matching family Windows runtime passed targeted covered High-quality tests on an RTX 3090 for the new realm, world transitions, independent split-screen and drawbridge. The exact production game and subsequently installed family game each launched and quit successfully on isolated copies of existing saves. All 32 family payload files matched their manifest, and all 505 original save/profile files were unchanged after installation. No previous texture was missing; all 154 new textures decoded at their intended dimensions with mipmaps (152 in Basis format). No graphics quality was lowered to fit an installer.

Development tests included 11/11 realm, 14/14 drive, 5/5 music and 34/34 save checks, including a save round trip using the exported game. The single earlier core regression involving hat dialogue was repaired and retested. Some high-contrast passing camera motion remains possible; the new routes passed targeted covered tests, not exhaustive photosensitivity testing. Tidecrown remains hard-disabled. A reproducible three-object reference warning at shutdown is a known nonblocking issue. Real controllers and all hardware configurations were not exhaustively tested. No repeated performance grid was run. The public source/export and separate lossless offline installer were audited independently; native execution of the public installer is not claimed.

# V0.24.0 release verification

The tested family Windows build incorporates the repaired camera; 2,510 of 2,510 headless checks across 158 runs passed on the development host. Targeted RTX 3090 covered proof, camera traces at 30, 35, 60 fps and real-time walking, driving, sewage pool and flume, split screen, rewards, save migration, and copied-profile title/play/quit checks passed. The original snowy market camera cut is eliminated in the tested route. The High split-screen benchmark at 3440×1440 measured approximately 29–33 fps on a CPU-limited four-core machine, not a promised minimum. Local passing contrast, rare camera motion, and a non-repeating one-frame object pop remain known limitations; no comprehensive photosensitivity or real-controller certification is claimed. Tidecrown is hard-disabled. Public packaging is separately audited and omits private updater infrastructure; authorized original music and its stems are included.

# V0.23.0 release verification

The exact 0.23.0 family Windows runtime passed covered proof, Enormouth, Ultra split-screen and solo city walks, and Ultra solo flume on RTX 3090. City tests had zero light or whole-picture jumps, with known motion-only contrast and small individual red spots at three per second. All 27 installed files verified, copied-save migration round-tripped and preserved existing progress, and title/play/quit smoke passed. Tidecrown remains locked for both players. Slow look speed recommended; this is not certification or exhaustive photosensitivity testing. Public packaging is separately audited; the public edition omits private update infrastructure and includes authorized music.

# 0.22.0 test report

The family Windows release was tested at High quality on an RTX 3090, with four covered split-screen tests (night/morning flume, burp, dragon) at no more than two flashes per second; the exact production game started and quit normally on an isolated profile. All 27 payload files and the update manifest verified. Save migration 20/20, and the prior family saves were backed up. Mac-side regression and targeted release tests were 1,480/1,480, with 41 covered visual runs. Tidecrown remains locked. Ultra, all real controllers, and all hardware/scene combinations are not guaranteed. The public package uses the same gameplay and save namespace but removes private release infrastructure and private identity references. It is a separately built offline installer; no public Windows installer execution test is claimed.

This is an early playable preview. Tests that deliberately exercise visual artifacts must be performed with off-screen/covered rendering by developers, never displayed to players.

To rerun ordinary headless regression with disposable saves:
`godot --headless --fixed-fps 60 --path . res://tests/run_all.tscn -- --test-save --report report.json`

Later covered tests on the successor identified brief high-contrast transitions (up to three per second) in a particular close-up Enormouth observer view and abrupt camera movement in the new city. These issues are being addressed; they are not evidence that all scenes are flash-free. Tidecrown stays hard-disabled.
