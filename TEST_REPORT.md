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
