# "Beginners, Please", and the noises of The Unplace

Where the music and the sounds of The Unplace come from, how to make them again, and who may use them.

## The score

| | |
|---|---|
| File | `assets/music/unplace/beginners_please.wav` |
| Title | "Beginners, Please": the call that goes through a theatre when it is time to go on stage. In The Unplace nobody has ever called it |
| Length | 8,232,000 samples at 48,000 a second: 171.5 seconds. The whole file goes round, from the last sample to the first |
| Format | WAV, 16 bits, stereo, with triangular dither |
| Loudness | -19.7 LUFS over all, loudness range 8.2 LU, true peak -6.4 dBTP (ffmpeg, `ebur128`) |
| SHA-256 | `5685d3577b0aea42a8a3197c0554845a8b3a4301a2434c34fa82450e70880521` |

**It is a program.** `tools/unplace/score.py` holds the piece as data, every chord, every note of the tune, every part, and the tempo from beat to beat; and after that the instruments, the rooms and the mixing desk as formulas. It was written for The Human Simulator on 28 December 2026 by Claude (Anthropic's AI model Claude Opus 5.6, in Claude Code), at David VanWormer's request.

**What went into it:** sums of sines, noise out of a random number generator, filters, delays and envelopes, all of them written out in that file.

**What did not:** no recording, sample, loop, SoundFont, instrument preset, impulse response or MIDI file from anywhere; no service or model that makes music or sound; nothing that was downloaded. No existing melody, film or television music, song or artist was quoted, transcribed or used as a pattern, and none was supplied as a reference. The tune and the harmony grew out of one idea: four notes, D E G A, that belong to every chord in the piece. Nobody has compared it with all the tunes there are, so a likeness somewhere would be an accident, but it could not be ruled out by any test.

It has nothing to do with "Sun Silence of the Spin Trail" by David & Otto. That recording and its layers are untouched. Only its loudness and its balance of high and low were measured, so that going from the one to the other is not a jump in volume.

### Making it again

    /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/unplace/score.py

About a minute, and 2.6 GB of memory. With `-- --stems <folder>` every player is written to a file of its own as well. Blender is only there because its Python has numpy; nothing of Blender itself is used.

- Blender 5.3.0 (build 02f0899d78e3), with Python 3.13.13 and numpy 2.3.4, on an Apple Silicon Mac (arm64, macOS 27.3.1)
- Seed: `SEED = 1983`. Every player has dice of its own, made from the seed and its name
- Rendered three times on that computer with the same result to the last bit. On another processor, or with another numpy, the last bits may come out differently; to an ear it is the same

## The noises

The 56 files `assets/sounds/un_*.ogg` (mono, 44,100 a second, Ogg Vorbis, 135.0 seconds in all) come from `tools/unplace/sounds.py` in the same way: pulses, noise, filters and echoes, seed 1983, no recording, no voice of any person, no generator. The voices are a buzz and a few resonances; they say nothing in any language. What sings or rings keeps to the notes of the score. The Vorbis encoder is the one in Blender's `aud` (FFmpeg, libavformat 62.12.100).

    /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup -P tools/unplace/sounds.py

Rendered twice with the same result to the last bit as well. SHA-256:

    650d06e64ac9bb263bbdb46e77be1151fc1a7c1bb7e7931ff753ad14018a2446  un_applause.ogg
    55da6338b637571241a6db348b4548e2acfc1ea5eed501d7a9fa895c19e3d967  un_bell.ogg
    6e89b422c9f3638165d1f1b6b7b46cb2d522dd9482b425984f8a5ac355e8efee  un_calf_1.ogg
    ebe23faebdce3079b88d30cc0a7f3f3cf433d433575afca533029b835b418500  un_calf_2.ogg
    9ba65a9f4926c8bbd5bbf760aca71dbb2682be7cd9c93321c2f66a924e8dbad0  un_canvas.ogg
    90fe48cf5690acd862a894274e35e8cde799b04575465f9b7a0f85e5feec3759  un_chair_moo_1.ogg
    e6cdbfaef1395086423f12d986b7096da5d51d03f3732cafc28f81da40a2cd59  un_chair_moo_2.ogg
    d692059dbbe2cc8efe71cbaf7da9b2b4a351f8c252408d07827d91bc4bba74cf  un_chair_moo_3.ogg
    8ff7a2e00a9e9a9c9d30f1daec91bde60a4fc239e03452be8c619a9190912078  un_chair_step.ogg
    567b39e95987ffc8ae970b379b7fbd3b7bce1289f9a4d079223908ff14ebbbcf  un_cue.ogg
    7823fc0aed66f9c3dcc2159a8063dcdac9f2fd5308e7eaa810a5e371d869ceaa  un_door_in.ogg
    e0b69c880e446d1a2deb9bf300506696f922a2d96690de058e2a695475737b75  un_door_near.ogg
    19f5979b0e3fb8022296e3bb0737074e6fc63a9c1ce635c133f7ec3ed146fa35  un_door_out.ogg
    91983d98c9a11910eafb7d8d40abb5aa69c77bc69b422d560dfcd307c43f3d48  un_hedge.ogg
    589b2862a5d64fccfd33fb6a4e8ad65bae78205b3192c09217f1fdc7920c8d3b  un_hush.ogg
    1d5a88b251c4425c4f0800d210aadfcfb42572954f0f72b6fde65e6083b409f2  un_milk.ogg
    53219cb6ec6e0c45c3d94760d3f9d5d68c96d26dc29da2d3cf23bcfe4b118db4  un_moon_in.ogg
    ca00fa522d48eca519f937025df6b9b9533b2e386206d3a45283f6157b9e7be0  un_moon_out.ogg
    7d864c7cf44106b07562acce4fd134997df1481dc74a405956dbebc99ce7b1b9  un_moon_rise.ogg
    a69f92d321f39114e24b0278ea2713d72f7730632c9a4223c547c8d75e85c387  un_moon_say_1.ogg
    96246d3770b0dadd4a53243676c5aad7b33853e65c43a3e13c3e66faddeea245  un_moon_say_2.ogg
    cadd4bf24a616cdc9c509a9185082b2d9198b17b6ae19b8568a4a6a389f54423  un_moon_say_3.ogg
    8829dcd566be4cf4ce22597d04796b3a71f05796f697f893d192be3b5320f159  un_moon_yawn.ogg
    6dfdeba1a6b27a23579f9c3e10b0c8c0ba2d765d8eddecbe0ddc8da6661b8589  un_quilt.ogg
    97f88f068c17cf630f48dc14c4abdaedc10443e557cbb80b7417c45bc0e82a02  un_rope.ogg
    98748035d46cfa7440acfd3b04092a8bfedc207dae1a56182818175e93700859  un_saucer_1.ogg
    bf4f483e03188c9491c3f3122e53e73d4317d1527d46647f25765b154722198a  un_saucer_2.ogg
    c460ef1d7276db64a759372dad008d1f48133e01c8f8033314c0221503394dd7  un_saucer_3.ogg
    69d7b53425a2036beee3a1a40be87166f7a9ffa4498f0f199f77f952ecc8183f  un_say_aunt_1.ogg
    ddaa04fabead7de1d7634bc93480030fb58f51c49ea6429c72963469dc2382e8  un_say_aunt_2.ogg
    03ae9d308781ad0ce24623964a8308c3183ee311f9536d66200ee5edd33ee741  un_say_aunt_3.ogg
    f214ec6751cb9bd95726b031b6299f369b3c36dc01131dd57076f33791af8c21  un_say_aunt_4.ogg
    44b48e39f4668d6d4a227bfcbf6022993793c1688346409910f0b9395d9393df  un_say_paint_1.ogg
    751773f931d4480d3f0f004a64491be98453b1074f98e294a27a104745f5a9f7  un_say_paint_2.ogg
    0f11b72993257225f60b3079773c5a8be704cc9f55528ab4fd9b1418b13771bd  un_say_paint_3.ogg
    6a5477bd9dd0001f822139995fdb1dff1120c78f8eaf7f6a401fc29f4228c3a9  un_say_paint_4.ogg
    24bbaef715908b84b5a8e9066f52b395ba0765fc2a824670abdde1959b623261  un_say_queue_1.ogg
    9f8efccd916596590bf60a46401bf72ae4d48dcd17d615c380d34e50f0b52ae2  un_say_queue_2.ogg
    087f1ae5866cc873c879196cfab05d512332ff7ed6df00a0565e0ad5ea867149  un_say_queue_3.ogg
    01e1b1bdac276da0cc280aa359d5d9f7138e422b577f9b0117b7a76b9cfce46f  un_say_queue_4.ogg
    6c931648e5e3d2455032d8fe1e6f124affbc4215a88a8e17e667532e1de59ce2  un_say_tuffet_1.ogg
    6a4fef578478528acfe1df8a0594a6d8d68721efa45dac188addedab8fa385ff  un_say_tuffet_2.ogg
    3d133502f924e8090da67e7d986f5f28199d3a57c9478fcd47545d44b3b635e3  un_say_tuffet_3.ogg
    874371b34f1104a3c86241fc2896da2022aa9aa3c88eef32ce52b799ffbdcf1a  un_say_tuffet_4.ogg
    a003125a7f364eeb1cf55bd2e27c6af50db44a63ad7a52afe2d458f90afe37f5  un_say_usher_1.ogg
    4549811705dbedfb926d75394d119e2373f9d48be9b754e0c3e657d0f7602352  un_say_usher_2.ogg
    4d85ed7992302d6ea74afe0a09f4dc9229172d9e77e9ef6e4a74296a01f8443f  un_say_usher_3.ogg
    5182162f64851e6642d35b6a4aab3ded296a401db97c4e79391fcc0306dd025a  un_say_usher_4.ogg
    6094b647db092dab2cc5b8d289edf7f9cbf0fd22fb73222f4a5f8c2b9de09da7  un_sing_1.ogg
    4dad4fbbf3122a397d3b79fdeb043e9a75e1ff9902f45d8531613688d22ba44b  un_sing_2.ogg
    7a830424279a8c125384f20e7b182c28b5196f0c2b288928adf5a83bf96b8e17  un_sing_3.ogg
    5660db77102763517ce3d89b74b64d02505e0fe57606ee500a6c54c70d957462  un_sing_4.ogg
    d2102d0b2a0a212107c7c004a798c39086e2af918e179653703455df676d97a2  un_sing_5.ogg
    a7889b39f826f1d0fd032cee871aabbd2a793ac31ad8f73a93caea69b2f8e935  un_sugar_buzz.ogg
    37adbbaba8ebc592f86f8dc7483ef65f27b5d0a5b0e5e8eadbdb18b13dbd29f0  un_sugar_catch.ogg
    792644f722ede6da5cc10a7863579facd0b6b0b4ea113ec19b77acf23583ab8d  un_tuesday.ogg

## Rights

Made for The Human Simulator, for David VanWormer to use as part of it.

No third party's recording, melody or data went into it, so as far as is known there is nobody else to ask, to pay or to name. The licences of the tools (Blender: GPL, numpy: BSD, FFmpeg and libvorbis) cover the tools, not what is made with them. How far a work that was written by an AI has a copyright of its own is answered differently from country to country, and this paper does not settle it.
