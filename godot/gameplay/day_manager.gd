extends RefCounted
## Manual two-phase calendar. Only the Nighttime -> Daytime commit ages plants.
enum Phase { DAYTIME, NIGHTTIME }
var day: int = 1
var phase: Phase = Phase.DAYTIME
var busy: bool = false
var committed: bool = false
var entering_night: bool = false

func is_night() -> bool:
	return phase == Phase.NIGHTTIME

func begin_night() -> bool:
	if busy or is_night(): return false
	busy = true
	committed = false
	entering_night = true
	return true

func commit_night() -> bool:
	if not busy or committed or not entering_night: return false
	committed = true
	phase = Phase.NIGHTTIME
	return true

func begin() -> bool:
	if busy or not is_night(): return false
	busy = true
	committed = false
	entering_night = false
	return true

func commit(plants, care) -> bool:
	if not busy or committed or entering_night or not is_night(): return false
	committed = true
	for plant in plants.plants.values():
		care.update_day(plant, plants.light_for(plant), day)
	day += 1
	phase = Phase.DAYTIME
	return true

func finish() -> void:
	if committed:
		busy = false
