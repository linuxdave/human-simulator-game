extends RefCounted
## Where the tests of the camera and of the light run about in the city: along the pavement that its people walk on, there where the most awnings hang.
## Of each: the way round which block (MuseCrowd.ways), and how many metres along it one begins. Another plan of the city needs other numbers.
const WALKS := { "harbour": [2, 234.0], "market": [24, 14.0], "university": [1, 91.0], "umbrellas": [19, 173.0], "arts": [22, 48.0] }


static func way(called: String) -> Array[Vector3]:
	var w := MuseCrowd.ways[WALKS[called][0]]; var out: Array[Vector3] = []; for i in int(w.long / 4.0): var p := w.at(WALKS[called][1] + i * 4.0); out.append(Vector3(p.x, 0, p.z))
	return out
