class_name Signs extends RefCounted
## Everything that is written in the world is painted on a board, and every board hangs or stands on something.
## The pictures are painted beforehand from this table by tools/paint_signs.gd: letters that fit, margins, a little picture for whoever cannot read yet,
## and smaller copies for the distance. Nothing here is loose lettering. That is only for what speaks to the player: speech, prompts and the way to a mission.

const AT := "res://assets/signs/"
## size: metres. look: what it is made of. lines: from the top, each with its share of the height. strip: where words come and go (x, y, wide, high; metres from the middle).
const ALL := {
	# Mount Stinkmore and the Number Two Works
	"dump_gate": { "size": [10.0, 2.1], "look": "wood", "lines": [["MOUNT STINKMORE", 1.0]], "small": "Rubbish welcome. Please hold your nose.", "icon": "dookie", "margin": 0.155, "ground": "2f5d3a", "ink": "ffe9b0", "dots": 244 },
	"dump_works": { "size": [5.4, 1.7], "look": "enamel", "lines": [["THE NUMBER TWO", 0.5], ["WORKS", 0.5]], "icon": "dookie", "ground": "4a3a1c", "dots": 260 },
	"dump_hall": { "size": [8.0, 1.16], "look": "wood", "lines": [["SORTING HALL", 1.0]], "icon": "sort", "ground": "1f4f6b", "ink": "fff4d6", "dots": 244 },
	"dump_meter": { "size": [4.88, 4.88], "look": "dial", "zones": [["MEH", "2f7d3a", "fff2cf"], ["WHIFFY", "8fa31a", "26140a"], ["STINKY", "e0a010", "26140a"], ["OH NO", "d65a10", "26140a"], ["KABLOOEY", "9e1c16", "fff2cf"]], "title": "DOOKIE METER", "icon": "dookie", "ground": "dcc58c", "ink": "3a2416", "dots": 244 },
	"dump_muncher": { "size": [2.7, 0.46], "look": "wood", "lines": [["THE MUNCHER", 1.0]], "ground": "8a2f1c", "ink": "ffe9b0", "dots": 400 },
	"dump_king": { "size": [2.4, 0.86], "look": "wood", "lines": [["KING DOOKIE", 1.0]], "small": "Bouncing allowed. No licking.", "margin": 0.12, "icon": "crown", "ground": "5a2f16", "ink": "ffd873", "dots": 400 },
	"dump_scale": { "size": [3.1, 0.80], "look": "screen", "icon": "kilo", "strip": [0.36, 0.0, 2.14, 0.66] },
	"skip_paper": { "size": [2.0, 0.66], "look": "enamel", "lines": [["PAPER", 1.0]], "icon": "paper", "ground": "1c4f9c" },
	"skip_glass": { "size": [2.0, 0.66], "look": "enamel", "lines": [["GLASS", 1.0]], "icon": "bottle", "ground": "237043" },
	"skip_tins": { "size": [2.0, 0.66], "look": "enamel", "lines": [["TINS", 1.0]], "icon": "tin", "ground": "a86a08" },
	"skip_rest": { "size": [2.0, 0.66], "look": "enamel", "lines": [["THE REST", 1.0]], "icon": "boot", "ground": "9c2a20" },
	"job_feed": { "size": [2.6, 1.24], "look": "board", "title": "FEED THE MUNCHER", "lines": [["Throw 10 poops into the orange mouth.", 0.5], ["Pull the lever for a fresh one.", 0.42]], "icon": "dookie", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_sort": { "size": [2.6, 1.24], "look": "board", "title": "SORT IT OUT", "lines": [["Throw 8 things into the right skip.", 0.5], ["Each skip has a picture of what it eats.", 0.42]], "icon": "sort", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_plunge": { "size": [2.6, 1.24], "look": "board", "title": "GOLDEN PLUNGERS", "lines": [["Find 7 golden plungers on the dump.", 0.5], ["One is very high up. One is very wet.", 0.42]], "icon": "plunger", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_tales": { "size": [2.6, 1.24], "look": "board", "title": "ALLEY TALES", "lines": [["Find 12 little stories in the alleys.", 0.5], ["Look behind the bins and under the stairs.", 0.42]], "icon": "tale", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_bells": { "size": [2.6, 1.24], "look": "board", "title": "DOORBELL DASH", "lines": [["Ring 10 different doorbells.", 0.5], ["You have 90 seconds. Then run.", 0.42]], "icon": "bell", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_ducks": { "size": [2.6, 1.24], "look": "board", "title": "DUCK RESCUE", "lines": [["Throw 8 lost rubber ducks into the pond.", 0.5], ["They have walked. They do not know how.", 0.42]], "icon": "duck", "strip": [0.0, -0.43, 2.36, 0.24] },
	"job_cheese": { "size": [2.6, 1.24], "look": "board", "title": "CHEESE ROLL", "lines": [["Catch 8 cheeses that roll down the hill.", 0.5], ["Pull the lever. Then look behind you.", 0.42]], "icon": "cheese", "strip": [0.0, -0.43, 2.36, 0.24] },
	"to_top": { "size": [1.50, 0.34], "look": "wood", "shape": "right", "lines": [["TO THE TOP", 1.0]], "ground": "e8e2d2", "ink": "5a3216", "dots": 512 },
	"to_works": { "size": [1.90, 0.34], "look": "wood", "shape": "right", "lines": [["NUMBER TWO WORKS", 1.0]], "ground": "5a3216", "ink": "ffe9b0", "dots": 512 },
	"to_hall": { "size": [1.60, 0.34], "look": "wood", "shape": "left", "lines": [["SORTING HALL", 1.0]], "ground": "1f4f6b", "ink": "fff4d6", "dots": 512 },
	"to_city": { "size": [1.50, 0.34], "look": "wood", "shape": "left", "lines": [["NEW NIBBLING", 1.0]], "ground": "2467b0", "ink": "ffffff", "dots": 512 },
	"to_pond": { "size": [1.90, 0.34], "look": "wood", "shape": "right", "lines": [["POND (NOT SOUP)", 1.0]], "ground": "3f7a2c", "ink": "fff4d6", "dots": 512 },
	"dump_pull": { "size": [1.10, 0.34], "look": "wood", "shape": "left", "lines": [["PULL ME", 1.0]], "ground": "ffc53d", "ink": "3a2416", "dots": 512 },
	"dump_rinse": { "size": [1.70, 0.34], "look": "wood", "shape": "right", "lines": [["RINSE-O-MATIC", 1.0]], "ground": "2a86a8", "ink": "ffffff", "dots": 512 },
	"dump_summit": { "size": [2.6, 1.1], "look": "wood", "lines": [["TOP OF THE HEAP", 1.0]], "small": "36 metres of other people's things", "icon": "dookie", "ground": "2f5d3a", "ink": "ffe9b0" },
	"dump_flush": { "size": [2.2, 0.86], "look": "wood", "lines": [["ROYAL FLUSH", 1.0]], "small": "Sit down. Hold on tight.", "margin": 0.125, "icon": "crown", "ground": "3d2a5c", "ink": "ffd873", "dots": 400 },
	"tank_gravy": { "size": [2.6, 0.62], "look": "enamel", "lines": [["GRAVY (IT IS NOT)", 1.0]], "ground": "5a3216" },
	"tank_peas": { "size": [2.6, 0.62], "look": "enamel", "lines": [["PEA SOUP (NOPE)", 1.0]], "ground": "45671c" },
	"tank_choc": { "size": [2.6, 0.62], "look": "enamel", "lines": [["CHOCOLATE (NO!)", 1.0]], "ground": "4a2412" },
	"tank_bath": { "size": [2.6, 0.62], "look": "enamel", "lines": [["BUBBLE BATH (HA)", 1.0]], "ground": "8a6a34" },
	"egg_bert": { "size": [1.9, 0.60], "look": "wood", "lines": [["EGGBERT", 1.0]], "ground": "f1e6cc", "ink": "5a3216", "dots": 400 },
	"egg_na": { "size": [1.9, 0.60], "look": "wood", "lines": [["EGGNA", 1.0]], "ground": "f1e6cc", "ink": "8a2f5a", "dots": 400 },
	"dump_buns": { "size": [2.2, 0.80], "look": "wood", "lines": [["NOT A BAKERY", 1.0]], "small": "Drying. Please do not taste.", "margin": 0.155, "ground": "e8c98a", "ink": "5a2f16", "dots": 400 },
	"dump_loos": { "size": [1.9, 0.60], "look": "enamel", "lines": [["LOOS", 1.0]], "icon": "dookie", "ground": "14466e" },
	"dump_gas": { "size": [2.5, 0.92], "look": "wood", "lines": [["SPARE TOOTS", 1.0]], "small": "40 000 of them. Do not bounce.", "margin": 0.125, "icon": "dookie", "ground": "56701c", "ink": "fff2cf", "dots": 400 },
	"fun_flume": { "size": [2.6, 1.0], "look": "wood", "lines": [["LOG FLUME", 1.0]], "small": "You will get wet. Not with water.", "margin": 0.125, "icon": "dookie", "ground": "7a3f1c", "ink": "ffe9b0", "dots": 400 },
	"fun_museum": { "size": [4.6, 1.05], "look": "wood", "lines": [["THE POO-SEUM", 1.0]], "small": "Seven famous ones. Please do not lick.", "margin": 0.125, "icon": "dookie", "ground": "7a1f2b", "ink": "ffe2a8", "dots": 300 },
	"who_mouse": { "size": [1.90, 0.34], "look": "wood", "lines": [["MOUSE (LIFE SIZE)", 1.0]], "ground": "5b5148", "ink": "fff4d6", "dots": 512 },
	"who_rabbit": { "size": [1.90, 0.34], "look": "wood", "lines": [["RABBIT (ONE HOUR)", 1.0]], "ground": "8a5a2c", "ink": "fff4d6", "dots": 512 },
	"who_cow": { "size": [1.90, 0.34], "look": "wood", "lines": [["COW (NOT A PIZZA)", 1.0]], "ground": "2f6b3a", "ink": "fff4d6", "dots": 512 },
	"who_wombat": { "size": [1.90, 0.34], "look": "wood", "lines": [["WOMBAT (CUBES!)", 1.0]], "ground": "6b4a7a", "ink": "fff4d6", "dots": 512 },
	"who_elephant": { "size": [1.90, 0.34], "look": "wood", "lines": [["ELEPHANT (SMALL)", 1.0]], "ground": "4a6272", "ink": "fff4d6", "dots": 512 },
	"who_unicorn": { "size": [1.90, 0.34], "look": "wood", "lines": [["UNICORN (RARE)", 1.0]], "ground": "d8508c", "ink": "ffffff", "dots": 512 },
	"who_dragon": { "size": [2.00, 0.34], "look": "wood", "lines": [["DRAGON (STILL HOT)", 1.0]], "ground": "a8280f", "ink": "ffd873", "dots": 512 },
	"fun_henge": { "size": [2.4, 0.92], "look": "wood", "lines": [["LOOHENGE", 1.0]], "small": "Nobody knows who. Or why.", "margin": 0.125, "icon": "dookie", "ground": "3b4a52", "ink": "f4ecd8", "dots": 400 },
	"fun_beds": { "size": [2.7, 0.96], "look": "wood", "lines": [["BOUNCY CASTLE", 1.0]], "small": "Economy class. Keep your shoes on.", "margin": 0.145, "ground": "b0406a", "ink": "fff4d6", "dots": 400 },
	"fun_cinema": { "size": [2.6, 0.96], "look": "wood", "lines": [["SOFA CINEMA", 1.0]], "small": "Tonight: nothing. Again tomorrow.", "margin": 0.145, "ground": "1d2340", "ink": "ffd873", "dots": 400 },
	"fun_push": { "size": [2.4, 0.92], "look": "wood", "lines": [["DO NOT PUSH", 1.0]], "small": "Twelve fridges. One long noise.", "margin": 0.145, "ground": "9c2a20", "ink": "ffffff", "dots": 400 },
	"fun_bins": { "size": [2.3, 0.86], "look": "wood", "lines": [["BIN PARADE", 1.0]], "small": "Please salute.", "margin": 0.125, "ground": "2f5d3a", "ink": "ffe9b0", "dots": 400 },
	"tank_soap": { "size": [1.7, 0.62], "look": "enamel", "lines": [["SOAP", 1.0]], "ground": "1c6b70", "dots": 400 },
	"tank_not": { "size": [1.7, 0.62], "look": "enamel", "lines": [["NOT SOAP", 1.0]], "ground": "a86a08", "dots": 400 },
	"cafe_round": { "size": [0.96, 0.96], "look": "round", "icon": "cup", "ground": "17505c", "ink": "fff1d0", "trim": "f0b64e" },
	"bakery_round": { "size": [0.96, 0.96], "look": "round", "icon": "bread", "ground": "7c3a20", "ink": "fff1d0", "trim": "f5c977" },
	"mail_round": { "size": [0.96, 0.96], "look": "round", "icon": "wings", "ground": "1c3f7c", "ink": "ffffff", "trim": "e2574c" },
	"market_round": { "size": [0.96, 0.96], "look": "round", "icon": "apple", "ground": "28643a", "ink": "fff1d0", "trim": "ffd76a" },
	"bridge": { "size": [2.9, 1.0], "look": "enamel", "lines": [["NEW NIBBLING", 0.5], ["BRIDGE", 0.5]], "icon": "bridge" },
	"muse_city": { "size": [5.6, 2.0], "look": "enamel", "lines": [["NEW NIBBLING", 0.9]], "icon": "skyline", "over": true, "dots": 260 },
	# where one quarter ends and the next begins: a plate on an arm, hello on its face, goodbye on its back
	"hi_harbour": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["HARBOUR", 0.40], ["Smells like adventure.", 0.20], ["And fish.", 0.20]], "icon": "anchor", "ground": "11476e" },
	"bye_harbour": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, HARBOUR!", 0.40], ["Please check your", 0.20], ["pockets for fish.", 0.20]], "icon": "anchor", "ground": "11476e" },
	"hi_market": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["MARKET", 0.40], ["Loud. Tasty.", 0.20], ["Slightly sticky.", 0.20]], "icon": "basket", "ground": "96480e" },
	"bye_market": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, MARKET!", 0.40], ["You smell of cheese", 0.20], ["now. Well done.", 0.20]], "icon": "basket", "ground": "96480e" },
	"hi_arts": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["ARTS QUARTER", 0.40], ["Careful. That wall", 0.20], ["is still wet.", 0.20]], "icon": "palette", "ground": "74285a" },
	"bye_arts": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, ARTS!", 0.40], ["That was not art.", 0.20], ["That was a bin.", 0.20]], "icon": "palette", "ground": "74285a" },
	"hi_university": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["UNIVERSITY", 0.40], ["Quiet, please.", 0.20], ["We are napping.", 0.20]], "icon": "book", "ground": "1d5638" },
	"bye_university": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, UNIVERSITY!", 0.40], ["You are now four", 0.20], ["percent cleverer.", 0.20]], "icon": "book", "ground": "1d5638" },
	"hi_garden": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["THE GARDENS", 0.40], ["Gnomes have", 0.20], ["right of way.", 0.20]], "icon": "flower", "ground": "3c6420" },
	"bye_garden": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, GARDENS!", 0.40], ["The gnomes have", 0.20], ["counted you.", 0.20]], "icon": "flower", "ground": "3c6420" },
	"hi_skyglass": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["SKYGLASS", 0.40], ["Please do not lick", 0.20], ["the windows.", 0.20]], "icon": "towers", "ground": "165e76" },
	"bye_skyglass": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, SKYGLASS!", 0.40], ["You may stop", 0.20], ["looking up now.", 0.20]], "icon": "towers", "ground": "165e76" },
	"hi_midtown": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["MIDTOWN", 0.40], ["Not up. Not down.", 0.20], ["Just hungry.", 0.20]], "icon": "slice", "ground": "9c301e" },
	"bye_midtown": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, MIDTOWN!", 0.40], ["Was that the middle?", 0.20], ["Nobody knows.", 0.20]], "icon": "slice", "ground": "9c301e" },
	"hi_downtown": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["DOWNTOWN", 0.40], ["Mind the gravity.", 0.20], ["It pulls.", 0.20]], "icon": "hat", "ground": "3b3058" },
	"bye_downtown": { "size": [1.40, 1.30], "look": "enamel", "stack": 0.40, "lines": [["BYE, DOWNTOWN!", 0.40], ["Your hat was", 0.20], ["very good.", 0.20]], "icon": "hat", "ground": "3b3058" },
	"lobby": { "size": [4.4, 0.76], "look": "shop", "lines": [["SKYGLASS LOBBY", 0.8]], "icon": "towers", "ground": "163c58", "ink": "ffffff", "trim": "8fd0ea" },
	"lift_way": { "size": [3.0, 0.66], "look": "enamel", "lines": [["LIFT OUTSIDE", 0.8]], "icon": "lift", "after": "left" },
	"lift": { "size": [3.12, 0.60], "look": "screen", "icon": "lift", "strip": [0.28, 0.0, 2.42, 0.50] },
	"cabin": { "size": [1.30, 0.24], "look": "screen", "strip": [0.0, 0.0, 1.20, 0.20] },
	"school": { "size": [2.6, 1.24], "look": "board", "title": "LANDING SCHOOL", "lines": [["Land a helicopter on 3 pads.", 0.5], ["Helicopters are the orange H on your map.", 0.42]], "icon": "heli", "strip": [0.0, -0.43, 2.36, 0.24] },
	"letters": { "size": [2.6, 1.24], "look": "board", "title": "AIR MAIL", "lines": [["Fly 5 letters to 5 landing pads.", 0.5], ["Helicopters are the orange H on your map.", 0.42]], "icon": "wings", "strip": [0.0, -0.43, 2.36, 0.24] },
	"skyline": { "size": [2.6, 1.24], "look": "board", "title": "SKYLINE HUNT", "lines": [["Find 6 golden stars on the roofs.", 0.5], ["2 of them have a lift. Fly to the others.", 0.42]], "icon": "star", "strip": [0.0, -0.43, 2.36, 0.24] },
	"houses": { "size": [2.3, 1.1], "look": "wood", "lines": [["ONCE ROUND", 0.5], ["THE HOUSES", 0.5]], "icon": "ring", "ground": "2f6f8a", "ink": "fff4d6", "strip": [0.0, -0.37, 2.02, 0.24] },
	"regatta": { "size": [3.0, 1.5], "look": "wood", "lines": [["THE KING'S", 0.40], ["REGATTA", 0.58]], "small": "Hippos only. (Crocodiles, if you must.)", "icon": "crown", "ground": "8a2f3c", "ink": "ffe9b0", "strip": [0.0, -0.55, 2.70, 0.26] },
	"post": { "size": [0.80, 1.00], "look": "wood", "stack": 0.44, "lines": [["THE MORNING", 0.34], ["POST", 0.66]], "icon": "parcel", "ground": "f1e6cc", "ink": "8a2323", "strip": [0.0, -0.40, 0.68, 0.13], "dots": 520 },
	"shove": { "size": [2.2, 1.2], "look": "wood", "lines": [["SHOVE!", 1.0]], "icon": "pair", "ground": "b8432c", "ink": "fff4d6", "strip": [0.0, -0.37, 1.98, 0.34] },
	"deep": { "size": [1.45, 0.34], "look": "wood", "shape": "right", "lines": [["THE DEEP BIT (NO)", 1.0]], "ground": "e8e2d2", "ink": "14365c", "dots": 512 },
	"safe": { "size": [1.30, 0.34], "look": "wood", "shape": "left", "lines": [["THE SAFE BIT", 1.0]], "ground": "2467b0", "ink": "ffffff", "dots": 512 },
	"missing": { "size": [1.75, 0.34], "look": "wood", "shape": "right", "lines": [["MISSING: 1 BUOY, 1 CAPTAIN", 1.0]], "ground": "e8e2d2", "ink": "a32c22", "dots": 512 },
	"lost": { "size": [3.40, 0.60], "look": "gilt", "lines": [["LOST PROPERTY", 1.0]], "ground": "2c1a10", "ink": "ffd873" },
	"captain": { "size": [2.50, 0.70], "look": "wood", "margin": 0.17, "lines": [["NOT THIS WAY.", 0.60], ["Trust me.  Capt. Crumb", 0.34]], "ground": "", "ink": "fff0cf" },
	"star": { "size": [1.10, 1.10], "look": "coin", "icon": "star" },
	# The road to New Nibbling: the boards one reads from the car (look "paper": a picture from tools/signs_art pasted up in sheets, and lines of text: what, x, y, wide, high in metres
	# from the top left corner, colour, hand, and how) and the signs one had better read (look "plate").
	"board_creator": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "fef3e5", "art": "creator-computer.webp", "spot": [6.24, 0.16, 5.08, 4.8], "melt": 0.05, "across": 5, "seam": 3.52, "clean": [7.2, 0.9, 2.4, 2.45], "worn": [[0.5, 4.9, 0.5]],
		"text": [["THE CREATOR", 0.72, 0.62, 5.5, 0.80, "1e1e22", "alfa"], ["IS ALWAYS", 0.72, 1.62, 5.5, 0.84, "1e1e22", "alfa"], ["WATCHING", 0.72, 2.68, 5.5, 0.92, "e8380f", "alfa"], ["Hello! Nice driving.", 0.72, 3.98, 5.5, 0.40, "8a5a3a", "marker"], ["linuxdave.com", 9.79, 1.05, 1.30, 0.24, "fff6ea", "titan", { "turn": -8.0 }]] },
	"board_unplace": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f6ecd8", "art": "unplace_poster.webp", "spot": [0.24, 0.24, 11.52, 3.80], "from": 0.0, "print": [1.0, 1.06, 1.22], "worn": [[11.4, 4.9, 0.55]],
		"fields": [["rect", 0.24, 4.00, 11.52, 0.76, "5b3566"], ["burst", 1.66, 3.62, 1.02, "5b3566", 20, 0.86], ["burst", 1.63, 3.58, 1.00, "ffd98f", 20, 0.86]],
		"text": [["THE UNPLACE", 0.72, 0.52, 8.2, 1.16, "43194f", "shrikhand", { "left": true, "rim": ["fff6dc", 0.12] }], ["LEAVE YOUR SENSE OF DIRECTION AT HOME.", 2.86, 4.11, 5.6, 0.36, "fff0c8", "bebas"], ["Departures: somewhere in the woods.", 8.72, 4.17, 2.72, 0.26, "f0c3c6", "bebas"], ["0 DAYS", 1.09, 2.92, 1.08, 0.30, "c9202e", "bebas"], ["0 NIGHTS", 1.03, 3.32, 1.20, 0.30, "c9202e", "bebas"], ["ALL INCLUSIVE", 1.01, 3.76, 1.24, 0.26, "5b3566", "bebas"]] },
	"board_sofa": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f6ecd8", "art": "ad_sofa.webp", "spot": [0.24, 0.24, 11.52, 4.52], "worn": [[0.5, 0.5, 0.5]],
		"text": [["YOUR BOTTOM CALLED.", 0.78, 0.62, 10.4, 1.00, "fdf0d5", "titan", { "shade": ["7a2f12", 0.06] }], ["IT WANTS", 0.78, 1.86, 3.5, 0.62, "ffd98f", "titan", { "left": true, "shade": ["7a2f12", 0.06] }], ["A SOFA.", 0.78, 2.62, 3.5, 0.62, "ffd98f", "titan", { "left": true, "shade": ["7a2f12", 0.06] }], ["THE BIG SIT", 0.90, 3.66, 3.2, 0.42, "8f3a16", "titan"], ["Chairs for all behinds. New Nibbling.", 0.90, 4.19, 3.2, 0.22, "3a1c0e", "bebas"]],
		"fields": [["rect", 0.66, 3.50, 3.68, 1.06, "fdf0d5"]] },
	"board_fish": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f6ecd8", "art": "ad_fish.webp", "spot": [0.24, 0.24, 11.52, 4.52], "worn": [[11.5, 4.85, 0.6]],
		"text": [["100% FISH.", 0.78, 0.66, 5.9, 1.04, "173a5e", "titan", { "left": true }], ["0% SUSPICIOUS.", 0.78, 2.02, 5.9, 0.78, "c62f2a", "titan", { "left": true }], ["SOMETHING FISHY", 0.78, 3.42, 5.6, 0.50, "173a5e", "titan", { "left": true }], ["It really is just fish. New Nibbling.", 0.78, 4.14, 5.6, 0.28, "173a5e", "bebas", { "left": true }]] },
	"board_sock": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f6ecd8", "art": "ad_sock.webp", "spot": [0.24, 0.24, 11.52, 4.52], "worn": [[0.6, 4.8, 0.6]],
		"text": [["WE FOUND", 0.78, 1.18, 6.2, 0.96, "ffe07a", "luckiest", { "left": true, "shade": ["2c1548", 0.06] }], ["ONE.", 0.78, 2.32, 6.2, 0.96, "ffe07a", "luckiest", { "left": true, "shade": ["2c1548", 0.06] }], ["LOST SOCKS", 0.78, 3.58, 4.4, 0.46, "ff8fb8", "luckiest", { "left": true }], ["Wash. Dry. Wonder. New Nibbling.", 0.78, 4.18, 5.4, 0.28, "fff6ea", "bebas", { "left": true }]] },
	"board_goat": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f6ecd8", "art": "ad_goat.webp", "spot": [0.24, 0.24, 11.52, 4.52], "worn": [[11.5, 0.5, 0.5]],
		"text": [["SO DID", 0.78, 0.98, 5.6, 0.96, "ffe07a", "luckiest", { "left": true, "shade": ["2c1548", 0.06] }], ["KEITH.", 0.78, 2.12, 5.6, 0.96, "ffe07a", "luckiest", { "left": true, "shade": ["2c1548", 0.06] }], ["LOST SOCKS", 0.78, 3.58, 4.4, 0.46, "ff8fb8", "luckiest", { "left": true }], ["Wash. Dry. Wonder. New Nibbling.", 0.78, 4.18, 5.4, 0.28, "fff6ea", "bebas", { "left": true }]] },
	"board_shhh": { "size": [12.0, 5.0], "look": "paper", "dots": 192, "ground": "f4f2ec", "worn": [[11.4, 4.8, 0.6]],
		"fields": [["rect", 0.0, 3.24, 12.0, 1.76, "d33a2c"]],
		"text": [["SHHH!", 0.8, 0.58, 10.4, 2.24, "1e1e22", "alfa"], ["SORRY FOR SHOUTING.", 0.8, 3.60, 5.0, 0.44, "fff6ea", "alfa", { "left": true }], ["The loudest little bookshop.", 6.5, 3.60, 4.7, 0.36, "fff6ea", "alfa", { "left": true }], ["New Nibbling. Please read quietly.", 6.5, 4.16, 4.7, 0.30, "ffd9c8", "bebas", { "left": true }]] },
	"road_50": { "size": [0.96, 0.96], "look": "plate", "plate": "disc", "lines": [["50", 1.0]], "ground": "f7f6f0", "ink": "141416", "dots": 420 },
	"road_open": { "size": [1.20, 1.06], "look": "plate", "plate": "tri", "icon": "bascule", "ground": "f7f6f0", "ink": "141416", "dots": 400 },
	"road_300": { "size": [1.00, 0.36], "look": "plate", "lines": [["300 m", 1.0]], "ground": "f7f6f0", "ink": "141416", "dots": 480 },
	"road_gull": { "size": [1.20, 1.06], "look": "plate", "plate": "tri", "icon": "gull", "ground": "f7f6f0", "ink": "141416", "dots": 400 },
	"road_gulls": { "size": [1.10, 0.50], "look": "plate", "lines": [["LOW-FLYING", 0.5], ["GULLS", 0.5]], "ground": "f7f6f0", "ink": "141416", "dots": 480 },
	"road_heli": { "size": [1.20, 1.06], "look": "plate", "plate": "tri", "icon": "heli", "ground": "f7f6f0", "ink": "141416", "dots": 400 },
	"road_dads": { "size": [1.10, 0.50], "look": "plate", "lines": [["LOW-FLYING", 0.5], ["DADS", 0.5]], "ground": "f7f6f0", "ink": "141416", "dots": 480 },
	"road_hop": { "size": [1.20, 1.06], "look": "plate", "plate": "tri", "icon": "hop", "ground": "f7f6f0", "ink": "141416", "dots": 400 },
	"road_hops": { "size": [1.10, 0.50], "look": "plate", "lines": [["FLYING CARS", 0.55], ["USE THE MIDDLE", 0.45]], "ground": "f7f6f0", "ink": "141416", "dots": 480 },
	"road_city": { "size": [4.40, 1.30], "look": "plate", "lines": [["NEW NIBBLING", 0.55], ["500 m", 0.45]], "icon": "up", "ground": "1c5a9c", "dots": 300 },
	"road_town": { "size": [4.40, 1.30], "look": "plate", "lines": [["OLD TOWN", 0.55], ["500 m", 0.45]], "icon": "up", "ground": "1c5a9c", "dots": 300 },
	"road_bye": { "size": [3.20, 1.30], "look": "plate", "lines": [["GOODBYE!", 1.0]], "small": "You forgot your other sock.", "ground": "2b7a4f", "dots": 300 },
	"road_turn": { "size": [1.50, 0.62], "look": "plate", "lines": [["CARS TURN HERE", 0.55], ["FEET MAY GO ON", 0.45]], "ground": "1c5a9c", "dots": 440 },
	"road_red": { "size": [1.30, 0.62], "look": "plate", "lines": [["WHEN RED:", 0.5], ["SHIPS FIRST", 0.5]], "ground": "1c5a9c", "dots": 440 },
	"road_low": { "size": [1.50, 1.50], "look": "plate", "plate": "disc", "lines": [["5.7 m", 1.0]], "pinch": true, "ground": "f7f6f0", "ink": "141416", "dots": 300 },
	"road_lever": { "size": [1.10, 0.56], "look": "plate", "lines": [["FOR SHIPS", 0.55], ["(AND SHOW-OFFS)", 0.45]], "ground": "1c5a9c", "dots": 440 },
	"road_keeper": { "size": [0.86, 0.44], "look": "enamel", "lines": [["KEEPER ONLY", 0.55], ["(AND GULLS)", 0.45]], "ground": "1f4d46", "ink": "f6e7c1", "dots": 512 },
	"yet_ask": { "size": [2.10, 0.86], "look": "plate", "lines": [["ARE WE", 0.5], ["THERE YET?", 0.5]], "ground": "f2b51d", "ink": "1b1b1f", "dots": 340 },
	"yet_no": { "size": [2.10, 0.86], "look": "plate", "lines": [["NO.", 0.86]], "ground": "f2b51d", "ink": "1b1b1f", "dots": 340 },
	"yet_now": { "size": [2.10, 0.86], "look": "plate", "lines": [["NOW?", 0.86]], "ground": "f2b51d", "ink": "1b1b1f", "dots": 340 },
	"yet_yes": { "size": [2.10, 0.86], "look": "plate", "lines": [["YES!", 0.86]], "ground": "2f9a4c", "ink": "ffffff", "dots": 340 },
}
## Words, numbers and little pictures that come and go on a strip. They are painted beforehand as well, all in one picture; words.json says where each is.
const WORDS := ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", ":", "m", "s", "P1", "P2", "BEST", "LIFT", "ROOF", "STREET", "HERE", "COMING", "GONE UP", "GONE DOWN", "Press the button to start", "Done! Play it again?",
	"It takes two. Press 2.", "Stand in the ring, both of you.", "BLUE WINS!", "ORANGE WINS!", "BLUE", "ORANGE", "SHOVE!", "Go through the ring!", "Take the parcels!"]
const PIECES := ["up", "down", "star_on", "star_off"]

const SHOWN := { "dial": 340.0, "shop": 320.0, "enamel": 260.0, "round": 150.0, "board": 150.0, "wood": 150.0, "gilt": 80.0, "screen": 130.0, "coin": 420.0, "paper": 1100.0, "plate": 300.0 }		# metres
const STUFF := { "iron": [Color(0.075, 0.08, 0.09), 0.82, 0.0], "steel": [Color(0.50, 0.53, 0.56), 0.42, 0.70], "brass": [Color(0.78, 0.58, 0.26), 0.34, 0.85], "timber": [Color(0.34, 0.24, 0.16), 0.85, 0.0], "gold": [Color(1.0, 0.72, 0.20), 0.28, 0.75] }
const EDGE := { "dial": "iron", "shop": "iron", "enamel": "steel", "round": "brass", "board": "iron", "wood": "timber", "gilt": "timber", "screen": "iron", "coin": "gold", "paper": "steel", "plate": "steel" }
const ROUGH := { "dial": 0.42, "shop": 0.46, "enamel": 0.26, "round": 0.40, "board": 0.52, "wood": 0.80, "gilt": 0.50, "screen": 0.34, "coin": 0.30, "paper": 0.88, "plate": 0.38 }
static var _stuff := {}
static var _coat := {}
static var _mesh := {}
static var _words := {}


## Nothing of this may outlive the world it was made for.
static func forget() -> void: _stuff.clear(); _coat.clear(); _mesh.clear(); _words.clear()


static func size(id: String) -> Vector2: return Vector2(ALL[id].size[0], ALL[id].size[1])


static func stuff(kind: String) -> StandardMaterial3D:
	if not _stuff.has(kind): var q: Array = STUFF[kind]; var m := StandardMaterial3D.new(); m.albedo_color = q[0]; m.roughness = q[1]; m.metallic = q[2]; m.resource_name = "sign_" + kind; _stuff[kind] = m
	return _stuff[kind]


## The paint of a board. Boards with a strip each get their own (`alone`), because each says something else.
static func coat(id: String, alone := false) -> ShaderMaterial:
	if _coat.has(id) and not alone: return _coat[id]
	var look: String = ALL[id].look; var m := ShaderMaterial.new(); m.shader = preload("res://shaders/sign.gdshader"); m.resource_name = "sign_" + id; m.set_shader_parameter("face", load(AT + id + ".webp")); m.set_shader_parameter("relief", load(AT + id + "_n.webp")); m.set_shader_parameter("rough", ROUGH[look])
	if look == "paper": m.shader = preload("res://shaders/billboard.gdshader")
	if look == "coin": m.set_shader_parameter("metal", 0.55); m.set_shader_parameter("shine", 1.1); m.set_shader_parameter("lamp", 0.5)
	if look == "screen": m.set_shader_parameter("shine", 0.55); m.set_shader_parameter("lamp", 0.10)
	if ALL[id].has("strip"): m.set_shader_parameter("words", load(AT + "words.png"))
	if not alone: _coat[id] = m
	return m


## The corners of an upright triangle that is `d` smaller all round: top, right, left.
static func tri(w: float, h: float, d := 0.0) -> PackedVector2Array: var a := atan2(w * 0.5, h); var b := atan2(h, w * 0.5) * 0.5; return PackedVector2Array([Vector2(0, h * 0.5 - d / sin(a)), Vector2(w * 0.5 - d / tan(b), -h * 0.5 + d), Vector2(-w * 0.5 + d / tan(b), -h * 0.5 + d)])


## The edge of a board, seen from the front, clockwise from the top left. Every one of them is convex.
static func outline(id: String) -> PackedVector2Array:
	var s: Dictionary = ALL[id]; var w: float = s.size[0] * 0.5; var h: float = s.size[1] * 0.5; var p := PackedVector2Array()
	if s.get("plate", "") == "tri":
		var r: float = s.size[0] * 0.071; var c := tri(s.size[0], s.size[1], r); var lean := atan2(w, s.size[1])
		for q: Array in [[c[0], PI - lean, lean], [c[1], lean, -PI * 0.5], [c[2], -PI * 0.5, -PI - lean]]: for i in 9: p.append(q[0] + Vector2.from_angle(lerpf(q[1], q[2], i / 8.0)) * r)
		return p
	if s.look in ["round", "coin", "dial"] or s.get("plate", "") == "disc":
		for i in 56: var a := TAU * i / 56.0; p.append(Vector2(-cos(a) * w, sin(a) * h))
		return p
	match String(s.get("shape", "")):
		"right": return PackedVector2Array([Vector2(-w, h), Vector2(w - h * 0.95, h), Vector2(w, 0), Vector2(w - h * 0.95, -h), Vector2(-w, -h)])
		"left": return PackedVector2Array([Vector2(-w + h * 0.95, h), Vector2(w, h), Vector2(w, -h), Vector2(-w + h * 0.95, -h), Vector2(-w, 0)])
	var r: float = { "enamel": 0.20, "shop": 0.16, "screen": 0.12, "board": 0.08, "plate": 0.14 }.get(s.look, 0.04) * minf(w, h)
	for q: Array in [[-w + r, h - r, PI], [w - r, h - r, PI * 0.5], [w - r, -h + r, 0.0], [-w + r, -h + r, -PI * 0.5]]:
		for i in 7: var a: float = q[2] - PI * 0.5 * i / 6.0; p.append(Vector2(q[0] + cos(a) * r, q[1] + sin(a) * r))
	return p


## A board: the painted front (and back), and a body with a slanted edge all round, so that it has a thickness and catches the light.
static func board(id: String, both := false, deep := 0.05) -> MeshInstance3D:
	var key := "%s|%s|%.3f" % [id, both, deep]
	if not _mesh.has(key): _mesh[key] = _board(id, both, deep)
	var g := MeshInstance3D.new(); g.mesh = _mesh[key]; g.name = "Sign_" + id; g.set_meta("sign", id); g.set_meta("both", both); g.set_meta("deep", deep); g.visibility_range_end = SHOWN[ALL[id].look]; g.visibility_range_end_margin = 12.0
	if ALL[id].has("strip"): g.set_surface_override_material(0, coat(id, true))
	return g


static func _board(id: String, both: bool, deep: float) -> ArrayMesh:
	if ALL[id].look == "paper": return _sheet(id)
	var p := outline(id); var n := p.size(); var full := size(id); var cut := minf(0.02, minf(full.x, full.y) * 0.04); var small := Vector2(1.0 - cut * 2.0 / full.x, 1.0 - cut * 2.0 / full.y); var v := PackedVector3Array(); var nn := PackedVector3Array(); var uv := PackedVector2Array(); var tan_ := PackedFloat32Array(); var idx := PackedInt32Array()
	for side: float in ([1.0, -1.0] if both else [1.0]):
		var base := v.size()
		for i in n + 1:
			var q := Vector2.ZERO if i == n else p[i] * small; v.append(Vector3(q.x * side, q.y, deep * 0.5 * side)); nn.append(Vector3(0, 0, side)); uv.append(Vector2(0.5 + q.x / full.x, 0.5 - q.y / full.y)); tan_.append_array([side, 0.0, 0.0, 1.0])
		for i in n: idx.append_array([base + n, base + i, base + (i + 1) % n])
	var m := ArrayMesh.new(); var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = nn; a[Mesh.ARRAY_TEX_UV] = uv; a[Mesh.ARRAY_TANGENT] = tan_; a[Mesh.ARRAY_INDEX] = idx; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); m.surface_set_material(0, coat(id))
	var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var z := deep * 0.5
	var rings := [[small, z], [Vector2.ONE, z - cut], [Vector2.ONE, -z + cut], [small, -z]]
	for i in n:
		var j := (i + 1) % n; var out := Vector2(p[j].y - p[i].y, p[i].x - p[j].x).normalized() * -1.0
		for k in 3:
			var one: Array = rings[k]; var two: Array = rings[k + 1]; var lean: float = [0.7, 0.0, -0.7][k]; t.set_normal(Vector3(out.x, out.y, lean).normalized())
			var c: Array[Vector3] = [_at(p[i] * one[0], one[1]), _at(p[j] * one[0], one[1]), _at(p[j] * two[0], two[1]), _at(p[i] * two[0], two[1])]
			for q: int in [0, 2, 1, 0, 3, 2]: t.add_vertex(c[q])
		if not both: t.set_normal(Vector3.BACK * -1.0); t.add_vertex(Vector3(0, 0, -z)); t.add_vertex(_at(p[j] * small, -z)); t.add_vertex(_at(p[i] * small, -z))
	t.index(); t.commit(m); m.surface_set_material(1, stuff(EDGE[ALL[id].look])); return m
static func _at(q: Vector2, z: float) -> Vector3: return Vector3(q.x, q.y, z)
## Paper on a wall of steel. It lies flat, except where the glue has given up (`worn`): there it comes off towards the edge, and one sees behind it.
static func _sheet(id: String) -> ArrayMesh:
	const NX := 120; const NY := 50; var full := size(id); var worn: Array = ALL[id].get("worn", []); var v := PackedVector3Array(); var uv := PackedVector2Array(); var idx := PackedInt32Array(); var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in NY + 1:
		for x in NX + 1:
			var q := Vector2(full.x * x / NX, full.y * y / NY); var off := 0.004 * sin(q.x * 2.1 + q.y) * sin(q.y * 1.7)
			for c: Array in worn: var k := clampf(1.25 - q.distance_to(Vector2(0.0 if c[0] < full.x * 0.5 else full.x, 0.0 if c[1] < full.y * 0.5 else full.y)) / (float(c[2]) * 1.5), 0.0, 1.0); off += 0.13 * k * k * (3.0 - 2.0 * k)
			v.append(Vector3(q.x - full.x * 0.5, full.y * 0.5 - q.y, off)); uv.append(Vector2(q.x / full.x, q.y / full.y))
	for y in NY: for x in NX: var i := y * (NX + 1) + x; idx.append_array([i, i + 1, i + NX + 2, i, i + NX + 2, i + NX + 1])
	for i in v.size(): t.set_uv(uv[i]); t.add_vertex(v[i])
	for i in idx: t.add_index(i)
	t.generate_normals(); t.generate_tangents(); var m := t.commit(); m.surface_set_material(0, coat(id)); return m


# ---- what holds them -----------------------------------------------------------------------------------------------------
## Everything that holds one sign and is made of the same stuff becomes one piece. `held` says how the board is fixed; the tests go and look.
static func _weld(n: Node3D, held: String) -> void:
	var by := {}; n.set_meta("holds", held)
	for g in n.find_children("*", "MeshInstance3D", true, false):
		if g.has_meta("sign"): g.set_meta("held", held); continue
		if not g.has_meta("part"): continue
		var key := "%s|%.0f" % [g.get_meta("part"), g.visibility_range_end]; if not by.has(key): by[key] = []
		by[key].append(g)
	for key: String in by:
		var all: Array = by[key]; var t := SurfaceTool.new(); t.begin(Mesh.PRIMITIVE_TRIANGLES); var first: MeshInstance3D = all[0]
		for g: MeshInstance3D in all:
			var at := g.transform; var p := g.get_parent() as Node3D
			while p != n: at = p.transform * at; p = p.get_parent() as Node3D
			t.append_from(g.mesh, 0, at)
		var one := MeshInstance3D.new(); one.mesh = t.commit(); one.name = "Held"; one.material_override = first.material_override; one.visibility_range_end = first.visibility_range_end; one.visibility_range_end_margin = 12.0; n.add_child(one)
		for g: MeshInstance3D in all: g.get_parent().remove_child(g); g.free()
static func _part(n: Node3D, m: Mesh, kind: String, at: Transform3D, far := 160.0) -> MeshInstance3D:
	var g := MeshInstance3D.new(); g.mesh = m; g.transform = at; g.set_meta("part", kind); g.material_override = _bulb() if kind == "bulb" else stuff(kind); g.visibility_range_end = far; g.visibility_range_end_margin = 12.0; n.add_child(g); return g
static func _box(n: Node3D, s: Vector3, kind: String, at: Vector3, far := 160.0) -> MeshInstance3D: var b := BoxMesh.new(); b.size = s; return _part(n, b, kind, Transform3D(Basis(), at), far)
static func _rod(n: Node3D, r: float, long: float, kind: String, at: Transform3D, far := 160.0) -> MeshInstance3D: var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = long; c.radial_segments = 14; c.rings = 1; return _part(n, c, kind, at, far)
static func _solid(n: Node3D, s: Shape3D, at: Transform3D) -> StaticBody3D: var b := StaticBody3D.new(); b.collision_layer = 1; b.collision_mask = 0; var c := CollisionShape3D.new(); c.shape = s; c.transform = at; b.add_child(c); n.add_child(b); return b
static func _block(n: Node3D, s: Vector3, at: Vector3) -> void: var b := BoxShape3D.new(); b.size = s; _solid(n, b, Transform3D(Basis(), at))


## On two posts, one at either end, so that nothing stands in front of the letters on either side. `at` is the ground, `low` how high the lower edge is, `foot` how far the posts go down.
static func on_posts(parent: Node3D, id: String, at: Vector3, turn: float, low: float, foot := 0.4, both := true) -> MeshInstance3D:
	var s := size(id); var n := Node3D.new(); n.name = "Post_" + id; n.position = at; n.rotation.y = turn; parent.add_child(n); var timber: bool = ALL[id].look == "wood"; var big := s.x > 4.0; var r := 0.09 if big else 0.055; var top := low + s.y + (0.10 if timber else 0.06); var x := s.x * 0.5 + r + 0.012
	var b := board(id, both, 0.06); b.position.y = low + s.y * 0.5; n.add_child(b); _block(n, Vector3(s.x, s.y, 0.08), b.position)
	for side: float in [-1.0, 1.0]:
		var mid := Vector3(side * x, (top - foot) * 0.5, 0)
		if timber: _box(n, Vector3(r * 2.0, top + foot, r * 2.0), "timber", mid); _box(n, Vector3(r * 2.0 + 0.03, 0.035, r * 2.0 + 0.03), "iron", Vector3(side * x, top + 0.017, 0))
		else: _rod(n, r, top + foot, "steel", Transform3D(Basis(), mid)); var ball := SphereMesh.new(); ball.radius = r * 1.35; ball.height = r * 2.7; ball.radial_segments = 16; ball.rings = 8; _part(n, ball, "steel", Transform3D(Basis(), Vector3(side * x, top + r * 0.7, 0)))
		for y: float in [low + s.y * 0.2, low + s.y * 0.8]: _box(n, Vector3(r * 2.0 + 0.05, 0.05, r * 2.0 + 0.02), "iron", Vector3(side * (x - 0.012), y, 0), 70.0)		# the clamps
		var c := CylinderShape3D.new(); c.radius = r + 0.01; c.height = top + foot; _solid(n, c, Transform3D(Basis(), mid))
	_weld(n, "posts"); b.set_meta("foot", foot); b.set_meta("feet", x); return b


## On an arm that reaches out from a single post, to the right of whoever reads its face (`side` 1) or to the left (-1): `front` on the one side, `back` on the other.
static func off_post(parent: Node3D, front: String, back: String, at: Vector3, turn: float, low: float, side: float) -> Node3D:
	var s := size(front); var n := Node3D.new(); n.name = "Arm_" + front; n.position = at; n.rotation.y = turn; parent.add_child(n); var top := low + s.y + 0.16; var x := side * (s.x * 0.5 + 0.16); var foot := 0.3
	for i in 2: var b := board([front, back][i], false, 0.03); b.position = Vector3(x, low + s.y * 0.5, 0.016 if i == 0 else -0.016); b.rotation.y = PI * i; n.add_child(b); b.set_meta("foot", foot)
	_block(n, Vector3(s.x, s.y, 0.07), Vector3(x, low + s.y * 0.5, 0)); _rod(n, 0.055, top + foot, "iron", Transform3D(Basis(), Vector3(0, (top - foot) * 0.5, 0))); _rod(n, 0.085, 0.36, "iron", Transform3D(Basis(), Vector3(0, 0.18, 0)))
	var ball := SphereMesh.new(); ball.radius = 0.085; ball.height = 0.17; ball.radial_segments = 16; ball.rings = 8; _part(n, ball, "gold", Transform3D(Basis(), Vector3(0, top + 0.06, 0)))
	for y: float in [low - 0.035, low + s.y + 0.035]: _box(n, Vector3(s.x + 0.16, 0.05, 0.05), "iron", Vector3(side * (s.x + 0.16) * 0.5, y, 0))
	var c := CylinderShape3D.new(); c.radius = 0.07; c.height = top + foot; _solid(n, c, Transform3D(Basis(), Vector3(0, (top - foot) * 0.5, 0))); _weld(n, "post"); return n


## Flat on a wall: `at` is the middle of the sign on the wall, its z pointing away from it. With lamps on stalks above it, if it is a big one.
static func on_wall(parent: Node3D, id: String, at: Transform3D, lamps := 0) -> MeshInstance3D:
	var s := size(id); var n := Node3D.new(); n.name = "Wall_" + id; n.transform = at; parent.add_child(n); var b := board(id, false, 0.05); b.position.z = 0.085; n.add_child(b); _box(n, Vector3(s.x + 0.12, s.y + 0.12, 0.07), "iron", Vector3(0, 0, 0.025), 320.0); _block(n, Vector3(s.x + 0.12, s.y + 0.12, 0.12), Vector3(0, 0, 0.05))
	for i in lamps:
		var x := s.x * ((i + 0.5) / lamps - 0.5); var y := s.y * 0.5 + 0.20; _rod(n, 0.016, 0.56, "iron", Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.35), Vector3(x, y + 0.09, 0.26)), 110.0)
		var cone := CylinderMesh.new(); cone.top_radius = 0.035; cone.bottom_radius = 0.105; cone.height = 0.13; cone.radial_segments = 18; cone.rings = 1; cone.cap_bottom = false; var tilt := Transform3D(Basis(Vector3.RIGHT, 0.62), Vector3(x, y + 0.13, 0.52)); _part(n, cone, "brass", tilt, 110.0)
		var disc := CylinderMesh.new(); disc.top_radius = 0.088; disc.bottom_radius = 0.088; disc.height = 0.012; disc.radial_segments = 18; disc.rings = 1; _part(n, disc, "bulb", tilt * Transform3D(Basis(), Vector3(0, -0.045, 0)), 110.0)
	_weld(n, "wall"); return b
static func _bulb() -> StandardMaterial3D:
	if not _stuff.has("bulb"): var m := StandardMaterial3D.new(); m.albedo_color = Color(0.93, 0.90, 0.82); m.roughness = 0.4; m.emission_enabled = true; m.emission = Color(1.0, 0.80, 0.52); m.emission_energy_multiplier = 0.0; m.set_meta("night", true); m.resource_name = "sign_bulb"; _stuff["bulb"] = m; Packs.glowers.append(m)
	return _stuff["bulb"]


## Round, on an arm that sticks out of the wall, so that it is seen from along the pavement. `at` is where the arm meets the wall, its z pointing away from it.
static func on_arm(parent: Node3D, id: String, at: Transform3D, away := 0.20) -> MeshInstance3D:
	var s := size(id); var n := Node3D.new(); n.name = "Arm_" + id; n.transform = at; parent.add_child(n); var out := s.x * 0.5 + away; _box(n, Vector3(0.24, 0.34, 0.025), "iron", Vector3(0, -0.06, 0.012)); _rod(n, 0.024, out + s.x * 0.36, "iron", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, (out + s.x * 0.36) * 0.5)))
	var ball := SphereMesh.new(); ball.radius = 0.042; ball.height = 0.084; ball.radial_segments = 14; ball.rings = 7; _part(n, ball, "brass", Transform3D(Basis(), Vector3(0, 0, out + s.x * 0.36)))
	var b := board(id, true, 0.055); b.transform = Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, -s.y * 0.5 - 0.09, out)); n.add_child(b)
	for z: float in [-0.24, 0.24]: _rod(n, 0.009, 0.20, "iron", Transform3D(Basis(), Vector3(0, -0.10, out + z * s.x)), 60.0)
	var c := CylinderShape3D.new(); c.radius = s.x * 0.5; c.height = 0.08; _solid(n, c, Transform3D(Basis(Vector3.BACK, PI * 0.5), b.position)); _weld(n, "arm"); return b


## Planks on a stake, pointing somewhere: each [which, how high, how far to the side, how crooked].
static func on_stake(parent: Node3D, at: Vector3, turn: float, planks: Array) -> Node3D:
	var n := Node3D.new(); n.name = "Stake"; n.position = at; n.rotation.y = turn; parent.add_child(n); var tall: float = planks[0][1] + size(planks[0][0]).y * 0.5 + 0.16; _box(n, Vector3(0.12, tall + 0.5, 0.10), "timber", Vector3(0, (tall - 0.5) * 0.5, 0)); _box(n, Vector3(0.15, 0.03, 0.13), "iron", Vector3(0, tall + 0.015, 0))
	var c := CylinderShape3D.new(); c.radius = 0.08; c.height = tall + 0.5; _solid(n, c, Transform3D(Basis(), Vector3(0, (tall - 0.5) * 0.5, 0)))
	for q: Array in planks:
		var s := size(q[0]); var b := board(q[0], false, 0.04); b.transform = Transform3D(Basis(Vector3.BACK, q[3]), Vector3(q[2], q[1], 0.07)); n.add_child(b); var box := BoxShape3D.new(); box.size = Vector3(s.x, s.y, 0.06); _solid(n, box, b.transform)
		for y: float in [-0.09, 0.09]: _rod(n, 0.011, 0.014, "iron", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, float(q[1]) + y, 0.093)), 30.0)		# two screws
	_weld(n, "stake"); return n


## Two boards that lean against each other on the pavement, to be read from both sides.
static func on_legs(parent: Node3D, id: String, at: Vector3, turn: float) -> Array[MeshInstance3D]:
	const LEAN := 0.20; var s := size(id); var n := Node3D.new(); n.name = "Legs_" + id; n.position = at; n.rotation.y = turn; parent.add_child(n); var out: Array[MeshInstance3D] = []; var tall := s.y + 0.12
	for side: float in [1.0, -1.0]:
		var half := Node3D.new(); half.basis = Basis(Vector3.UP, 0.0 if side > 0.0 else PI) * Basis(Vector3.RIGHT, -LEAN); half.position = Vector3(0, tall * cos(LEAN), 0.02 * side); n.add_child(half)
		var b := board(id, false, 0.03); b.position = Vector3(0, -s.y * 0.5 - 0.02, 0); half.add_child(b); out.append(b)
		for x: float in [-1.0, 1.0]: _box(half, Vector3(0.045, tall, 0.036), "timber", Vector3(x * (s.x * 0.5 + 0.0225), -tall * 0.5, 0), 90.0)
	var foot := tall * sin(LEAN) * 2.0 + 0.08; var c := ConvexPolygonShape3D.new(); var p := PackedVector3Array(); for x: float in [-0.5, 0.5]: for q: Vector2 in [Vector2(-foot * 0.5, 0), Vector2(foot * 0.5, 0), Vector2(-0.05, tall), Vector2(0.05, tall)]: p.append(Vector3(x * (s.x + 0.09), q.y, q.x))
	c.points = p; _solid(n, c, Transform3D()); _weld(n, "legs"); return out


# ---- what they say -------------------------------------------------------------------------------------------------------
static func _piece(w: String) -> Array:
	if _words.is_empty(): _words = JSON.parse_string(FileAccess.get_file_as_string(AT + "words.json"))
	return _words.get(w, [])


## Puts words on the strip of a board: rows from the top, each a list of [word, colour, how far from the one before]. A number is put together from its figures. They are as large as fits.
static func say(b: MeshInstance3D, rows: Array) -> void:
	var id: String = b.get_meta("sign"); if b.get_meta("says", []) == rows: return
	b.set_meta("says", rows.duplicate(true)); var full := size(id); var q: Array = ALL[id].strip; var tall: float = q[3] / rows.size(); var spot := PackedVector4Array(); var piece := PackedVector4Array(); var tone := PackedColorArray(); var plain := PackedStringArray()
	for r in rows.size():
		var parts := []; var wide := 0.0
		for w: Array in rows[r]:
			var bits: Array = [w[0]] if not _piece(w[0]).is_empty() else Array(String(w[0]).split("")); plain.append(w[0])
			for i in bits.size():
				var p := _piece(bits[i]); if p.is_empty(): push_error("nobody has painted '%s'" % bits[i]); continue
				if parts.size(): wide += 0.12 if i > 0 else float(w[2]) if w.size() > 2 else 0.55
				parts.append([p, wide, w[1]]); wide += float(p[4])
		var high := minf(tall * (0.60 if rows.size() == 1 else 0.66), (float(q[2]) - 0.10) / maxf(wide, 0.01)); var x0 := float(q[0]) - wide * high * 0.5; var y0: float = q[1] + q[3] * 0.5 - tall * (r + 0.5)
		for k: Array in parts:
			var p: Array = k[0]; var l := x0 + float(k[1]) * high; var up := y0 + high * 0.68; var low := y0 - high * 0.68; spot.append(Vector4(0.5 + l / full.x, 0.5 - up / full.y, 0.5 + (l + float(p[4]) * high) / full.x, 0.5 - low / full.y)); piece.append(Vector4(p[0], p[1], p[0] + p[2], p[1] + p[3])); tone.append(k[2])
	b.set_meta("text", " ".join(plain)); var m := b.get_surface_override_material(0) as ShaderMaterial; m.set_shader_parameter("many", mini(spot.size(), 20)); m.set_shader_parameter("spot", spot); m.set_shader_parameter("piece", piece); m.set_shader_parameter("tone", tone)
