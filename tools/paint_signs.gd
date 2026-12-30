extends Node
## Paints every sign in Signs.ALL into assets/signs: what it looks like (<id>.webp), its relief (<id>_n.webp), and the words that come and go (words.png, words.json).
## The letters are the outlines of the game's own font, made to fit between the margins, so they are part of the board and not something in front of it.
## Boards beside a road (look "paper") are printed: a picture from tools/signs_art, lettering in the hands of tools/city_dress/fonts, and then some years of wind and weather.
## godot --headless --path . res://tools/paint_signs.tscn [-- --only a,b]     Then import once (godot --headless --import).
##
## A FRIEND OF OTTO'S HAS ANOTHER NAME, or their shop has? Change it in data/friends/friends.json ("sign" and "shop", as they are to be painted) and paint everything that carries it again,
## the boards beside the road and on the roofs, the shops themselves, what hangs there and what sticks in the window:
##     godot --headless --path . res://tools/paint_signs.tscn -- --only friends        and then        godot --headless --path . --import
## The lettering makes room by itself. These sheets come out of tools/ads (Python; the one that every Blender brings along will do. If it is somewhere unusual, SIGNS_PYTHON says where).

const OUT := "res://assets/signs/"
const WOOD := "res://assets/town/textures/wood_planks_01_diff.webp"
const DOTS := 340.0				# to the metre, unless the sign asks for more
const VERSION := 2				# of the painting itself: one more whenever it changes
const ADS := 1					# the same for whatever tools/ads paints
const DONE := "res://tools/signs_painted.json"
const ART := "res://tools/signs_art/"
const HANDS: Dictionary = preload("res://tools/city_dress/paint_prints.gd").FONTS
var font: FontVariation
var own: Font					# the game's own letters
var hands := {}
var ts: TextServer
var planks: Image
var lock := Mutex.new()
var told: Array[String] = []

## Little pictures, 100 x 100. {ink} is the colour of the letters, {ground} that of the board.
const ICONS := {
	"dookie": "<path d='M55 4C56 12 66 16 62 27C75 27 81 37 75 46C90 48 95 60 88 70C99 75 97 95 82 95H18C3 95 1 75 12 70C5 60 10 48 25 46C19 36 26 27 38 28C49 27 55 17 55 4Z' fill='#8a4d22'/><path d='M27 46C42 50 60 50 75 46M14 70C36 75 66 75 87 70M40 28C48 31 56 30 62 27' fill='none' stroke='#5a2f12' stroke-width='4' stroke-linecap='round'/><circle cx='38' cy='58' r='10' fill='#ffffff'/><circle cx='62' cy='58' r='10' fill='#ffffff'/><circle cx='40' cy='60' r='5' fill='#1c120a'/><circle cx='60' cy='60' r='5' fill='#1c120a'/><path d='M36 79C44 88 56 88 64 79' fill='none' stroke='#2c1608' stroke-width='5' stroke-linecap='round'/>",
	"sort": "<path d='M54.6 17.3A33 33 0 0 1 82.7 45.4' fill='none' stroke='{ink}' stroke-width='14'/><path d='M85.6 66.2L97.5 43.3L67.8 47.5Z' fill='{ink}'/><path d='M76.0 70.3A33 33 0 0 1 37.6 80.6' fill='none' stroke='{ink}' stroke-width='14'/><path d='M18.2 72.7L32.0 94.5L43.3 66.7Z' fill='{ink}'/><path d='M19.4 62.4A33 33 0 0 1 29.7 24.0' fill='none' stroke='{ink}' stroke-width='14'/><path d='M46.2 11.1L20.4 12.2L38.9 35.8Z' fill='{ink}'/>",
	"paper": "<path d='M10 14H78V80C78 86 82 90 88 90H20C14 90 10 86 10 80Z' fill='{ink}'/><path d='M78 34H92V80C92 86 90 90 86 90C80 90 78 86 78 80Z' fill='{ink}' fill-opacity='0.7'/><path d='M20 26H68' stroke='{ground}' stroke-width='9'/><path d='M20 42H40M20 52H40M20 62H40M20 72H68' stroke='{ground}' stroke-width='5'/><rect x='47' y='39' width='21' height='26' fill='{ground}'/>",
	"bottle": "<path d='M41 4H59V26C59 34 72 38 72 52V88C72 93 69 96 64 96H36C31 96 28 93 28 88V52C28 38 41 34 41 26Z' fill='{ink}'/><path d='M28 56H72V78H28Z' fill='{ground}'/><path d='M38 67H62' stroke='{ink}' stroke-width='5' stroke-linecap='round'/>",
	"tin": "<path d='M18 18V82C18 91 82 91 82 82V18Z' fill='{ink}'/><ellipse cx='50' cy='18' rx='32' ry='10' fill='{ink}' stroke='{ground}' stroke-width='4'/><path d='M18 36C30 44 70 44 82 36V66C70 74 30 74 18 66Z' fill='{ground}'/><ellipse cx='50' cy='17' rx='10' ry='4' fill='none' stroke='{ground}' stroke-width='3'/>",
	"boot": "<path d='M26 8H60V48C62 58 90 56 94 74V84H26Z' fill='{ink}'/><path d='M22 86H95V95H22Z' fill='{ink}'/><path d='M46 20H60M46 31H60M47 42H60' stroke='{ground}' stroke-width='5' stroke-linecap='round'/><path d='M80 66L94 74V84H78C74 76 76 70 80 66Z' fill='{ground}'/>",
	"plunger": "<path d='M45 4H55V58H45Z' fill='#ffcb3d' stroke='#d8891a' stroke-width='3' stroke-linejoin='round'/><path d='M40 56H60C62 66 84 70 88 94H12C16 70 38 66 40 56Z' fill='#ffcb3d' stroke='#d8891a' stroke-width='4' stroke-linejoin='round'/><path d='M27 86C30 78 38 74 44 71' fill='none' stroke='#fff0b5' stroke-width='5' stroke-linecap='round'/>",
	"kilo": "<path d='M34 24A17 17 0 1 1 66 24H82L96 92H4L18 24Z' fill='{ink}'/><circle cx='50' cy='20' r='7' fill='{ground}'/><path d='M26 46V80M46 46L28 63L47 80' fill='none' stroke='{ground}' stroke-width='7'/><path d='M76 52C66 42 54 50 54 63C54 78 70 82 77 74V65H67' fill='none' stroke='{ground}' stroke-width='7'/>",
	"cup": "<path d='M14 40H70V60C70 77 59 86 42 86C25 86 14 77 14 60Z' fill='{ink}'/><path d='M69 47H76C90 47 89 69 74 70L67 71' fill='none' stroke='{ink}' stroke-width='7' stroke-linecap='round'/><path d='M8 93H76' stroke='{ink}' stroke-width='6' stroke-linecap='round'/><path d='M28 31C21 23 34 18 28 8M43 31C36 23 49 18 43 8M58 31C51 23 64 18 58 8' fill='none' stroke='#f0b64e' stroke-width='5.5' stroke-linecap='round'/><path d='M22 48V60C22 66 24 71 28 74' fill='none' stroke='#ffffff' stroke-width='4' stroke-linecap='round'/>",
	"bread": "<path d='M12 57C3 43 11 26 27 29C36 17 64 17 73 29C89 26 97 43 88 57V78C88 83 85 86 80 86H20C15 86 12 83 12 78Z' fill='#e9a94f'/><path d='M20 57C13 46 18 35 30 38C39 27 61 27 70 38C82 35 87 46 80 57V77H20Z' fill='#f8d79a'/><path d='M34 48L42 66M50 46L58 66M66 48L72 62' stroke='#c67f34' stroke-width='5.5' stroke-linecap='round'/>",
	"wings": "<path d='M29 47C15 46 6 38 2 24C13 31 21 32 31 33Z' fill='{ink}'/><path d='M29 60C18 61 9 55 5 46C15 49 22 48 30 48Z' fill='{ink}'/><path d='M71 47C85 46 94 38 98 24C87 31 79 32 69 33Z' fill='{ink}'/><path d='M71 60C82 61 91 55 95 46C85 49 78 48 70 48Z' fill='{ink}'/><rect x='25' y='31' width='50' height='38' rx='4' fill='{ink}'/><path d='M28 35L50 54L72 35' fill='none' stroke='{ground}' stroke-width='4.5' stroke-linejoin='round' stroke-linecap='round'/><path d='M28 65L42 51M72 65L58 51' fill='none' stroke='{ground}' stroke-width='3.5' stroke-linecap='round'/><circle cx='50' cy='53' r='6.5' fill='#e2574c'/>",
	"apple": "<path d='M50 34C39 22 13 25 13 53C13 77 32 95 44 90C48 88 52 88 56 90C68 95 87 77 87 53C87 25 61 22 50 34Z' fill='#e4473a'/><path d='M24 52C24 42 29 36 37 35' fill='none' stroke='#ffb4a4' stroke-width='6' stroke-linecap='round'/><path d='M50 36C49 25 52 15 58 9' fill='none' stroke='#7c4a26' stroke-width='6' stroke-linecap='round'/><path d='M56 24C62 9 78 9 88 13C83 28 68 32 56 24Z' fill='#9ad45c'/>",
	"towers": "<rect x='8' y='38' width='24' height='54' fill='{ink}'/><path d='M36 14L50 6L64 14V92H36Z' fill='{ink}'/><rect x='68' y='28' width='24' height='64' fill='{ink}'/><path d='M13 48H27M13 58H27M13 68H27M13 78H27M41 24H59M41 35H59M41 46H59M41 57H59M41 68H59M73 38H87M73 48H87M73 58H87M73 68H87M73 78H87' stroke='{ground}' stroke-width='4.5'/><rect x='45' y='78' width='10' height='14' fill='{ground}'/>",
	"anchor": "<circle cx='50' cy='16' r='9' fill='none' stroke='{ink}' stroke-width='7'/><path d='M50 26V88M30 38H70' stroke='{ink}' stroke-width='9' stroke-linecap='round'/><path d='M14 58C16 78 32 89 50 90C68 89 84 78 86 58' fill='none' stroke='{ink}' stroke-width='9' stroke-linecap='round'/><path d='M4 66L15 48L27 65Z M73 65L85 48L96 66Z' fill='{ink}'/>",
	"book": "<path d='M50 6L98 26L50 46L2 26Z' fill='{ink}'/><path d='M22 40V62C22 74 78 74 78 62V40L50 52Z' fill='{ink}'/><path d='M91 30V62' stroke='#ffcf4d' stroke-width='5' stroke-linecap='round'/><circle cx='91' cy='68' r='6.5' fill='#ffcf4d'/><path d='M14 88H86' stroke='{ink}' stroke-width='7' stroke-linecap='round'/>",
	"palette": "<path d='M50 10C22 10 4 29 4 52C4 76 24 92 46 92C56 92 57 84 54 78C51 71 55 64 64 64H78C90 64 96 56 96 46C96 25 76 10 50 10Z' fill='{ink}'/><circle cx='28' cy='40' r='8' fill='#e4473a'/><circle cx='50' cy='28' r='8' fill='#ffc53d'/><circle cx='73' cy='38' r='8' fill='#46a35c'/><circle cx='26' cy='63' r='8' fill='#3d86d6'/>",
	"basket": "<path d='M20 46C20 4 80 4 80 46' fill='none' stroke='{ink}' stroke-width='7'/><circle cx='34' cy='40' r='12' fill='#e4473a'/><circle cx='55' cy='36' r='13' fill='#ffb02e'/><circle cx='72' cy='42' r='10' fill='#8bcf5a'/><path d='M8 47H92L82 90H18Z' fill='{ink}'/><path d='M15 60H85M19 74H81M34 48L38 90M50 48V90M66 48L62 90' stroke='{ground}' stroke-width='3.6'/>",
	"bridge": "<path d='M4 66H96' stroke='{ink}' stroke-width='9' stroke-linecap='round'/><path d='M28 88V18M72 88V18' stroke='{ink}' stroke-width='9' stroke-linecap='round'/><path d='M4 56C14 50 23 38 28 22C34 58 66 58 72 22C77 38 86 50 96 56' fill='none' stroke='{ink}' stroke-width='5.5'/><path d='M40 44V64M50 49V64M60 44V64M16 48V64M84 48V64' stroke='{ink}' stroke-width='4'/><path d='M4 94C12 88 18 88 26 94C34 100 40 88 50 94C60 100 66 88 74 94C82 100 88 88 96 94' fill='none' stroke='#8fd0ea' stroke-width='5' stroke-linecap='round'/>",
	"bus": "<path d='M8 26C8 18 12 15 20 15H80C88 15 92 18 92 26V74C92 78 90 80 86 80H14C10 80 8 78 8 74Z' fill='#ffc53d'/><path d='M16 26H46V48H16Z M52 26H84V48H52Z' fill='{ground}'/><path d='M8 58H92' stroke='#d9861c' stroke-width='5'/><circle cx='28' cy='80' r='11' fill='{ink}'/><circle cx='72' cy='80' r='11' fill='{ink}'/><circle cx='28' cy='80' r='4.5' fill='{ground}'/><circle cx='72' cy='80' r='4.5' fill='{ground}'/>",
	"lift": "<rect x='16' y='6' width='68' height='88' rx='8' fill='none' stroke='{ink}' stroke-width='7'/><path d='M50 8V92' stroke='{ink}' stroke-width='4'/><path d='M33 34L43 50H23Z' fill='#7fe0a6'/><path d='M67 66L77 50H57Z' fill='#ffc53d'/>",
	"heli": "<path d='M8 16H82' stroke='{ink}' stroke-width='6' stroke-linecap='round'/><path d='M45 16V28' stroke='{ink}' stroke-width='6'/><path d='M20 48C20 34 32 27 46 27C60 27 66 34 70 42L96 38V50L70 58C66 68 58 74 44 74C28 74 20 64 20 48Z' fill='#ff8b2b'/><path d='M27 47C27 38 34 34 43 34V52H27Z' fill='#d4f1ff'/><path d='M94 30V56' stroke='#ff8b2b' stroke-width='6' stroke-linecap='round'/><path d='M34 74V84M56 72V84M22 86H70' stroke='{ink}' stroke-width='6' stroke-linecap='round'/>",
	"star": "<path d='M50 5L63 35L96 38L71 60L79 92L50 75L21 92L29 60L4 38L37 35Z' fill='#ffcb3d' stroke='#d8891a' stroke-width='4' stroke-linejoin='round'/><path d='M50 22L57 40L43 40Z' fill='#fff0b5'/>",
	"tale": "<path d='M50 34C40 24 22 22 8 27V84C22 79 40 81 50 90C60 81 78 79 92 84V27C78 22 60 24 50 34Z' fill='{ink}'/><path d='M50 34V90' stroke='{ground}' stroke-width='4'/><path d='M17 40Q30 36 41 43M17 54Q30 50 41 57M17 68Q30 64 41 71' fill='none' stroke='{ground}' stroke-width='4.5' stroke-linecap='round'/><path d='M71 40L75 51L87 52L78 59L81 71L71 64L61 71L64 59L55 52L67 51Z' fill='#ffc53d'/><path d='M50 22L46 8M66 20L72 7M34 20L28 7' stroke='#ffc53d' stroke-width='5' stroke-linecap='round'/>",
	"bell": "<path d='M14 70C14 40 30 26 50 26S86 40 86 70Z' fill='#ffc53d' stroke='#e0a020' stroke-width='3'/><path d='M27 62C28 46 37 37 48 35' fill='none' stroke='#fff0b5' stroke-width='6' stroke-linecap='round'/><rect x='8' y='71' width='84' height='11' rx='5' fill='#8a5a34'/><rect x='46' y='17' width='8' height='11' fill='{ink}'/><rect x='38' y='11' width='24' height='9' rx='4' fill='#e8432e'/><path d='M12 34L5 27M88 34L95 27M22 20L18 10M78 20L82 10' stroke='{ink}' stroke-width='5' stroke-linecap='round'/>",
	"duck": "<path d='M20 56C10 54 7 44 9 38C17 46 26 47 36 46C32 40 31 34 32 28C34 15 45 8 57 10C70 12 77 24 73 36C71 42 68 46 68 48C80 50 88 58 86 70C84 82 70 88 50 88C32 88 18 78 20 56Z' fill='#ffc53d'/><path d='M71 26L92 27C94 33 86 38 73 37Z' fill='#f0762a'/><circle cx='58' cy='25' r='5' fill='{ground}'/><path d='M40 62C48 72 62 72 70 62' fill='none' stroke='#e0a020' stroke-width='6' stroke-linecap='round'/><path d='M6 92Q18 84 30 92T54 92T78 92T96 90' fill='none' stroke='#7cc6e8' stroke-width='5' stroke-linecap='round'/>",
	"cheese": "<circle cx='54' cy='50' r='37' fill='#ffc53d' stroke='#e8432e' stroke-width='6'/><circle cx='42' cy='42' r='6' fill='{ground}'/><circle cx='66' cy='42' r='6' fill='{ground}'/><path d='M36 58Q54 78 72 58' fill='none' stroke='{ground}' stroke-width='6' stroke-linecap='round'/><path d='M4 30H16M1 50H12M4 70H16' stroke='{ink}' stroke-width='6' stroke-linecap='round'/>",
	"ring": "<ellipse cx='50' cy='50' rx='40' ry='43' fill='none' stroke='#ffc53d' stroke-width='10'/><ellipse cx='50' cy='50' rx='33' ry='36' fill='none' stroke='#fff0b5' stroke-width='2.5'/><circle cx='55' cy='27' r='7.5' fill='{ink}'/><path d='M52 38L45 56L58 66L54 82M45 56L38 70L24 71M50 41L36 46L32 56M54 42L63 52L74 49' fill='none' stroke='{ink}' stroke-width='7' stroke-linecap='round' stroke-linejoin='round'/>",
	"crown": "<path d='M10 78L4 26L28 48L50 12L72 48L96 26L90 78Z' fill='#ffc53d' stroke='#c9821a' stroke-width='3' stroke-linejoin='round'/><rect x='10' y='80' width='80' height='12' rx='4' fill='#e9a22b'/><circle cx='50' cy='62' r='7' fill='#e4473a'/><circle cx='27' cy='65' r='5.5' fill='#3d86d6'/><circle cx='73' cy='65' r='5.5' fill='#3d86d6'/><circle cx='4' cy='24' r='5' fill='#fff0b5'/><circle cx='50' cy='10' r='6' fill='#fff0b5'/><circle cx='96' cy='24' r='5' fill='#fff0b5'/>",
	"parcel": "<path d='M12 34H88V88H12Z' fill='#c98a4b'/><path d='M8 24H92V42H8Z' fill='#dca365'/><path d='M44 24H56V88H44Z' fill='#d6332a'/><path d='M50 24C40 4 22 6 26 18C28 24 40 25 50 24C60 25 72 24 74 18C78 6 60 4 50 24Z' fill='none' stroke='#d6332a' stroke-width='6.5' stroke-linejoin='round'/><path d='M12 42H88' stroke='#9c6530' stroke-width='3'/>",
	"pair": "<circle cx='24' cy='22' r='12' fill='#4aa3f0'/><path d='M12 92L18 62L14 44C14 36 32 34 36 42L50 48' fill='none' stroke='#4aa3f0' stroke-width='12' stroke-linecap='round' stroke-linejoin='round'/><path d='M18 62L36 90' stroke='#4aa3f0' stroke-width='12' stroke-linecap='round'/><circle cx='76' cy='22' r='12' fill='#ffb02e'/><path d='M88 92L82 62L86 44C86 36 68 34 64 42L50 48' fill='none' stroke='#ffb02e' stroke-width='12' stroke-linecap='round' stroke-linejoin='round'/><path d='M82 62L64 90' stroke='#ffb02e' stroke-width='12' stroke-linecap='round'/>",
	"flower": "<path d='M50 50V95M50 82C38 82 31 74 28 64M50 88C62 88 69 80 72 70' stroke='#8fd46a' stroke-width='7' fill='none' stroke-linecap='round'/><g fill='#ff9dbd'><circle cx='50' cy='17' r='14'/><circle cx='69' cy='31' r='14'/><circle cx='62' cy='52' r='14'/><circle cx='38' cy='52' r='14'/><circle cx='31' cy='31' r='14'/></g><circle cx='50' cy='36' r='12' fill='#ffc53d'/>",
	"slice": "<path d='M9 24C33 9 67 9 91 24L50 95Z' fill='#ffc53d'/><path d='M9 24C33 9 67 9 91 24L86 34C62 21 38 21 14 34Z' fill='#e08a2a'/><circle cx='40' cy='45' r='8.5' fill='#c93a34'/><circle cx='62' cy='49' r='7.5' fill='#c93a34'/><circle cx='50' cy='69' r='6.5' fill='#c93a34'/>",
	"hat": "<path d='M27 14H73L71 70H29Z' fill='{ink}'/><path d='M28.4 52H71.6L71 68H29Z' fill='#e0533f'/><rect x='6' y='68' width='88' height='13' rx='6.5' fill='{ink}'/>",
	"up": "<path d='M50 6L92 54H66V94H34V54H8Z' fill='{ink}'/>",
	"bascule": "<path d='M0 58H20L49 16L59 23L31 64V80H0Z' fill='{ink}'/><path d='M100 58H84L69 36L59 43L73 64V80H100Z' fill='{ink}'/><path d='M2 93C10 86 18 86 26 93C34 100 42 86 50 93C58 100 66 86 74 93C82 100 90 86 98 93' fill='none' stroke='{ink}' stroke-width='6' stroke-linecap='round'/>",
	"gull": "<path d='M0 40C14 20 36 20 47 40C49 34 55 34 57 40C66 18 88 14 100 32C86 26 72 34 63 52C60 60 54 64 48 62L38 70L41 58C32 38 16 32 0 40Z' fill='{ink}'/><path d='M52 74C46 84 46 94 53 95C60 94 59 84 52 74Z' fill='{ink}'/>",
	"hop": "<path d='M0 96V72L30 60V96Z M100 96V72L72 60V96Z' fill='{ink}'/><g transform='rotate(-15 52 30)'><path d='M10 40C9 31 13 28 24 27L35 13C37 10 40 9 44 9H62C67 9 71 11 74 16L80 27C90 28 95 31 95 41H10Z' fill='{ink}'/><path d='M33 26L40 16H52V26Z M56 16H63C66 16 67 17 69 20L72 26H56Z' fill='{ground}'/><circle cx='29' cy='42' r='9.5' fill='{ink}'/><circle cx='29' cy='42' r='4' fill='{ground}'/><circle cx='76' cy='42' r='9.5' fill='{ink}'/><circle cx='76' cy='42' r='4' fill='{ground}'/></g>",
	"down": "<path d='M50 94L92 46H66V6H34V46H8Z' fill='{ink}'/>",
	"left": "<path d='M6 50L54 92V66H94V34H54V8Z' fill='{ink}'/>",
	"right": "<path d='M94 50L46 92V66H6V34H46V8Z' fill='{ink}'/>",
	"star_on": "<path d='M50 5L63 35L96 38L71 60L79 92L50 75L21 92L29 60L4 38L37 35Z' fill='{ink}'/>",
	"star_off": "<path d='M50 15L60 39L86 42L66 59L72 84L50 71L28 84L34 59L14 42L40 39Z' fill='none' stroke='{ink}' stroke-width='6' stroke-linejoin='round'/>",
}
## The town under its name: 560 x 110.
const SKYLINE := "<path d='M0 110V84H30V58H58V84H76V40H104V26L118 14L132 26V84H150V64H186V96H204V48H232V84H246V70H268V30H286V8H292V30H312V84H330V54H362V92H380V36H396L410 22L424 36V84H444V66H476V44H502V84H524V74H560V110Z' fill='{ink}'/><path d='M36 66H52M36 76H52M82 50H98M82 62H98M82 74H98M110 36H126M110 48H126M110 60H126M110 72H126M156 72H180M156 84H180M210 58H226M210 70H226M274 40H306M274 52H306M274 64H306M274 76H306M336 62H356M336 74H356M386 46H418M386 58H418M386 70H418M450 74H470M482 54H496M482 66H496M482 78H496' stroke='{ground}' stroke-width='4'/>"


## Enough to ask _draw where everything goes; the tests do that.
func begin() -> void: ts = TextServerManager.get_primary_interface(); font = FontVariation.new(); font.base_font = load("res://assets/ui/fredoka.woff2"); font.variation_opentype = { ts.name_to_tag("wght"): 700 }; own = font.base_font
## The hand the next line is written in; "" is the game's own.
func _hand(k := "") -> void:
	if k != "" and not hands.has(k): var f := FontFile.new(); if f.load_dynamic_font(ProjectSettings.globalize_path("res://tools/city_dress/fonts/" + HANDS[k])) != OK: push_error("no such hand: " + k)
	else: hands[k] = f
	font.base_font = own if k == "" else hands[k]; font.variation_opentype = { ts.name_to_tag("wght"): 700 } if k == "" else {}; font.spacing_glyph = 0 if k == "" else int({ "bebas": 9, "limelight": 8 }.get(k, 0))
## What a picture was painted from. If the table says something else by now, it has to be painted again.
## What stands along the way to New Nibbling is seen from a car. It may take less room: its relief is half as large as its picture, and both are packed in the smaller way (_how).
static func lean(id: String) -> bool: return ["board_", "road_", "yet_", "roof_", "shop_", "hang_", "poster_"].any(func(q: String) -> bool: return id.begins_with(q))
static func mark(id: String) -> String:
	var s: Dictionary = Signs.ALL[id]; if not s.has("ad"): return ("%d %s" % [VERSION, JSON.stringify(s)]).md5_text()
	return ("%s %s" % [JSON.stringify(s), friends()]).md5_text()
## And what everything was painted from that carries the name of a friend: what they and their shops are called, where those are, and the brands.
static func friends() -> String:
	var who := FriendRoster.all(); var names := who.keys().map(func(q: String) -> Array: return [q, who[q].sign, who[q].shop, who[q].house]); return ("%d %s %s" % [ADS, JSON.stringify(names), FileAccess.get_file_as_string("res://tools/ads/brands.json").replace("\r", "")]).md5_text()


func _ready() -> void:
	begin(); planks = (load(WOOD) as Texture2D).get_image(); if planks.is_compressed(): planks.decompress()
	planks.convert(Image.FORMAT_L8); planks.rotate_90(CLOCKWISE); DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT)); var only := PackedStringArray(); var a := OS.get_cmdline_user_args(); if a.has("--only"): only = a[a.find("--only") + 1].split(",")
	var ids: Array = Signs.ALL.keys().filter(func(id: String) -> bool: return only.is_empty() or only.has(id) or only.has("friends") and Signs.ALL[id].has("ad")); var draft := {}
	var ads := ids.filter(func(id: String) -> bool: return Signs.ALL[id].has("ad")); ids = ids.filter(func(id: String) -> bool: return not ads.has(id)); if ads.size() and not _ads(ads, only.is_empty() or only.has("friends")): get_tree().quit(1); return
	for id: String in ids: draft[id] = _draw(id, Signs.ALL[id])		# the font may only be asked by one at a time
	var job := WorkerThreadPool.add_group_task(func(i: int) -> void: _paint(ids[i], Signs.ALL[ids[i]], draft[ids[i]]), ids.size(), 8, true, "signs"); WorkerThreadPool.wait_for_group_task_completion(job)
	if only.is_empty() or only.has("words"): _words()
	told.sort(); for t in told: print(t)
	var marks: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DONE)) if FileAccess.file_exists(DONE) else {}
	for id: String in ids + ads: marks[id] = mark(id)
	for id: String in marks.keys(): if not id in ["words", "friends"] and not Signs.ALL.has(id): marks.erase(id)
	if only.is_empty() or only.has("friends"): marks["friends"] = friends()
	marks["words"] = JSON.stringify([Signs.WORDS, Signs.PIECES]).md5_text(); var f := FileAccess.open(DONE, FileAccess.WRITE); f.store_string(JSON.stringify(marks, " ", true) + "\n"); f.close()
	print("SIGNS | %d painted" % (ids.size() + ads.size())); get_tree().quit()


# ---- Otto's friends ------------------------------------------------------------------------------------------------------
## Their sheets; `every`: with what hangs at their shops.
func _ads(ids: Array, every: bool) -> bool:
	var py := _python(); if py == "": push_error("no Python with numpy and OpenImageIO: install Blender, or say in SIGNS_PYTHON where one is"); return false
	var said := []; var e := OS.execute(py, [ProjectSettings.globalize_path("res://tools/ads/paint.py")] + ([] if every else ["--only", ",".join(ids)]), said, true); print("".join(said).strip_edges()); if e != 0: push_error("tools/ads/paint.py stopped with %d" % e); return false
	FriendAds.forget(); for id: String in FriendAds.sheets(): for f: String in [id + ".webp", id + "_n.webp"]: _how(f, f.ends_with("_n.webp"))
	return true
## Every Blender has one inside, and that has all we need.
static func _python() -> String:
	var own := OS.get_environment("SIGNS_PYTHON"); if own != "": return own
	var at := []; for q: String in ["/Applications/Blender.app/Contents/Resources", "C:/Program Files/Blender Foundation", "/usr/share/blender", "/opt/blender"]:
		for d in DirAccess.get_directories_at(q): at.append(q + "/" + d); for e in DirAccess.get_directories_at(q + "/" + d): at.append(q + "/" + d + "/" + e)
	at.reverse()		# the newest first
	for q: String in at: for bin: String in [q + "/python/bin", q + "/python"]: for f in DirAccess.get_files_at(bin): if f == "python.exe" or f.begins_with("python3") and not f.contains("config"): return bin + "/" + f
	return ""


# ---- letters as outlines -------------------------------------------------------------------------------------------------
## A line of text as one path, drawn 256 high, and the box that the ink itself fills.
func _outline(text: String) -> Array:
	var line := TextLine.new(); line.add_string(text, font, 256); var d := PackedStringArray(); var x := 0.0; var box := Rect2(); var first := true
	for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		for n in maxi(int(g.repeat), 1):
			var c: Dictionary = ts.font_get_glyph_contours(g.font_rid, 256, g.index); var at := Vector2(x, 0) + (g.offset as Vector2); x += float(g.advance); if c.is_empty(): continue
			var from := 0
			for last: int in c.contours:
				d.append(_curve(c.points, from, last, at)); from = last + 1
			for p: Vector3 in c.points:
				var q := at + Vector2(p.x, p.y); if first: box = Rect2(q, Vector2.ZERO); first = false
				box = box.expand(q)
	return [" ".join(d), box]


## One closed outline: points on the line, and points that pull it (two such in a row have a point on the line half way between them).
func _curve(p: PackedVector3Array, from: int, last: int, at: Vector2) -> String:
	var q: Array[Vector3] = []
	for i in range(from, last + 1):
		var a := p[i]; var b := p[from if i == last else i + 1]; q.append(a)
		if a.z == 0.0 and b.z == 0.0: q.append(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 1.0))
	while q[0].z != 1.0: q.append(q.pop_front())
	var f := func(v: Vector3) -> String: return "%.2f %.2f" % [v.x + at.x, v.y + at.y]
	var s := "M" + String(f.call(q[0])); var i := 1; q.append(q[0])
	while i < q.size():
		if q[i].z == 1.0: s += "L" + String(f.call(q[i])); i += 1
		elif q[i].z == 2.0: s += "C%s %s %s" % [f.call(q[i]), f.call(q[i + 1]), f.call(q[i + 2])]; i += 3
		else: s += "Q%s %s" % [f.call(q[i]), f.call(q[i + 1])]; i += 2
	return s + "Z"


## Fits a line into a box: as large as both sides allow, in the middle or to the left. Capital letters all get the same height, whatever hangs over.
func _fit(text: String, r: Rect2, colour: String, left := false, cap := 0.0) -> Array:
	var o := _outline(text); var b: Rect2 = o[1]; var tall := 256.0 * 0.70; if -b.position.y > tall * 1.1: tall = -b.position.y		# with an accent on top it needs its room as well
	var k := minf(r.size.x / b.size.x, (cap if cap > 0.0 else r.size.y) / tall); var wide := b.size.x * k
	var x := r.position.x + (0.0 if left else (r.size.x - wide) * 0.5) - b.position.x * k; var y := r.position.y + r.size.y * 0.5 + tall * k * 0.5
	return ["<path transform='translate(%.2f %.2f) scale(%.5f)' d='%s' fill='%s'/>" % [x, y, k, o[0], colour], Rect2(x + b.position.x * k, y + b.position.y * k, wide, b.size.y * k), tall * k, k]


func _icon(kind: String, r: Rect2, ink: String, ground: String) -> String:
	var k := minf(r.size.x, r.size.y) / 100.0; var at := r.get_center() - Vector2.ONE * 50.0 * k
	return "<g transform='translate(%.2f %.2f) scale(%.4f)'>%s</g>" % [at.x, at.y, k, String(ICONS[kind]).replace("{ink}", ink).replace("{ground}", ground)]


# ---- what goes where -----------------------------------------------------------------------------------------------------
## Everything on a sign, in centimetres: [what is painted, what stands out of the board, the box the letters fill, how high they are].
func _draw(id: String, s: Dictionary) -> Array:
	var w: float = s.size[0] * 100.0; var h: float = s.size[1] * 100.0; var look: String = s.look; var ink := "#" + String(s.get("ink", "f6faff")); var ground := "#" + String(s.get("ground", "144a86")); if ground == "#": ground = "#4a3626"
	var under := ""; var over := ""; var letters: Array[String] = []; var words: Array[Rect2] = []; var high: Array[float] = []; var small := minf(w, h); var edge: float = small * float(s.get("margin", 0.10)); var r := Rect2(edge, edge, w - edge * 2.0, h - edge * 2.0)
	var write := func(text: String, box: Rect2, colour := "", left := false, cap := 0.0) -> Rect2:
		var f := _fit(text, box, colour if colour != "" else ink, left, cap); letters.append(f[0]); words.append(f[1]); high.append(f[2]); return f[1]		# what is caught in here is a copy, but not a list
	if s.has("ad"):		# painted elsewhere, and told where the letters are
		for l: Array in FriendAds.facts(id).lines: words.append(Rect2(l[0] * 100.0, l[1] * 100.0, l[2] * 100.0, l[3] * 100.0)); high.append(l[3] * 100.0)
		return [under, over, words, high]
	if look == "paper": return _bill(s, w, h)
	if s.has("plate"): return _plate(s, w, h, ink, ground)
	match look:
		"shop":
			var trim: String = s.trim; var t := h * 0.045
			if trim == "airmail":
				under += "<rect x='0' y='0' width='%f' height='%f' fill='#f4f1e8'/>" % [w, h]; var n := 2 * int(w / 26.0); var step := w / n * 1.0
				for i in range(-2, n + 2): under += "<path d='M%f %fL%f %fL%f 0L%f 0Z' fill='%s'/>" % [step * i, h, step * (i + 0.55), h, step * (i + 0.55) + h * 0.35, step * i + h * 0.35, "#c93a34" if i % 2 == 0 else "#2f62b8"]
				under += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='%s'/>" % [t * 2.0, t * 2.0, w - t * 4.0, h - t * 4.0, t * 1.6, ground]
			else: over += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='none' stroke='#%s' stroke-width='%f'/><rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='none' stroke='#%s' stroke-width='%f' stroke-opacity='0.6'/>" % [t * 1.2, t * 1.2, w - t * 2.4, h - t * 2.4, t * 1.8, trim, t * 0.55, t * 2.2, t * 2.2, w - t * 4.4, h - t * 4.4, t * 1.2, trim, t * 0.18]
			edge = maxf(h * 0.17, 16.0); r = Rect2(edge, h * 0.17, w - edge * 2.0, h - h * 0.34)
		"enamel", "plate": over += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='none' stroke='%s' stroke-width='%f'/>" % [h * 0.055, h * 0.055, w - h * 0.11, h - h * 0.11, h * 0.07, ink, h * 0.028]; edge = h * 0.15; r = Rect2(edge, edge, w - edge * 2.0, h - edge * 2.0)
		"round", "coin":
			var gold: String = "#" + String(s.get("trim", "ffdf7a")); over += "<circle cx='%f' cy='%f' r='%f' fill='none' stroke='%s' stroke-width='%f'/>" % [w * 0.5, h * 0.5, w * 0.435, gold, w * 0.045]; r = Rect2(w * 0.22, h * 0.22, w * 0.56, h * 0.56)
			if look == "coin": over += "<circle cx='%f' cy='%f' r='%f' fill='none' stroke='#b9741a' stroke-width='%f'/>" % [w * 0.5, h * 0.5, w * 0.375, w * 0.012]; r = Rect2(w * 0.2, h * 0.19, w * 0.6, h * 0.6)
			over += _icon(s.icon, r, ink, ground); return [under, over, words, high]
		"gilt": over += "<rect x='%f' y='%f' width='%f' height='%f' rx='1' fill='none' stroke='#c08a35' stroke-width='1.3'/>" % [h * 0.075, h * 0.075, w - h * 0.15, h - h * 0.15]; r = Rect2(h * 0.30, h * 0.24, w - h * 0.60, h * 0.52)
		"screen": under += "<rect x='1.4' y='1.4' width='%f' height='%f' rx='2.6' fill='#0b1c24'/>" % [w - 2.8, h - 2.8]
	if look == "dial":		# a face with five coloured fields, from the lower left to the lower right; the needle is hung on it by the game
		var m := w * 0.5; var all: Array = s.zones; var ring := func(a0: float, a1: float, r0: float, r1: float, c: String) -> String:
			var f := func(a: float, q: float) -> String: return "%.2f %.2f" % [m + sin(deg_to_rad(a)) * q, m - cos(deg_to_rad(a)) * q]
			return "<path d='M%sA%.2f %.2f 0 0 1 %sL%sA%.2f %.2f 0 0 0 %sZ' fill='%s'/>" % [f.call(a0, r1), r1, r1, f.call(a1, r1), f.call(a1, r0), r0, r0, f.call(a0, r0), c]
		for i in all.size(): under += ring.call(-120.0 + 240.0 * i / all.size(), -120.0 + 240.0 * (i + 1) / all.size(), m * 0.02, m * 0.945, "#" + String(all[i][1]))
		for i in 41: var a := -120.0 + 6.0 * i; var long := 0.925 if i % 8 == 0 else 0.10 if i % 4 == 0 else 0.06; over += ring.call(a - (0.55 if i % 8 == 0 else 0.30), a + (0.55 if i % 8 == 0 else 0.30), m * (0.945 - long), m * 0.945, ink)
		for i in all.size(): var a := deg_to_rad(-96.0 + 48.0 * i); var side := absf(sin(a)) > 0.9; var c := Vector2(m + sin(a) * m * (0.50 if side else 0.64), m - cos(a) * m * 0.67); var wide := m * (0.60 if side else 0.44); write.call(all[i][0], Rect2(c.x - wide * 0.5, c.y - m * 0.08, wide, m * 0.16), "#" + String(all[i][2]), false)
		write.call(s.title, Rect2(m * 0.50, m * 1.47, m, m * 0.15)); over += _icon(s.icon, Rect2(m * 0.80, m * 1.65, m * 0.27, m * 0.24), ink, ground).replace("translate(%.2f" % [m * 0.80 + (m * 0.27 - m * 0.24) * 0.5], "translate(%.2f" % [m - m * 0.12]); return [under, over + "".join(letters), words, high]
	if s.has("strip"):
		var q: Array = s.strip; var at := Rect2(w * 0.5 + (q[0] - q[2] * 0.5) * 100.0, h * 0.5 - (q[1] + q[3] * 0.5) * 100.0, q[2] * 100.0, q[3] * 100.0)
		if look != "screen": under += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='#0f2a36' fill-opacity='%f'/>" % [at.position.x, at.position.y, at.size.x, at.size.y, at.size.y * 0.22, 0.92 if look == "wood" else 0.55]; r.size.y = at.position.y - r.position.y - small * 0.05
	if look == "screen":
		if s.has("icon"): over += _icon(s.icon, Rect2(h * 0.10, h * 0.13, h * 0.74, h * 0.74), "#cfeee6", "#0b1c24")
		return [under, over, words, high]
	if s.has("shape"):		# an arrow: the letters keep out of the point
		r = Rect2(h * 0.30, h * 0.26, w - h * 0.95, h * 0.48); if s.shape == "left": r.position.x = h * 0.65
	if s.has("over"):		# a picture of the town over its name
		var k := r.size.x / 560.0; var up := r.size.y * 0.44 / 110.0; under += "<circle cx='%f' cy='%f' r='%f' fill='#ffcf4d'/>" % [r.position.x + r.size.x * 0.80, r.position.y + 16.0, 14.0]; over += "<g transform='translate(%f %f) scale(%f %f)'>%s</g>" % [r.position.x, r.position.y, k, up, SKYLINE.replace("{ink}", "#8fc3ea").replace("{ground}", "#144a86")]
		write.call(s.lines[0][0], Rect2(r.position.x, r.position.y + r.size.y * 0.52, r.size.x, r.size.y * 0.48)); return [under, over + letters[0], words, high]
	if s.has("stack"):		# the little picture on top, the words below
		var side: float = r.size.y * float(s.stack); over += _icon(s.icon, Rect2(r.position.x, r.position.y, r.size.x, side), ink, ground); r.position.y += side * 1.12; r.size.y -= side * 1.12
	elif s.has("icon"):
		var side := minf(r.size.y, r.size.x * 0.32); if look == "board": side = r.size.y * 0.62
		over += _icon(s.icon, Rect2(r.position.x, r.position.y + (r.size.y - side) * (0.5 if look != "board" else 0.10), side, side), ink, ground); var cut := side + small * 0.10
		if s.has("title"):
			var top := r.size.y * 0.42; write.call(s.title, Rect2(r.position.x + cut, r.position.y, r.size.x - cut, top), "#ffd673", true, 17.0); r.position.y += top + r.size.y * 0.10; r.size.y -= top + r.size.y * 0.10
		r.position.x += cut; r.size.x -= cut
	if s.has("before"):		# a word on a patch of its own
		var o := _outline(s.before); var wide: float = (o[1] as Rect2).size.x / 179.2 * r.size.y * 0.62; var patch := Rect2(r.position.x, r.position.y - r.size.y * 0.06, wide + r.size.y * 0.5, r.size.y * 1.12)
		under += "<rect x='%f' y='%f' width='%f' height='%f' rx='%f' fill='#ffc53d'/>" % [patch.position.x, patch.position.y, patch.size.x, patch.size.y, r.size.y * 0.16]; write.call(s.before, patch.grow(-r.size.y * 0.24), "#12355c"); r.position.x += patch.size.x + small * 0.14; r.size.x -= patch.size.x + small * 0.14
	if s.has("after"): var side := r.size.y * 0.86; over += _icon(s.after, Rect2(r.end.x - side, r.position.y + (r.size.y - side) * 0.5, side, side), "#ffcf4d", ground); r.size.x -= side + small * 0.16
	if s.has("small"): var low := r.size.y * 0.17; write.call(s.small, Rect2(r.position.x, r.end.y - low, r.size.x, low)); r.size.y -= low + r.size.y * 0.09
	var y := r.position.y; var sum := 0.0; for l: Array in s.lines: sum += float(l[1])
	var gap := 0.16 * r.size.y if s.lines.size() > 1 else 0.0; var room: float = r.size.y - gap * (s.lines.size() - 1)
	for l: Array in s.lines:
		var tall: float = room * float(l[1]) / maxf(sum, 1.0 if s.lines.size() == 1 else 0.0); var mid := (r.size.y - tall) * 0.5 if s.lines.size() == 1 else 0.0
		write.call(l[0], Rect2(r.position.x, y + mid, r.size.x, tall), "#a9e2ff" if look == "board" and l == s.lines[-1] else "#ffffff" if look == "board" else ("#" + String(s.trim) if look == "shop" and l == s.lines[0] and s.lines.size() > 1 and s.trim != "airmail" else ""), look == "board"); y += tall + gap
	return [under, over + "".join(letters), words, high]


## A road sign with a red edge, as everywhere: a ring that forbids, or a triangle that warns.
func _plate(s: Dictionary, w: float, h: float, ink: String, ground: String) -> Array:
	const RED := "#c4161c"; var under := ""; var over := ""; var words: Array[Rect2] = []; var high: Array[float] = []
	if s.plate == "disc":
		for q: Array in [[0.5, ground], [0.478, RED], [0.378, ground]]: under += "<circle cx='%f' cy='%f' r='%f' fill='%s'/>" % [w * 0.5, h * 0.5, w * float(q[0]), q[1]]
		if s.has("pinch"): for y: float in [0.155, 0.845]: var to := 0.115 if y < 0.5 else -0.115; over += "<path d='M%f %fH%fL%f %fZ' fill='%s'/>" % [w * 0.41, h * y, w * 0.59, w * 0.5, h * (y + to), ink]
		var f := _fit(s.lines[0][0], Rect2(w * 0.20, h * 0.29, w * 0.60, h * 0.42), ink); return [under, over + f[0], [f[1]] as Array[Rect2], [f[2]] as Array[float]]
	var path := func(d: float, r: float, fill: String) -> String:
		var p := Signs.tri(w, h, d + r); return "<path d='M%f %fL%f %fL%f %fZ' fill='%s' stroke='%s' stroke-width='%f' stroke-linejoin='round'/>" % [w * 0.5 + p[0].x, h * 0.5 - p[0].y, w * 0.5 + p[1].x, h * 0.5 - p[1].y, w * 0.5 + p[2].x, h * 0.5 - p[2].y, fill, fill, r * 2.0]
	under = "<rect x='0' y='0' width='%f' height='%f' fill='%s'/>" % [w, h, ground] + path.call(w * 0.016, w * 0.055, RED) + path.call(w * 0.108, w * 0.018, ground)
	return [under, _icon(s.icon, Rect2(w * 0.335, h * 0.485, w * 0.33, h * 0.345), ink, ground), words, high]


## A poster: fields of colour over its picture, and each line where it was put, in a hand of its own.
func _bill(s: Dictionary, w: float, h: float) -> Array:
	var under := ""; var over := ""; var words: Array[Rect2] = []; var high: Array[float] = []
	for q: Array in s.get("fields", []):
		if q[0] == "rect": under += "<rect x='%f' y='%f' width='%f' height='%f' fill='#%s'/>" % [q[1] * 100.0, q[2] * 100.0, q[3] * 100.0, q[4] * 100.0, q[5]]; continue
		var pts := PackedStringArray(); var n: int = int(q[5]) * 2; for i in n: var a := TAU * i / n; var r: float = q[3] * 100.0 * (1.0 if i % 2 == 0 else float(q[6])); pts.append("%.2f %.2f" % [q[1] * 100.0 + sin(a) * r, q[2] * 100.0 - cos(a) * r])
		under += "<path d='M%sZ' fill='#%s'/>" % ["L".join(pts), q[4]]
	for l: Array in s.text:
		var how: Dictionary = l[7] if l.size() > 7 else {}; var box := Rect2(l[1] * 100.0, l[2] * 100.0, l[3] * 100.0, l[4] * 100.0); _hand(l[6]); var f := _fit(l[0], box, "#" + String(l[5]), how.get("left", false)); var line := ""; var fill := "fill='#%s'" % l[5]
		if how.has("rim"): var c: String = how.rim[0]; line += String(f[0]).replace(fill, "fill='#%s' stroke='#%s' stroke-width='%f' stroke-linejoin='round'" % [c, c, float(how.rim[1]) * f[2] / f[3]])
		if how.has("shade"): var to: float = how.shade[1] * f[2]; line = "<g transform='translate(%f %f)'>%s</g>" % [to, to, line if line != "" else String(f[0]).replace(fill, "fill='#%s'" % how.shade[0])] + line
		line += f[0]; if how.has("turn"): var c: Vector2 = (f[1] as Rect2).get_center(); line = "<g transform='rotate(%f %f %f)'>%s</g>" % [how.turn, c.x, c.y, line]
		over += line; words.append(f[1]); high.append(f[2])
	_hand(); return [under, over, words, high]


# ---- paint ---------------------------------------------------------------------------------------------------------------
func _svg(body: String, w: float, h: float, k: float) -> Image:
	var im := Image.new(); var e := im.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 %f %f' width='%f' height='%f'>%s</svg>" % [w, h, w, h, body], k); if e != OK: push_error("not a picture: " + body.left(80))
	im.convert(Image.FORMAT_RGBA8); return im


func _paint(id: String, s: Dictionary, d: Array) -> void:
	if s.look == "paper": _print(id, s, d); return
	var w: float = s.size[0] * 100.0; var h: float = s.size[1] * 100.0; var dots: float = s.get("dots", DOTS) / 100.0; var look: String = s.look; var by := 8 if lean(id) else 4; var W := roundi(w * dots / by) * by; var H := roundi(h * dots / by) * by
	var ground := Color(String(s.get("ground", { "enamel": "144a86", "board": "0f3644", "screen": "27343a", "coin": "f0ab2c" }.get(look, "4a3626")))) if String(s.get("ground", "x")) != "" else Color("6b4d35")
	var under := _svg(d[0], w, h, dots); var over := _svg(d[1], w, h, dots); for im: Image in [under, over]: if im.get_width() != W or im.get_height() != H: im.resize(W, H, Image.INTERPOLATE_CUBIC)
	var n := FastNoiseLite.new(); n.seed = hash(id); n.frequency = 0.012; n.fractal_octaves = 4; var fine := FastNoiseLite.new(); fine.seed = hash(id) + 7; fine.frequency = 0.35; fine.noise_type = FastNoiseLite.TYPE_VALUE
	var a := under.get_data(); var b := over.get_data(); var out := PackedByteArray(); out.resize(W * H * 3); var tall := PackedFloat32Array(); tall.resize(W * H); var wood := look in ["wood", "gilt"]; var bare := String(s.get("ground", "x")) == ""
	var ks := 1024.0 / (dots * 100.0 * 0.92); var pw := planks.get_width(); var grain := planks.get_data(); var off := absi(hash(id)) % 1024; var soft := _soft(b, W, H)
	for y in H:
		for x in W:
			var i := y * W + x; var e := i * 4; var c := ground; var blotch := n.get_noise_2d(x, y); var g := 0.5
			if wood:
				g = grain[(posmod(int(y * ks) + off, pw)) * pw + posmod(int(x * ks) + off * 3, pw)] / 255.0; var light := 0.62 + g * 1.15
				if bare: c = Color(c.r * light, c.g * light, c.b * light)
				else: var worn := smoothstep(0.50, 0.72, g + blotch * 0.22); c = Color(c.r * (0.80 + g * 0.55), c.g * (0.80 + g * 0.55), c.b * (0.80 + g * 0.55)).lerp(Color(0.52 * light, 0.42 * light, 0.31 * light), worn * 0.32)
			else: var k := 1.0 + blotch * 0.07 + (0.045 - 0.09 * y / H) + fine.get_noise_2d(x, y) * 0.018; c = Color(c.r * k, c.g * k, c.b * k)
			var ua := a[e + 3] / 255.0; if ua > 0.0: var k := 1.0 + blotch * 0.05 + (g - 0.45) * 0.35 * float(wood); c = c.lerp(Color(a[e] / 255.0 * k, a[e + 1] / 255.0 * k, a[e + 2] / 255.0 * k), ua)
			var up := maxi(y - int(2.2 * dots / 3.4) - 1, 0) * W + maxi(x - 1, 0); var shade := 1.0 - soft[up] * 0.34 * (1.0 - b[e + 3] / 255.0); c = Color(c.r * shade, c.g * shade, c.b * shade)		# the letters lie on the board, and it is a little darker below them
			var oa := b[e + 3] / 255.0
			if oa > 0.0:
				var k := 1.0 + blotch * 0.05 + (g - 0.45) * 0.30 * float(wood); if wood: oa *= 1.0 - 0.42 * smoothstep(0.56, 0.76, g + blotch * 0.25)
				c = c.lerp(Color(b[e] / 255.0 * k, b[e + 1] / 255.0 * k, b[e + 2] / 255.0 * k), oa)
			var o := i * 3; out[o] = clampi(int(c.r * 255.0 + 0.5), 0, 255); out[o + 1] = clampi(int(c.g * 255.0 + 0.5), 0, 255); out[o + 2] = clampi(int(c.b * 255.0 + 0.5), 0, 255)
			tall[i] = soft[i] * (1.5 if look != "coin" else 3.2) + (g * 1.8 if wood else blotch * 0.10) - ua * (0.5 if s.has("strip") else 0.0)
	var normal := PackedByteArray(); normal.resize(W * H * 3)
	for y in H:
		for x in W:
			var l := tall[y * W + maxi(x - 1, 0)]; var r := tall[y * W + mini(x + 1, W - 1)]; var u := tall[maxi(y - 1, 0) * W + x]; var v := tall[mini(y + 1, H - 1) * W + x]; var q := Vector3(l - r, v - u, 1.0).normalized(); var o := (y * W + x) * 3
			normal[o] = int(q.x * 127.0 + 128.0); normal[o + 1] = int(q.y * 127.0 + 128.0); normal[o + 2] = int(q.z * 127.0 + 128.0)
	var one := Image.create_from_data(W, H, false, Image.FORMAT_RGB8, out); var two := Image.create_from_data(W, H, false, Image.FORMAT_RGB8, normal); if lean(id): two.shrink_x2()
	one.save_webp(OUT + id + ".webp", true, 0.95); two.save_webp(OUT + id + "_n.webp", true, 0.95)
	for f: String in [id + ".webp", id + "_n.webp"]: _how(f, f.ends_with("_n.webp"))
	_told(id, W, H, w, h, d)
func _told(id: String, W: int, H: int, w: float, h: float, d: Array) -> void:
	var side := 1e9; var low := 1e9; for q: Rect2 in d[2]: side = minf(side, minf(minf(q.position.x, w - q.end.x), minf(q.position.y, h - q.end.y)))
	for v: float in d[3]: low = minf(low, v)
	lock.lock(); told.append("%-13s %4d x %4d dots, %.2f x %.2f m, smallest letters %.1f cm, nearest to the edge %.1f cm" % [id, W, H, w / 100.0, h / 100.0, low if d[3].size() else 0.0, side if d[2].size() else 0.0]); lock.unlock()


## A poster: the picture, what is printed over it, and what became of it. It was pasted up in sheets, six across and two down, by somebody on a ladder on a windy day:
## each sheet sits a hair beside the next, has a tone of its own and an edge that casts a shadow; here and there the glue has let go, the paste has left creases, the rain its streaks,
## and in a corner the paper is torn, and one sees what hung there before. A picture fills its `spot` whatever its shape: what is too much is cut off, `from` says how much of that at the top,
## `print` how strongly it is printed (brightness, contrast, colour). Whatever is `clean` (x, y, wide, high) the weather has been kind to: a face, for example.
func _print(id: String, s: Dictionary, d: Array) -> void:
	var w: float = s.size[0] * 100.0; var h: float = s.size[1] * 100.0; var dots: float = s.get("dots", DOTS) / 100.0; var by := 8 if lean(id) else 4; var W := roundi(w * dots / by) * by; var H := roundi(h * dots / by) * by; var all := Image.create_empty(W, H, false, Image.FORMAT_RGBA8); all.fill(Color(String(s.ground)))
	if s.has("art"):
		var im := Image.load_from_file(ProjectSettings.globalize_path(ART + String(s.art))); im.convert(Image.FORMAT_RGBA8); var q: Array = s.spot; var box := Rect2i(roundi(q[0] * 100.0 * dots), roundi(q[1] * 100.0 * dots), roundi(q[2] * 100.0 * dots), roundi(q[3] * 100.0 * dots))
		var k := maxf(float(box.size.x) / im.get_width(), float(box.size.y) / im.get_height()); var cut := Vector2i(mini(im.get_width(), roundi(box.size.x / k)), mini(im.get_height(), roundi(box.size.y / k))); im = im.get_region(Rect2i(Vector2i((im.get_width() - cut.x) / 2, roundi((im.get_height() - cut.y) * float(s.get("from", 0.5)))), cut)); if s.has("print"): im.adjust_bcs(s.print[0], s.print[1], s.print[2])
		im.resize(box.size.x, box.size.y, Image.INTERPOLATE_LANCZOS)
		if s.has("melt"):		# its own ground runs into that of the board
			var far := float(s.melt) * 100.0 * dots; var pix := im.get_data()
			for y in box.size.y: for x in box.size.x: var e := minf(minf(x, box.size.x - 1 - x), minf(y, box.size.y - 1 - y)); if e < far: pix[(y * box.size.x + x) * 4 + 3] = int(255.0 * smoothstep(0.0, far, e))
			im.set_data(box.size.x, box.size.y, false, Image.FORMAT_RGBA8, pix)
		all.blend_rect(im, Rect2i(Vector2i.ZERO, box.size), box.position)
	for i in 2:
		if d[i] == "": continue
		var one := _svg(d[i], w, h, dots)
		if one.get_width() != W or one.get_height() != H: one.resize(W, H, Image.INTERPOLATE_CUBIC)
		all.blend_rect(one, Rect2i(0, 0, W, H), Vector2i.ZERO)
	var noise := func(more: int, often: float, octaves := 1, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite: var n := FastNoiseLite.new(); n.seed = hash(id) + more; n.frequency = often; n.noise_type = kind; n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE; n.fractal_octaves = octaves; return n
	var broad: FastNoiseLite = noise.call(1, 0.0022, 3); var fine: FastNoiseLite = noise.call(2, 0.45, 1, FastNoiseLite.TYPE_VALUE); var fold: FastNoiseLite = noise.call(3, 0.0050, 2); var rain: FastNoiseLite = noise.call(4, 0.030, 2); var scuff: FastNoiseLite = noise.call(5, 0.060, 3); var edge: FastNoiseLite = noise.call(6, 0.020, 3)
	const DOWN := 2; var ACROSS: int = s.get("across", 6); var sx := float(W) / ACROSS; var rows: Array[float] = [0.0, float(s.get("seam", s.size[1] * 0.5)) / s.size[1] * H, float(H)]; var r := RandomNumberGenerator.new(); r.seed = hash(id); var tone := PackedFloat32Array(); var aside: Array[Vector2i] = []
	for i in ACROSS * DOWN: tone.append(r.randf_range(-0.022, 0.018)); aside.append(Vector2i(r.randi_range(-1, 1), r.randi_range(-1, 1)))
	# where each edge runs, and how far it has come off there
	var vx := PackedFloat32Array(); var vl := PackedFloat32Array(); var hy := PackedFloat32Array(); var hl := PackedFloat32Array()
	for j in ACROSS + 1: for y in H: vx.append(j * sx + edge.get_noise_2d(y * 0.12, j * 900.0) * 7.0); vl.append(smoothstep(0.10, 0.42, edge.get_noise_2d(y * 0.22, j * 900.0 + 300.0)))
	for j in DOWN + 1: for x in W: hy.append(rows[j] + edge.get_noise_2d(x * 0.12, j * 700.0 + 5000.0) * 7.0); hl.append(smoothstep(0.10, 0.42, edge.get_noise_2d(x * 0.22, j * 700.0 + 5300.0)))
	var c: Array = s.get("clean", [0.0, 0.0, 0.0, 0.0]); var kind := Rect2(c[0], c[1], c[2], c[3]); kind = Rect2(kind.position * 100.0 * dots, kind.size * 100.0 * dots); var worn: Array = s.get("worn", []); var a := all.get_data(); var out := PackedByteArray(); out.resize(W * H * 3); var tall := PackedFloat32Array(); tall.resize(W * H); var per := 100.0 * dots; var ripped := PackedFloat32Array(); ripped.resize(W * H)
	for y in H:
		var down := float(y) / H
		for x in W:
			var j := clampi(roundi(x / sx), 0, ACROSS); var dv := x - vx[j * H + y]; var i := 0 if y < rows[1] * 0.5 else 1 if y < (rows[1] + H) * 0.5 else 2; var dh := y - hy[i * W + x]; var cx := clampi(j if dv >= 0.0 else j - 1, 0, ACROSS - 1); var cy := clampi(i if dh >= 0.0 else i - 1, 0, DOWN - 1); var which := cy * ACROSS + cx
			var e := (clampi(y + aside[which].y, 0, H - 1) * W + clampi(x + aside[which].x, 0, W - 1)) * 4; var cr := a[e] / 255.0; var cg := a[e + 1] / 255.0; var cb := a[e + 2] / 255.0
			var wide := broad.get_noise_2d(x, y); var f := fine.get_noise_2d(x, y); var up := 0.0; var pale := 0.045 + 0.05 * maxf(wide, 0.0) + 0.05 * (1.0 - down); var grey := cr * 0.35 + cg * 0.5 + cb * 0.15; var light := 1.0 + tone[which] + f * 0.018 + wide * 0.035
			cr += (0.55 + grey * 0.40 - cr) * pale; cg += (0.54 + grey * 0.40 - cg) * pale; cb += (0.51 + grey * 0.38 - cb) * pale		# the sun has had some of the ink
			var harsh := 1.0
			if kind.size.x > 0.0: harsh = smoothstep(0.0, 24.0, maxf(maxf(kind.position.x - x, x - kind.end.x), maxf(kind.position.y - y, y - kind.end.y)))
			var fl := 1.0 - absf(fold.get_noise_2d(x * 1.7 + y * 0.5, y * 0.55)) * 24.0; if fl > 0.0: var k := fl * smoothstep(-0.05, 0.35, wide) * harsh; light += k * 0.055; up += k * 0.9		# creases of the paste
			if j > 0 and j < ACROSS:		# the right one lies on the left one
				var off := vl[j * H + y]
				if dv >= 0.0: up += 0.7 + off * 3.4 * exp(-dv / 9.0); light += 0.05 * off * exp(-dv / 7.0) + (0.10 if dv < 1.6 else 0.0)
				else: light -= (0.16 + 0.30 * off) * exp(dv / (1.8 + 7.0 * off))
			if i > 0 and i < DOWN:			# and the upper one on the lower one, so that the rain runs off
				var off := hl[i * W + x]
				if dh < 0.0: up += 0.7 + off * 3.4 * exp(dh / 9.0); light += 0.04 * off * exp(dh / 7.0)
				else: light -= (0.20 + 0.34 * off) * exp(-dh / (1.8 + 8.0 * off))
			var st := rain.get_noise_2d(x, y * 0.018); if st > 0.16: light -= (st - 0.16) * 0.24 * (0.2 + 0.8 * down) * harsh
			light -= 0.16 * smoothstep(0.90, 1.0, down + wide * 0.05) + 0.10 * smoothstep(0.985, 1.0, 1.0 - down)
			var sc := scuff.get_noise_2d(x, y) + f * 0.10 + minf(wide, 0.30) * 0.55 - 0.13; if sc > 0.435: var k := smoothstep(0.435, 0.56, sc) * 0.46 * harsh; cr += (0.93 - cr) * k; cg += (0.90 - cg) * k; cb += (0.83 - cb) * k
			for q: Array in worn:
				var dx := x - float(q[0]) * per; var dy := y - float(q[1]) * per; var far := float(q[2]) * per; if absf(dx) > far * 1.5 or absf(dy) > far * 1.5: continue
				var m := 1.0 - sqrt(dx * dx + dy * dy) / far + edge.get_noise_2d(x, y) * 0.55 + f * 0.02
				if m > 0.52:		# what hung there before: something with stripes
					var strip := posmod(x + y, 170) < 85; var old := scuff.get_noise_2d(x * 1.3 + 700.0, y * 1.3) * 0.09; cr = (0.36 if strip else 0.76) + old; cg = (0.50 if strip else 0.70) + old; cb = (0.49 if strip else 0.56) + old; up = -1.6; light = 1.0 + f * 0.03 - 0.42 * smoothstep(0.66, 0.52, m); break
				elif m > 0.45: cr = 0.90; cg = 0.87; cb = 0.80; light = 1.0 + f * 0.07; up += 0.6
				elif m > 0.0: light -= 0.07 * m; up += maxf(0.0, 1.0 - absf(fold.get_noise_2d(x * 3.0, y * 3.0)) * 16.0) * m * 1.6
			var o := (y * W + x) * 3; out[o] = clampi(int(cr * light * 255.0 + 0.5), 0, 255); out[o + 1] = clampi(int(cg * light * 255.0 + 0.5), 0, 255); out[o + 2] = clampi(int(cb * light * 255.0 + 0.5), 0, 255); tall[y * W + x] = up + f * 0.05
	var normal := PackedByteArray(); normal.resize(W * H * 3)
	for y in H:
		var y0 := maxi(y - 1, 0) * W; var y1 := mini(y + 1, H - 1) * W; var yy := y * W
		for x in W:
			var p := tall[yy + maxi(x - 1, 0)] - tall[yy + mini(x + 1, W - 1)]; var q := tall[y1 + x] - tall[y0 + x]; var k := 1.0 / sqrt(p * p + q * q + 1.0); var o := (yy + x) * 3
			normal[o] = int(p * k * 127.0 + 128.0); normal[o + 1] = int(q * k * 127.0 + 128.0); normal[o + 2] = int(k * 127.0 + 128.0)
	Image.create_from_data(W, H, false, Image.FORMAT_RGB8, out).save_webp(OUT + id + ".webp", true, 0.93); var two := Image.create_from_data(W, H, false, Image.FORMAT_RGB8, normal); two.shrink_x2(); two.save_webp(OUT + id + "_n.webp", true, 0.92)
	for f: String in [id + ".webp", id + "_n.webp"]: _how(f, f.ends_with("_n.webp"))
	_told(id, W, H, w, h, d)


## The letters, a little blurred: how high they stand out of the board.
func _soft(b: PackedByteArray, W: int, H: int) -> PackedFloat32Array:
	var im := Image.create_empty(W, H, false, Image.FORMAT_L8); var m := PackedByteArray(); m.resize(W * H); for i in W * H: m[i] = b[i * 4 + 3]
	im.set_data(W, H, false, Image.FORMAT_L8, m); im.resize(maxi(W / 3, 4), maxi(H / 3, 4), Image.INTERPOLATE_LANCZOS); im.resize(W, H, Image.INTERPOLATE_CUBIC); m = im.get_data(); var out := PackedFloat32Array(); out.resize(W * H); for i in W * H: out[i] = m[i] / 255.0
	return out


# ---- words that come and go ----------------------------------------------------------------------------------------------
## All of them white on black in one picture, each with enough room round it that its small copies do not touch those of its neighbours.
func _words() -> void:
	const HIGH := 84.0; const PAD := 22.0; const WIDE := 2048.0; var x := PAD; var y := PAD; var body := ""; var where := {}
	for t: String in Signs.WORDS + Signs.PIECES:
		var icon := Signs.PIECES.has(t); var wide := HIGH
		if not icon: var b: Rect2 = _outline(t)[1]; wide = b.size.x * HIGH / 179.2
		if x + wide + PAD > WIDE: x = PAD; y += HIGH * 1.36 + PAD
		if icon: body += _icon(t, Rect2(x, y, HIGH, HIGH), "#ffffff", "#000000")
		else: body += _fit(t, Rect2(x, y, wide + 0.01, HIGH), "#ffffff", true, HIGH)[0]
		where[t] = [x, y, wide, HIGH]; x += wide + PAD * 2.0
	var high := ceilf((y + HIGH * 1.36 + PAD) / 64.0) * 64.0; var im := _svg("<rect x='0' y='0' width='%f' height='%f' fill='#000000'/>%s" % [WIDE, high, body], WIDE, high, 1.0); im.convert(Image.FORMAT_L8); im.save_png(OUT + "words.png"); _how("words.png", false, 0)
	for t: String in where: var q: Array = where[t]; where[t] = [snappedf(q[0] / WIDE, 1e-6), snappedf((q[1] - HIGH * 0.18) / high, 1e-6), snappedf(q[2] / WIDE, 1e-6), snappedf(q[3] * 1.36 / high, 1e-6), snappedf(q[2] / HIGH, 1e-4)]
	var f := FileAccess.open(OUT + "words.json", FileAccess.WRITE); f.store_string(JSON.stringify(where)); f.close(); told.append("words         %d in one picture of %d x %d" % [where.size(), im.get_width(), im.get_height()])


## How the engine is to take a picture in: packed for the graphics card in the better of its two ways, with smaller copies for the distance. Or, where room is dear, in a way that takes half of it on the disk and is unpacked for the card when it is needed.
func _how(file: String, relief: bool, packed := 2) -> void:
	var at := OUT + file + ".import"; if FileAccess.file_exists(at): return
	var small := lean(file); if small: packed = 4
	var f := FileAccess.open(at, FileAccess.WRITE); f.store_string("[remap]\n\nimporter=\"texture\"\ntype=\"CompressedTexture2D\"\n\n[deps]\n\nsource_file=\"%s\"\n\n[params]\n\ncompress/mode=%d\ncompress/high_quality=%s\ncompress/uastc_level=%d\ncompress/rdo_quality_loss=%s\ncompress/normal_map=%d\nmipmaps/generate=true\nmipmaps/limit=-1\nprocess/fix_alpha_border=false\ndetect_3d/compress_to=0\n" % [OUT + file, packed, "false" if relief or small else "true", 2 if small else 0, "1.5" if small else "0.0", 1 if relief else 2]); f.close()
