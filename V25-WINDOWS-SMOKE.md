# V25 on the Windows PC: one short look

For whoever checks the candidate on the PC with the RTX 3090. About half an hour, one round, no benchmark series. **On a copy of the save, never on the live one.** What was tested on the Mac is in `TEST_REPORT.md`.

| To take over | |
|---|---|
| Branch | `v25-strange-island`, in a clone without a remote. Nothing has been pushed, published or installed |
| Commit | The game and its export are `4782829ffc2c1713aed61b8d1baee15f526f7353`. Every later commit on the branch changes only tests and papers |
| Export | `build/v25/production`, made from that commit; `build/v25/qa` is the same game with the tests in it. Checksums: `build/v25/SHA256.txt`. The folder is not in git |
| Version | 0.25.0, in the footer, in the program and in the name of the save folder |
| Size | `Human Simulator.exe` 104,441,344 bytes, `Human Simulator.pck` 1,998,267,892 bytes, with papers and licences 2,103,254,454 |

## Before you start

1. **Take the export** named above, or build it again from the commit; `tests/qa_export.sh` makes both builds.
   **The private installer needs one word less:** in `installer.nsi`, `SetCompressor lzma` instead of `SetCompressor /SOLID lzma`. With the updater the files are too large for one solid block. Tried on the Mac, unsigned: one EXE of 1,265,014,278 bytes, and every file in it is right. No asset has to change.
2. **Copy the save.** Make a new folder, for example `C:\HS25`, and put a copy of `%APPDATA%\HumanSimulatorNative` into it. Then start the game from a command prompt like this, so that it reads and writes only there:

       set APPDATA=C:\HS25
       "Human Simulator.exe"

   (This is how Godot finds the folder on Windows. It has not been tried here, so look first whether a new `saves\0.25.0` really appears in the copy.)
3. Ultra, the size you play at, and **F3** for the numbers.

## The round

| | What to do | It is right when |
|---|---|---|
| 1 | Start it. Look at the clock until the title is there | **0.25.0** in the corner. Clothes, house and jobs from 0.24.0 are there, and `saves\0.24.0` in the copy is unchanged. Write down the seconds, and those of 0.24.0: it has more to load now, on the Mac 7.6 to 8.6 seconds for the world instead of 6.1 |
| 2 | Go from Le Petit Coin straight west, up into the woods. After some 35 metres there is a crooked brass post, then scraps of red carpet, a chair on its side and a lamp. The door is at x −136, z 12 | One finds it without being told by the map |
| 3 | Press **E**, wait, walk through | The picture goes dark gently and comes back in the other world. No bright frame, no hitch of more than a moment |
| 4 | **Look closely at everything near the first door:** carpet, chair, curtain, sky | No black, pink or blocky surfaces. The pictures in there are packed in a way that is new for this game (Basis Universal), and Windows has not unpacked them yet |
| 5 | Follow the carpet to the bed, then to the armchairs, and sit on one. Turn round quickly a few times | F3 shows at least what the city shows. Nothing flickers, and no grass or tree jumps |
| 6 | Listen | "Beginners, Please" comes in within five seconds, and the song by David and Otto is gone, not underneath it. After the way out it goes on where it stopped |
| 7 | Second player in (**2**), with two gamepads. One goes through the door, the other one stays in the woods | Each half has its own light. Both can lick, jump and use things. Leave with **1** and come back with **2** |
| 8 | Close the game while somebody is in there, and start it again | You are beside the door in the woods, with everything you have done |
| 9 | Take a car to New Nibbling, once by day and once at night (*Settings > Time of day*) | The billboards can be read from the car. The lamps on them do not flicker, and neither do the thin steel parts behind them |
| 10 | Pull the lever at the drawbridge, take a run-up and jump | Bell, lamps and gates first, then the ramp. The lamps take turns slowly. The car lands on the road, or gets wet and is back a moment later |
| 11 | Sail the pirate ship from the pier through the bridge | It opens by itself, the cars wait, and it shuts behind you |
| 12 | Read the log in `logs` in the copy | No line with ERROR or SCRIPT ERROR |

## If something is wrong

- **Black or wrong surfaces in there (4):** the file `<name>.import` beside the picture has `compress/mode=4`. With `compress/mode=2` it is packed the way the rest of the game is. That is a safe way back, but only for some of the pictures: the pack may grow by 149 million bytes at most (see `TEST_REPORT.md`).
- **Too slow in there (5):** write down draw calls, triangles and frames a second from F3, and at which spot. It has few draw calls and many triangles, so it is the graphics card that works, while in the city it is the processor.
- **Anything about the way in:** the door only takes whoever walks through it. *Pause > Go home* brings everybody out at any time.
