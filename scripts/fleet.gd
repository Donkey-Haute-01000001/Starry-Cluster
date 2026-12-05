extends RefCounted
## Ships you own and what's fitted to them (docs/design/shipyard-outfitter.md).
## State lives on Career (`fleet`, `flagship`), so it saves with the career;
## this is the logic. A ship: {"uid", "hull", "name", "fit": [outfit ids],
## "at": "" (with you) or a station id (parked), "liened": bool}.
## The flight scene flies Data.hulls[def_id(ship)]: the hull with its fit
## applied, registered under "own_<uid>".


## The stock fit a hull is sold with: its mounts' weapons, then its launchers.
static func stock_fit(hull_id: String) -> Array:
	var h: Dictionary = Data.hulls[hull_id]
	var out := []
	for m in h.get("mounts", []):
		var o := outfit_for_weapon(m["weapon"])
		if o != "":
			out.append(o)
	for w in h.get("secondaries", []):
		var o := outfit_for_weapon(w)
		if o != "":
			out.append(o)
	return out


static func outfit_for_weapon(w: String) -> String:
	for id in Data.outfits:
		if Data.outfits[id].get("weapon", "") == w:
			return id
	return ""


## Mount slots on a hull: how many gun and turret mounts.
static func mounts(hull_id: String) -> Dictionary:
	var out := {"gun": 0, "turret": 0}
	for m in Data.hulls[hull_id].get("mounts", []):
		var k: String = Data.weapons[m["weapon"]]["kind"]
		if out.has(k):
			out[k] += 1
	return out


## What a weapon outfit needs: "gun", "turret" or "secondary" (no mount).
static func slot_of(outfit_id: String) -> String:
	var w := str(Data.outfits[outfit_id].get("weapon", ""))
	return "" if w == "" else str(Data.weapons[w]["kind"])


## Space used: {"outfit", "weapon", "engine", "gun", "turret"}.
static func used(hull_id: String, fit: Array) -> Dictionary:
	var u := {"outfit": 0, "weapon": 0, "engine": 0, "gun": 0, "turret": 0}
	for o in fit:
		var d: Dictionary = Data.outfits[o]
		u["outfit"] += int(d["space"])
		if d["cat"] == "weapon":
			u["weapon"] += int(d["space"])
		elif d["cat"] == "engine":
			u["engine"] += int(d["space"])
		var sl := slot_of(o)
		if u.has(sl):
			u[sl] += 1
	return u


## Why an outfit won't fit, or "" if it does.
static func why_not(hull_id: String, fit: Array, outfit_id: String) -> String:
	var h: Dictionary = Data.hulls[hull_id]
	var sp: Array = h.get("space", [0, 0, 0])
	var u := used(hull_id, fit + [outfit_id])
	var mt := mounts(hull_id)
	if u["outfit"] > int(sp[0]):
		return "NO OUTFIT SPACE"
	if u["weapon"] > int(sp[1]):
		return "NO WEAPON SPACE"
	if u["engine"] > int(sp[2]):
		return "NO ENGINE SPACE"
	var sl := slot_of(outfit_id)
	if sl == "gun" and u["gun"] > int(mt["gun"]):
		return "NO GUN MOUNT" if int(mt["gun"]) > 0 else "NO GUN MOUNTS ON THIS HULL"
	if sl == "turret" and u["turret"] > int(mt["turret"]):
		return "NO TURRET MOUNT FREE"
	return ""


static func fits(hull_id: String, fit: Array) -> bool:
	var probe := []
	for o in fit:
		if why_not(hull_id, probe, o) != "":
			return false
		probe.append(o)
	return true


## The hull with its fit applied: what flies.
static func build_def(hull_id: String, fit: Array) -> Dictionary:
	var d: Dictionary = Data.hulls[hull_id].duplicate(true)
	var thrust := 1.0
	var slots := {"gun": [], "turret": []}
	for m in d.get("mounts", []):
		var k: String = Data.weapons[m["weapon"]]["kind"]
		if slots.has(k):
			slots[k].append(m["pos"])
	var mts := []
	var secs := []
	for o in fit:
		var od: Dictionary = Data.outfits[o]
		thrust += float(od.get("thrust", 0.0))
		d["shields"] = float(d["shields"]) + float(od.get("shields", 0.0))
		d["hull"] = float(d["hull"]) + float(od.get("hull", 0.0))
		d["cargo"] = int(d.get("cargo", 0)) + int(od.get("cargo", 0))
		d["bunks"] = int(d.get("bunks", 0)) + int(od.get("bunks", 0))
		d["hidden"] = int(d.get("hidden", 0)) + int(od.get("hidden", 0))
		if od.get("scanner", false):
			d["scanner"] = true
		var sl := slot_of(o)
		if sl == "secondary":
			secs.append(od["weapon"])
		elif slots.has(sl) and not slots[sl].is_empty():
			mts.append({"pos": slots[sl].pop_front(), "weapon": od["weapon"]})
	d["accel"] = float(d["accel"]) * maxf(0.4, thrust)
	d["mounts"] = mts
	d["secondaries"] = secs
	return d


## The numbers the yard shows, from a built def.
static func stats(d: Dictionary) -> Dictionary:
	return {"hull": int(d["hull"]), "shields": int(d["shields"]), "thrust": int(d["accel"]),
		"speed": int(d["max_speed"]), "cargo": int(d.get("cargo", 0)), "bunks": int(d.get("bunks", 0)),
		"crew": int(d.get("crew", 1))}


static func ship_def(ship: Dictionary) -> Dictionary:
	return build_def(ship["hull"], ship["fit"])


## Register a ship's built def so Ship.setup can fly it.
static func def_id(ship: Dictionary) -> String:
	var id := "own_%d" % int(ship["uid"])
	Data.hulls[id] = ship_def(ship)
	return id


## A fresh fleet: the Charter rig, stock fit, on the lien.
static func new_fleet(rig_name: String) -> Array:
	var name := rig_name if rig_name != "" else "Charter Rig"
	return [{"uid": 1, "hull": "light_freighter", "name": name, "fit": stock_fit("light_freighter"), "at": "", "liened": true}]


## Value back on a sale: full if bought since you docked, else RESALE.
static func value_of(price: int, fresh: bool) -> int:
	return price if fresh else int(price * Data.RESALE)


## What a yard sells: hull ids and outfit ids in list order.
static func yard_hulls(station_id: String) -> Array:
	var y: Dictionary = Data.stations[station_id].get("yard", {})
	var makers: Array = y.get("ships", [])
	return Data.YARD_HULLS.filter(func(h): return makers.has(Data.hulls[h].get("maker", "")))


static func yard_outfits(station_id: String) -> Array:
	var y: Dictionary = Data.stations[station_id].get("yard", {})
	var makers: Array = y.get("outfits", [])
	var items: Array = y.get("items", [])
	var out := []
	for cat in Data.OUTFIT_CATS:
		for id in Data.outfits:
			var o: Dictionary = Data.outfits[id]
			if o["cat"] == cat and (makers.has(o["maker"]) or items.has(id)):
				out.append(id)
	return out
