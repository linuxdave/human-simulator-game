class_name MuseNames extends RefCounted
## What the shops of New Nibbling are called. MuseTrades.ALL gives every trade one name; here are three more for each, so that of the twenty record shops in town no four neighbours have the same board.
## The number of a sign is the trade plus 64 times which of its four names it has; that number alone goes into the houses and into the corner points of the far ones. tools/paint_shops.gd paints them all.
## trade: [name, line below, letters (tools/city_dress/fonts), colours (SCHEMES)]
const MORE := {
	"cafe": [["BEAN THERE", "DONE THAT, HAD COCOA", "lobster", 2], ["THE DAILY GRIND", "COFFEE · CAKE · GOSSIP", "rye", 7], ["MUG LIFE", "BIG CUPS, SMALL TALK", "bungee", 5]],
	"bakery": [["ROLL MODELS", "BREAD WITH CHARACTER", "titan", 3], ["FLOUR POWER", "LOAVES AND PEACE", "shrikhand", 6], ["THE UPPER CRUST", "NO LOAFING ABOUT", "abril", 1]],
	"mail": [["SNAIL MAIL", "SLOW BUT SURE", "chewy", 11], ["PARCEL PALACE", "WE ONLY SHAKE THEM A LITTLE", "alfa", 2], ["STAMPEDE", "STAMPS AND LETTERS", "bungee", 17]],
	"market": [["LETTUCE EAT", "FRUIT AND VEG", "luckiest", 15], ["PEAS OF MIND", "FRUIT · VEG · CALM", "pacifico", 11], ["THE BIG PICKLE", "EVERYTHING IN A JAR", "titan", 13]],
	"toys": [["HAND-ME-DOWNS", "OLD TOYS, NEW FRIENDS", "chewy", 5], ["THE WIND-UP SHOP", "PLEASE TOUCH EVERYTHING", "rye", 9], ["THE WOBBLY DUCK", "FOR TALL CHILDREN TOO", "luckiest", 8]],
	"ice": [["BRAIN FREEZE", "WORTH IT", "bungee", 8], ["THE BIG DRIP", "LICK FASTER", "chewy", 6], ["SCOOP DREAMS", "THIRTY FLAVOURS, ONE IS PEA", "pacifico", 5]],
	"books": [["DOG EARS", "BOOKS, WELL LOVED", "abril", 14], ["THE PLOT THICKENS", "MYSTERIES IN STOCK", "limelight", 9], ["SHHH!", "THE LOUDEST LITTLE BOOKSHOP", "alfa", 12]],
	"flowers": [["LATE BLOOMERS", "OPEN FROM NOON", "pacifico", 6], ["BUDDING GENIUS", "FLOWERS THAT LISTEN", "abril", 1], ["GO ON, SNIFF", "FLOWERS", "lobster", 11]],
	"hats": [["OVER YOUR HEAD", "HATS IN TWO SIZES", "limelight", 0], ["HATSTAND & SONS", "HATS OFF, HATS ON", "rye", 10], ["KEEP A LID ON IT", "HATS FOR HOT HEADS", "shrikhand", 5]],
	"pizza": [["SLICE OF LIFE", "ROUND FOOD IN SQUARE BOXES", "luckiest", 4], ["THE LEANING TOWER", "OF PIZZA", "rye", 1], ["CHEESE PULL", "LONGER THAN YOUR ARM", "bungee", 7]],
	"music": [["SHARPS & FLATS", "NO WRONG NOTES, MOSTLY", "limelight", 12], ["THE LOUD SHOP", "SORRY, NEIGHBOURS", "bungee", 16], ["TREBLE MAKERS", "INSTRUMENTS FOR BEGINNERS", "shrikhand", 2]],
	"fish": [["SOMETHING FISHY", "IT REALLY IS JUST FISH", "titan", 8], ["THE ODD SOLE", "SINGLES WELCOME", "rye", 0], ["OFF THE HOOK", "CAUGHT THIS MORNING", "marker", 4]],
	"cheese": [["THE BIG CHEESE", "ASK FOR GERALD", "alfa", 2], ["SMELLS FINE TO US", "STRONG CHEESES", "chewy", 9], ["GRATE EXPECTATIONS", "CHEESE WITH A PAST", "abril", 13]],
	"bikes": [["TWO TIRED", "BIKES AND NAPS", "bungee", 5], ["SPOKE TOO SOON", "REPAIRS BY TOMORROW", "marker", 15], ["BALANCE!", "BIKES FOR BRAVE PEOPLE", "luckiest", 16]],
	"pets": [["WET NOSES", "EVERYTHING FOR PETS", "chewy", 10], ["SIT! STAY! SHOP!", "TREATS FOR GOOD ONES", "luckiest", 3], ["THE CAT'S PYJAMAS", "ALSO FOR DOGS", "pacifico", 9]],
	"clocks": [["HALF PAST", "ALWAYS FIVE MINUTES FAST", "limelight", 1], ["SECOND HAND", "OLD CLOCKS", "rye", 14], ["ABOUT TIME", "WATCHES AND WAITING", "abril", 4]],
	"sweets": [["BRUSH AFTERWARDS", "SWEETS", "chewy", 11], ["THE JELLY BEAN", "SWEETS BY THE SHOVEL", "titan", 9], ["STICKY FINGERS", "NOT A CRIME HERE", "shrikhand", 15]],
	"tea": [["SPILL THE TEA", "AND A BISCUIT", "pacifico", 14], ["LEAF IT TO US", "TEA, HOT OR FORGOTTEN", "abril", 11], ["KETTLE'S ON", "SIT DOWN, LOVE", "lobster", 10]],
	"shoes": [["SOLE MATES", "SOLD IN PAIRS", "shrikhand", 3], ["BEST FOOT FORWARD", "THE OTHER ONE TOO", "limelight", 0], ["BOOT CAMP", "PUDDLES WELCOME", "alfa", 13]],
	"kites": [["HOLD ON TIGHT", "KITES AND BALLOONS", "luckiest", 17], ["LOOK UP!", "KITES AND OTHER ESCAPES", "chewy", 3], ["GUST & SONS", "WIND NOT INCLUDED", "rye", 5]],
	"records": [["THE B-SIDE", "SONGS NOBODY ASKED FOR", "monoton", 9], ["ROUND & ROUND", "33 TURNS A MINUTE", "shrikhand", 10], ["THE CRACKLE", "USED RECORDS", "marker", 12]],
	"noodles": [["USE YOUR NOODLE", "SLURPING ALLOWED", "chewy", 17], ["THE LONG NOODLE", "ONE PER PERSON", "titan", 7], ["OODLES", "NOODLES, LOTS", "bungee", 3]],
	"burgers": [["THE BIG BUN", "TWO HANDS, PLEASE", "titan", 17], ["STACKED", "TALLER THAN IT LOOKS", "bungee", 5], ["WITH EVERYTHING", "BURGERS, NO QUESTIONS", "luckiest", 10]],
	"donuts": [["THE ROUND TABLE", "DOUGHNUTS FOR KNIGHTS", "rye", 9], ["THE HOLE FAMILY", "DOUGHNUTS FOR SHARING", "pacifico", 5], ["SPRINKLER SYSTEM", "EXTRA SPRINKLES", "chewy", 8]],
	"plants": [["ROOT CAUSE", "PLANTS AND POTS", "alfa", 1], ["PLEASE WATER ME", "SIGNED, THE FERN", "caveat", 13], ["THE JUNGLE ROOM", "MIND THE FERN", "luckiest", 15]],
	"tailor": [["A STITCH IN TIME", "SAVES NINE TROUSERS", "abril", 14], ["SEW WHAT?", "MENDING AND MAKING", "lobster", 6], ["BUTTON UP", "TAILORS TO THE WOBBLY", "limelight", 2]],
	"laundry": [["LOST SOCKS", "WASH · DRY · WONDER", "chewy", 9], ["THE SPIN CYCLE", "WATCH YOUR PANTS GO ROUND", "bungee", 17], ["SUDS LAW", "WASHED ON A SUNDAY", "titan", 5]],
	"pharmacy": [["BETTER SOON", "PHARMACY", "pacifico", 11], ["PLASTER CASTLE", "FOR KNEES AND ELBOWS", "alfa", 4], ["BLESS YOU", "TISSUES AND TONICS", "lobster", 5]],
	"tools": [["THE LOOSE SCREW", "HARDWARE", "rye", 7], ["HAMMER TIME", "NAILS BY THE POUND", "luckiest", 17], ["SOME ASSEMBLY", "REQUIRED", "marker", 12]],
	"bank": [["THE MONEY BIN", "DIVING BOARD UPSTAIRS", "abril", 1], ["COPPER & PENNY", "BANKERS, MOSTLY AWAKE", "limelight", 2], ["SAVE THE DAY", "AND SOME FOR TOMORROW", "alfa", 0]],
	"hotel": [["THE BOUNCY BED", "PILLOW FIGHTS AT NINE", "limelight", 14], ["DO NOT DISTURB", "HOTEL. SHHH", "abril", 12], ["THE LONG NAP", "BREAKFAST TILL FOUR", "lobster", 0]],
	"cinema": [["THE BIG PICTURE", "SMALL POPCORN: LARGE", "limelight", 7], ["THE FLICKER", "TALL PEOPLE AT THE BACK", "monoton", 9], ["POPCORN PALACE", "ALSO FILMS", "bungee", 17]],
	"gallery": [["WET PAINT", "DO NOT LEAN ON THE ART", "marker", 12], ["THE CROOKED FRAME", "TILT YOUR HEAD", "abril", 3], ["MY KID DID THAT", "AND THAT ONE TOO", "caveat", 5]],
	"comics": [["TO BE CONTINUED", "NEXT ISSUE SOON", "luckiest", 16], ["THE SPLASH PAGE", "CAPES ON THE LEFT", "bungee", 5], ["ZAP!", "COMICS", "luckiest", 9]],
	"robots": [["BEEP BEEP", "ROBOTS · BOLTS · BATTERIES", "bungee", 7], ["TIN FRIENDS", "THEY HARDLY EVER REBEL", "rye", 5], ["THE OFF SWITCH", "ROBOT REPAIRS", "alfa", 17]],
	"rocket": [["COUNTDOWN", "THREE, TWO, SHOP", "bungee", 12], ["ONE SMALL STEP", "MIND IT", "limelight", 9], ["BEHIND THE MOON", "TORCHES IN AISLE TWO", "monoton", 0]],
	"dino": [["OLD BONES", "65 MILLION YEARS NEW", "rye", 3], ["DIG IT", "FOSSILS AND SHOVELS", "luckiest", 10], ["THE LAST EGG", "STILL WARM", "titan", 11]],
	"magic": [["NOW YOU SEE US", "OPEN, PROBABLY", "limelight", 12], ["THE WHITE RABBIT", "HATS SOLD SEPARATELY", "lobster", 2], ["ABRACADABRA", "MIND THE TRAPDOOR", "shrikhand", 9]],
	"costume": [["WHO ARE YOU?", "COSTUMES TO HIRE", "limelight", 5], ["THE FALSE NOSE", "DISGUISES", "chewy", 3], ["DRESS UP", "BE A PIRATE BY TEATIME", "shrikhand", 9]],
	"camera": [["BLINK", "TRY AGAIN", "bungee", 12], ["HOLD STILL", "PORTRAITS OF WRIGGLERS", "limelight", 14], ["THE RED EYE", "CAMERAS", "abril", 17]],
	"lamps": [["LIGHT HEARTED", "LAMPS", "monoton", 1], ["WATTS UP", "BULBS AND SHADES", "bungee", 3], ["THE NIGHT LIGHT", "NOTHING UNDER THE BED", "pacifico", 9]],
	"sofa": [["THE BIG SIT", "CHAIRS FOR ALL BEHINDS", "titan", 10], ["FIVE MORE MINUTES", "BEDS AND SOFAS", "pacifico", 8], ["PUT YOUR FEET UP", "NOT ON THE WHITE ONE", "lobster", 2]],
	"antique": [["OLDER THAN GRANDMA", "ANTIQUES", "rye", 2], ["THE DUSTY OWL", "THINGS WITH STORIES", "abril", 13], ["GOOD AS OLD", "CRACKS INCLUDED", "elite", 4]],
	"choc": [["COCOA LOCO", "CHOCOLATES", "shrikhand", 6], ["THE LAST ONE", "NOBODY SAW YOU", "lobster", 2], ["MELTDOWN", "KEEP OUT OF THE SUN", "chewy", 14]],
	"juice": [["ORANGE YOU GLAD", "JUICE", "pacifico", 10], ["WITH BITS", "ALSO WITHOUT", "titan", 15], ["THE BIG SQUEEZE", "FRUIT, DEFEATED", "luckiest", 5]],
	"tacos": [["LET'S TACO BOUT IT", "HOT AND CRUNCHY", "chewy", 3], ["THE CRUNCH", "NAPKINS ARE FREE", "bungee", 10], ["FALLING APART", "TACOS", "marker", 17]],
	"sushi": [["ROLL CALL", "SUSHI", "alfa", 12], ["WASABI CAREFUL", "THE GREEN BIT IS NOT AVOCADO", "marker", 15], ["THE SLOW BELT", "IT COMES ROUND AGAIN", "titan", 4]],
	"travel": [["ELSEWHERE", "TICKETS TO", "abril", 5], ["ARE WE THERE YET?", "HOLIDAYS", "chewy", 3], ["BON VOYAGE", "BRING A JUMPER", "lobster", 0]],
	"sails": [["WIND & WET", "SAILS AND OILSKINS", "rye", 3], ["KNOT NOW", "ROPE AND TACKLE", "alfa", 4], ["AHOY", "EVERYTHING BUT THE SEA", "bungee", 17]],
	"boats": [["FLOATS", "MOST OF THE TIME", "luckiest", 8], ["THE DRY DOCK", "NO LEAKS SINCE TUESDAY", "rye", 2], ["ROW ROW ROW", "BOATS TO HIRE", "pacifico", 11]],
	"bait": [["GOT AWAY", "BAIT AND TALL TALES", "marker", 1], ["WORMS!", "FRESH ONES", "chewy", 10], ["GONE FISHING", "BACK LATER. PERHAPS", "rye", 8]],
	"school": [["THE BLUNT PENCIL", "SCHOOL THINGS", "marker", 16], ["INKREDIBLE", "PENS AND BLOTS", "lobster", 0], ["THE DOG ATE IT", "HOMEWORK SUPPLIES", "chewy", 11]],
	"glasses": [["FOUR EYES", "BETTER THAN TWO", "bungee", 6], ["SPECTACULAR", "GLASSES", "limelight", 9], ["OH, IT'S YOU", "GLASSES FOR EVERYBODY", "pacifico", 5]],
	"games": [["ONE MORE GO", "ARCADE", "bungee", 5], ["INSERT COIN", "AND ANOTHER", "monoton", 16], ["GAME ON", "BEDTIME NEVER", "luckiest", 15]],
	"skate": [["OUCH", "KNEE PADS SOLD HERE", "marker", 17], ["WHEELIE GOOD", "BOARDS AND SKATES", "shrikhand", 5], ["DROP IN", "ANY TIME", "bungee", 10]],
	"barber": [["HAIR TODAY", "GONE TOMORROW", "limelight", 0], ["OFF THE TOP", "OOPS", "alfa", 5], ["THE BALD TRUTH", "HAIRCUTS", "rye", 12]],
	"jewels": [["BLING", "SHINY THINGS FOR MAGPIES", "monoton", 14], ["RING RING", "RINGS", "lobster", 0], ["THE MAGPIE", "WE DID NOT STEAL IT", "abril", 7]],
	"soup": [["SOUPER", "SOUP", "luckiest", 17], ["THE BIG SPOON", "TWO SIZES OF BOWL", "titan", 11], ["NO FLIES", "SOUP", "alfa", 3]],
	"honey": [["BEE HAPPY", "HONEY AND CANDLES", "chewy", 7], ["THE BUZZ", "STRAIGHT FROM THE HIVE", "bungee", 3], ["HONEY, I'M HOME", "JARS AND COMBS", "pacifico", 13]],
	"wool": [["KNIT WIT", "WOOL AND PATTERNS", "chewy", 5], ["THE YARN BARN", "LONG STORIES, LONG SCARVES", "rye", 2], ["BAA BAA", "YES SIR, THREE BAGS", "titan", 0]],
	"theatre": [["BREAK A LEG", "NOT YOURS, THEIRS", "limelight", 0], ["THE TRAPDOOR", "TRAGEDIES WITH SNACKS", "abril", 9], ["ENCORE!", "ONCE MORE, LOUDER", "limelight", 17]],
	"museum": [["MUSEUM OF LOST THINGS", "IF YOURS, PLEASE TELL US", "elite", 0], ["MUSEUM OF SOCKS", "THE LEFT WING", "abril", 14], ["MUSEUM OF NAPS", "QUIET, PLEASE", "limelight", 1]],
	"depot": [["BITS & BOBS", "BOTH IN STOCK", "rye", 13], ["THE BACK ROOM", "WE HAVE ONE LEFT", "elite", 7], ["STUFF & CO.", "GOODS, MOSTLY GOOD", "alfa", 10]],
	"ropes": [["THE LOOSE END", "ROPE AND TWINE", "rye", 0], ["TIED UP", "BACK AT THREE", "marker", 3], ["HEAVE HO", "TIMBER AND ROPE", "alfa", 5]],
}
## board, letters, edge, woodwork of the front, awning
const SCHEMES := [
	["1b2a4a", "f6e7c1", "d9a441", "1d2c4c", "c23b33"], ["17402f", "f6e7c1", "d9a441", "1a4433", "8a2f2a"], ["5e1a1f", "f7dfb0", "e0a94a", "561a1e", "2f5d50"], ["e2a52b", "2a1c12", "8a4a16", "7a4a1c", "24485a"],
	["f7efdc", "b3272b", "2a2a2e", "9c2a2a", "b3272b"], ["1f7f7c", "ffffff", "ffd34e", "1c6b69", "ffb02e"], ["f3b9c6", "5a2434", "ffffff", "d88aa0", "7fc1c9"], ["26272b", "ff9a3c", "f2efe6", "2a2b30", "e06a2a"],
	["a9d8ea", "173a5e", "ffffff", "3f7fa5", "f0c23c"], ["4a2a6a", "ffe07a", "ff8fb8", "43265f", "d2507a"], ["b5522c", "fdf0d5", "2f2a26", "8a3f22", "2f6b66"], ["cfe6cf", "1f5a3c", "e0653a", "2f6b4a", "e0653a"],
	["f4f2ec", "1e1e22", "d33a2c", "26262b", "d33a2c"], ["5d6b34", "fbf2d2", "f0b93a", "4b572b", "c2542e"], ["4b1f3a", "ffcfa3", "e58a4e", "461d36", "2f7d78"], ["c6e04a", "1e2a1a", "e0452f", "2c3a26", "e0452f"],
	["1f4fa8", "ffffff", "f04a3a", "1d4792", "f2f0e8"], ["c62f2a", "ffffff", "ffd23f", "a32824", "f2c230"],
]
enum { BOARD, INK, EDGE, WOOD, CLOTH }


static func trade(sign_: int) -> int: return sign_ % 64
static func which(sign_: int) -> int: return sign_ / 64
static func number(trade_: int, which_: int) -> int: return trade_ + 64 * which_
## Which name a shop gets when it is its turn. Otto's friends have the names of theirs to themselves, so that whoever has read a board looks for one shop and finds one: anybody else who would be called so takes one of the other three.
static func in_turn(trade_: int, turn: int) -> int: var w := turn % 4; return number(trade_, w) if title(number(trade_, w)) not in FriendRoster.all().values().map(func(q: Dictionary) -> String: return q.shop) else number(trade_, (w + 1 + turn / 4 % 3) % 4)
## The colours of a front: those of its trade, or those of its other name.
static func wood(sign_: int) -> Color: var t: Array = MuseTrades.ALL[trade(sign_)]; return Color(String(t[MuseTrades.WOOD])) if which(sign_) == 0 else Color(String(SCHEMES[MORE[t[MuseTrades.ID]][which(sign_) - 1][3]][WOOD]))
static func cloth(sign_: int) -> Color: var t: Array = MuseTrades.ALL[trade(sign_)]; return Color(String(t[MuseTrades.CLOTH])) if which(sign_) == 0 else Color(String(SCHEMES[MORE[t[MuseTrades.ID]][which(sign_) - 1][3]][CLOTH]))
## What stands on the board.
static func title(sign_: int) -> String: var t: Array = MuseTrades.ALL[trade(sign_)]; return t[MuseTrades.NAME] if which(sign_) == 0 else MORE[t[MuseTrades.ID]][which(sign_) - 1][0]
