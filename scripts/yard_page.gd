extends RefCounted
## SHIPS and FIT, two tabs on the station page where there's a yard
## (docs/design/shipyard-outfitter.md). Drawn on the station page's canvas,
## using its items, picks and buttons, so keys and mouse work the same.
## Left: a list. Right: what's picked, current against new, and its verbs.
## Every stat reads current then new: green better, red worse. No verdicts.

const Fleet = preload("res://scripts/fleet.gd")
const Neon = preload("res://scripts/neon.gd")

const WHITE := Color(0.9, 0.9, 0.94)
const DIM := Color(0.47, 0.49, 0.56)
const OFF := Color(0.3, 0.31, 0.37)
const BODY := Color(0.63, 0.65, 0.71)
const RED := Color(1.0, 0.3, 0.33)
const ROW := 24
const SEC := 18

var ui: Control
var fit_uid := -1      ## the ship on the FIT tab
var msg := ["", 9.0]   ## [why it didn't work, age]
var _edit: LineEdit    ## RENAME: typing the ship's new name in place


func _init(p_ui: Control) -> void:
	ui = p_ui


static func has_ships(sid: String) -> bool:
	return not Fleet.yard_hulls(sid).is_empty()


static func has_fit(sid: String) -> bool:
	return not Fleet.yard_outfits(sid).is_empty()


const SIZE_OF := {"RIG": 1, "GUNBOAT": 1, "FREIGHTER": 2, "FRIGATE": 2, "BULK FREIGHTER": 3, "DESTROYER": 3, "SUPERFREIGHTER": 4, "CRUISER": 4}


func _maker_col(m: String) -> Color:
	if m == "black":
		return Color(0.86, 0.8, 0.68)   # bone: red stays "can't"
	var k: String = Data.MAKERS.get(m, ["", ""])[0]
	return WHITE if k == "" else Neon.color(k)


## Ships you can fit here: with you, or parked at this station.
func fit_ships() -> Array:
	return Career.fleet.filter(func(sh): return sh["at"] == "" or sh["at"] == ui.station_id)


func fit_ship() -> Dictionary:
	var sh := Career.ship_by_uid(fit_uid)
	if sh.is_empty() or not fit_ships().has(sh):
		sh = Career.flag_ship()
		fit_uid = int(sh["uid"])
	return sh


func cycle_ship(d: int) -> void:
	var list := fit_ships()
	if list.size() < 2:
		return
	var i := list.find(fit_ship())
	fit_uid = int(list[posmod(i + d, list.size())]["uid"])
	Sfx.play("tick", -10.0, 1.2)


func warn(why: String) -> void:
	msg = [why, 0.0]
	if why != "":
		Sfx.play("tick", -6.0, 0.7)


# --- Items: the list on the left -------------------------------------------------

func items(x0: float, rx: float, top: float) -> Array:
	var out := []
	var lw := _list_w(x0, rx)
	var y := top
	if ui._tab == "ships":
		y += 30.0
		for sh in Career.fleet:
			out.append({"kind": "ship", "uid": int(sh["uid"]), "rect": Rect2(x0 - 14, y - 24, lw + 14, 32)})
			y += 32.0
		y += 52.0
		for h in Fleet.yard_hulls(ui.station_id):
			out.append({"kind": "hull", "hull": h, "rect": Rect2(x0 - 14, y - 24, lw + 14, 32)})
			y += 32.0
	elif ui._tab == "fit":
		# Left: what's in storage here but not sold here, then the yard's stock
		# by category. Rows tighten if the list would run off the page.
		var rows := []
		for o in shop_list():
			var c: String = "stored" if not Fleet.yard_outfits(ui.station_id).has(o) else Data.outfits[o]["cat"]
			rows.append([o, c])
		var heads := 0
		var cat0 := ""
		for r in rows:
			if r[1] != cat0:
				cat0 = r[1]
				heads += 1
		var room := ui.size.y - 110.0 - top
		var rh := clampf((room - heads * 40.0) / maxf(1.0, rows.size()), 22.0, 29.0)
		var cat := ""
		for r in rows:
			if r[1] != cat:
				cat = r[1]
				y += 30.0 if out.is_empty() else 40.0
			out.append({"kind": "shop", "outfit": r[0], "cat": r[1], "rect": Rect2(x0 - 14, y - rh + 7, lw + 14, rh)})
			y += rh
		# What's fitted: chips on the right, two to a line.
		var sh := fit_ship()
		var fx := _detail_x(x0, rx)
		var fw := (rx - 20.0 - fx) / 2.0
		var fy := top + 254.0
		var counts := {}
		for k in sh["fit"].size():
			var o: String = sh["fit"][k]
			counts[o] = int(counts.get(o, 0)) + 1
			out.append({"kind": "fitted", "outfit": o, "nth": counts[o], "rect": Rect2(fx + (k % 2) * fw - 6, fy + int(k / 2) * 28.0 - 21, fw - 8, 27)})
	return out


## The FIT list: stored-here-but-not-sold-here first, then the yard's stock.
func shop_list() -> Array:
	var sold := Fleet.yard_outfits(ui.station_id)
	var out := []
	for cat in Data.OUTFIT_CATS:
		for o in Data.outfits:
			if Data.outfits[o]["cat"] == cat and not sold.has(o) and Career.stored(ui.station_id, o) > 0:
				out.append(o)
	return out + sold


func _list_w(x0: float, rx: float) -> float:
	return roundf((rx - x0) * 0.42)


func _detail_x(x0: float, rx: float) -> float:
	return x0 + _list_w(x0, rx) + 44.0


func same(a: Dictionary, b: Dictionary) -> bool:
	match a["kind"]:
		"ship": return a["uid"] == b.get("uid", -1)
		"hull": return a["hull"] == b.get("hull", "")
		"shop", "fitted": return a["outfit"] == b.get("outfit", "") and a.get("nth", 0) == b.get("nth", 0)
	return false


## Enter on a picked row: the main verb.
func act(it: Dictionary) -> void:
	match it["kind"]:
		"ship":
			var sh := Career.ship_by_uid(it["uid"])
			if sh != Career.flag_ship():
				_fly(sh)
		"hull":
			_buy(it["hull"])
		"shop":
			if Career.stored(ui.station_id, it["outfit"]) > 0:
				_fit_stored(it["outfit"])
			else:
				_install(it["outfit"])
		"fitted":
			_store(it["outfit"])


func _buy(h: String) -> void:
	if Career.credits < int(Data.hulls[h]["price"]):
		warn("SHORT OF CREDITS")
		return
	if Career.buy_ship(ui.station_id, h):
		Sfx.play("stamp", -6.0)
		warn("")


func _fly(sh: Dictionary) -> void:
	Career.set_flagship(int(sh["uid"]), ui.station_id)
	fit_uid = int(sh["uid"])
	Sfx.play("stamp", -8.0)


## RENAME: a line in place of the title. Enter keeps it, Esc drops it.
func _rename(sh: Dictionary) -> void:
	if is_instance_valid(_edit):
		return
	_edit = LineEdit.new()
	_edit.text = str(sh["name"])
	_edit.max_length = 40
	_edit.flat = true
	_edit.caret_blink = true
	_edit.add_theme_font_override("font", Data.font_talk)
	_edit.add_theme_font_size_override("font_size", 30)
	_edit.add_theme_color_override("font_color", UIStyle.GOLD)
	_edit.add_theme_color_override("caret_color", UIStyle.GOLD)
	_edit.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_edit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	var uid := int(sh["uid"])
	_edit.text_submitted.connect(func(t):
		Career.rename_ship(uid, t)
		Sfx.play("stamp", -10.0)
		end_rename())
	_edit.gui_input.connect(func(e):
		if e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
			_edit.accept_event()
			end_rename())
	ui.add_child(_edit)
	_edit.grab_focus()
	_edit.select_all()


func end_rename() -> void:
	if is_instance_valid(_edit):
		_edit.queue_free()
	_edit = null
	ui._refresh()


func editing() -> bool:
	return is_instance_valid(_edit)


func _install(o: String) -> void:
	var why := Career.install(int(fit_ship()["uid"]), o, ui.station_id)
	warn(why)
	if why == "":
		Sfx.play("stamp", -10.0)


func _remove(o: String) -> void:
	var why := Career.uninstall(int(fit_ship()["uid"]), o, ui.station_id, true)
	warn(why)


## Into this yard's storage, to fit on another of your ships (tree-audit.md).
func _store(o: String) -> void:
	var why := Career.uninstall(int(fit_ship()["uid"]), o, ui.station_id, false)
	warn(why)
	if why == "":
		Sfx.play("tick", -8.0, 0.9)


func _fit_stored(o: String) -> void:
	var why := Career.install_stored(int(fit_ship()["uid"]), o, ui.station_id)
	warn(why)
	if why == "":
		Sfx.play("stamp", -10.0)


# --- Drawing ---------------------------------------------------------------------

func draw(x0: float, rx: float, top: float, sel: Dictionary) -> void:
	msg[1] += ui.get_process_delta_time()
	if ui._tab == "ships":
		_draw_ships(x0, rx, top, sel)
	else:
		_draw_fit(x0, rx, top, sel)
	if msg[0] != "" and msg[1] < 2.5:
		var ma := clampf(2.5 - msg[1], 0.0, 1.0)
		ui._t(Vector2(_detail_x(x0, rx), ui.size.y - 84.0), msg[0], 22, Color(RED, ma))


func _row(it: Dictionary, on: bool, a: float) -> void:
	var r: Rect2 = it["rect"]
	if on:
		ui.draw_rect(r, Color(UIStyle.GOLD, 0.07 * a))
		ui.draw_rect(Rect2(r.position, Vector2(3, r.size.y)), Color(UIStyle.GOLD, 0.9 * a))


func _draw_ships(x0: float, rx: float, top: float, sel: Dictionary) -> void:
	var a: float = ui._flick(2)
	var lw := _list_w(x0, rx)
	ui._tracked(Vector2(x0, top), "YOUR FLEET", SEC, Color(DIM, a), 7.0)
	var sale_y := -1.0
	var flag: Dictionary = Career.flag_ship()
	for i in ui._items.size():
		var it: Dictionary = ui._items[i]
		var on: bool = ui._items[i] == sel
		var r: Rect2 = it["rect"]
		var y := r.position.y + 24.0
		if it["kind"] == "ship":
			_row(it, on, a)
			var sh := Career.ship_by_uid(it["uid"])
			var where := "FLYING" if sh == flag else ("WITH YOU" if sh["at"] == "" else "PARKED")
			var wc: Color = UIStyle.CYAN if sh == flag else (WHITE if sh["at"] == "" else Neon.color("places"))
			var ww: float = ui._t(Vector2(x0 + lw - 6, y), where, 20, Color(wc, a * 0.9), false, true)
			ui._t(Vector2(x0, y), UIStyle.fit(Data.font_talk, str(sh["name"]).to_upper(), ROW, lw - ww - 24.0), ROW, Color(UIStyle.GOLD if on else WHITE, a), on)
		elif it["kind"] == "hull":
			if sale_y < 0.0:
				sale_y = r.position.y - 20.0
				ui._tracked(Vector2(x0, sale_y), "FOR SALE", SEC, Color(DIM, a), 7.0)
			_row(it, on, a)
			var h: Dictionary = Data.hulls[it["hull"]]
			var pw: float = ui._t(Vector2(x0 + lw - 6, y), Career.fmt(int(h["price"])), ROW, Color(UIStyle.GREEN if Career.credits >= int(h["price"]) else RED, a), false, true)
			ui._t(Vector2(x0, y), UIStyle.fit(Data.font_talk, str(h["name"]).to_upper(), ROW, lw - pw - 24.0), ROW, Color(UIStyle.GOLD if on else WHITE, a), on)
	# Right: the picked ship.
	if sel.is_empty() or not sel["kind"] in ["ship", "hull"]:
		return
	var dx := _detail_x(x0, rx)
	var dw := rx - 20.0 - dx
	var hull_id: String
	var new_def: Dictionary
	var sh := {}
	if sel["kind"] == "ship":
		sh = Career.ship_by_uid(sel["uid"])
		hull_id = sh["hull"]
		new_def = Fleet.ship_def(sh)
	else:
		hull_id = sel["hull"]
		new_def = Fleet.build_def(hull_id, Fleet.stock_fit(hull_id))
	var h: Dictionary = Data.hulls[hull_id]
	var b: float = ui._flick(4)
	# The ship, nose up, on a faint pad.
	var c := Vector2(dx + dw * 0.5, top + 92.0)
	ui.draw_circle(c, 78.0, Color(1, 1, 1, 0.025 * b))
	ui.draw_arc(c, 78.0, 0, TAU, 48, Color(1, 1, 1, 0.08 * b), 1.0)
	ui.draw_set_transform(c, -PI * 0.5, Vector2.ONE)
	Art.draw_fit(ui, "ships/%s.png" % h.get("sprite", ""), 130.0, Color(1, 1, 1, b))
	ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var ny := top + 214.0
	var title := str(sh["name"]) if not sh.is_empty() else str(h["name"])
	if is_instance_valid(_edit):
		_edit.position = Vector2(dx - 4, ny - 30)
		_edit.size = Vector2(dw, 40)
		ui.draw_line(Vector2(dx, ny + 8), Vector2(dx + dw, ny + 8), Color(UIStyle.GOLD, 0.8 * b), 2.0)
	else:
		ui._t(Vector2(dx, ny), UIStyle.fit(Data.font_talk, title.to_upper(), 30, dw), 30, Color(WHITE, b), true)
	var mk: String = h.get("maker", "common")
	# Maker and class always lit, so who built it and how big it is read at a glance.
	var model := str(h["name"]).to_upper() + "   " if not sh.is_empty() and str(sh["name"]).to_upper() != str(h["name"]).to_upper() else ""
	var cw: float = ui._t(Vector2(dx, ny + 28), model, 20, Color(DIM, b))
	var mcol := _maker_col(mk)
	cw += ui._t(Vector2(dx + cw, ny + 28), Data.MAKERS.get(mk, ["", ""])[1] + "   ", 20, Color(mcol, b))
	cw += ui._t(Vector2(dx + cw, ny + 28), str(h.get("class", "")), 20, Color(mcol.lightened(0.35), b), true)
	# Size pips: light 1 .. capital 4.
	var size := int(SIZE_OF.get(str(h.get("class", "")), 1))
	for i in 4:
		var pr := Rect2(dx + cw + 14 + i * 12, ny + 13, 8, 14)
		if i < size:
			ui.draw_rect(pr, Color(mcol, 0.9 * b))
		else:
			ui.draw_rect(pr, Color(DIM, 0.6 * b), false, 1.0)
	var dh: float = Neon.draw(ui, Data.font_talk, Vector2(dx, ny + 40), Neon.parse(str(h.get("desc", ""))), dw, 20, BODY, b * 0.9, 1e9, false, 2)
	# Current (your flagship) against this one.
	var cur := Fleet.stats(Fleet.ship_def(Career.flag_ship()))
	var nw := Fleet.stats(new_def)
	var sp: Array = h.get("space", [0, 0, 0])
	var su := Fleet.used(hull_id, sh["fit"] if not sh.is_empty() else Fleet.stock_fit(hull_id))
	var mt := Fleet.mounts(hull_id)
	var rows := [["HULL", "hull"], ["SHIELDS", "shields"], ["THRUST", "thrust"], ["TOP SPEED", "speed"], ["CARGO", "cargo"], ["BUNKS", "bunks"]]
	var sy := ny + 40.0 + dh + 30.0
	var comp: bool = sh.is_empty() or sh != Career.flag_ship()
	var colw := dw / 2.0
	for k in rows.size():
		var rw: Array = rows[k]
		var cx := dx + (k % 2) * colw
		var cy := sy + int(k / 2) * 30.0
		ui._t(Vector2(cx, cy), rw[0], 18, Color(DIM, b))
		_stat(Vector2(cx + 104, cy), cur[rw[1]], nw[rw[1]], comp, b)
	var ly := sy + 3 * 30.0 + 8.0
	ui._t(Vector2(dx, ly), "SPACE", 18, Color(DIM, b))
	var c3 := (dw - 104.0) / 3.0
	var pools := [["OUTFIT", "outfit", sp[0]], ["WEAPON", "weapon", sp[1]], ["ENGINE", "engine", sp[2]]]
	for i in 3:
		var pl: Array = pools[i]
		var px := dx + 104.0 + i * c3
		var fill := clampf(float(su[pl[1]]) / maxf(1.0, float(pl[2])), 0, 1)
		var fc := _fill_col(fill)
		_num_word(Vector2(px, ly), "%d/%d" % [su[pl[1]], pl[2]], pl[0], fc, b)
		var bar := Rect2(px, ly + 6, c3 - 16, 3)
		ui.draw_rect(bar, Color(1, 1, 1, 0.08 * b))
		ui.draw_rect(Rect2(bar.position, Vector2(bar.size.x * fill, bar.size.y)), Color(fc, 0.8 * b))
	ui._t(Vector2(dx, ly + 30), "MOUNTS", 18, Color(DIM, b))
	var mw := _num_word(Vector2(dx + 104, ly + 30), str(mt["gun"]), "GUN", WHITE, b, true)
	_num_word(Vector2(dx + 104 + mw + 24, ly + 30), str(mt["turret"]), "TURRET", WHITE, b, true)
	# Crew: hands you pay weekly. On your flagship, one of them is you.
	var crew := int(h.get("crew", 1))
	var paid := crew - (1 if not sh.is_empty() and sh == Career.flag_ship() else 0)
	ui._t(Vector2(dx, ly + 60), "CREW", 18, Color(DIM, b))
	var hw := _num_word(Vector2(dx + 104, ly + 60), str(crew), "HANDS", WHITE, b, true)
	_num_word(Vector2(dx + 104 + hw + 24, ly + 60), Career.fmt(paid * Data.CREW_WAGE), "CR/WK", WHITE, b, true)
	# Verbs, bottom of the column.
	var by := ui.size.y - 172.0
	var bx := dx
	if sel["kind"] == "hull":
		var price := int(h["price"])
		bx += _button(Vector2(bx, by + 50.0), "BUY  %s CR" % Career.fmt(price), Career.credits >= price, UIStyle.GOLD, _buy.bind(hull_id))
	else:
		if sh != Career.flag_ship():
			bx += _button(Vector2(bx, by), "FLY THIS", true, UIStyle.GOLD, _fly.bind(sh))
			if sh["at"] == "":
				bx += _button(Vector2(bx, by), "PARK HERE", true, WHITE, func(): Career.park_ship(int(sh["uid"]), ui.station_id))
			elif sh["at"] == ui.station_id:
				bx += _button(Vector2(bx, by), "TAKE ALONG", true, WHITE, func(): Career.take_ship(int(sh["uid"])))
		bx += _button(Vector2(bx, by), "RENAME", true, WHITE, _rename.bind(sh))
		var why := Career.can_sell_ship(sh)
		var label := "SELL  %s CR" % Career.fmt(Career.ship_value(sh)) if why == "" else why
		if sh["at"] == "" or sh["at"] == ui.station_id:
			# SELL sits on its own line under the others, so nothing gets cut.
			_button(Vector2(dx, by + 50.0), UIStyle.fit(Data.font_talk, label, 24, dw - 24.0), why == "", RED, func():
				if Career.sell_ship(int(sh["uid"])):
					Sfx.play("stamp", -6.0))


## A stat as current then new: the new number green if better, red if worse.
## How full a space pool is: green roomy, yellow filling, red full.
const YELLOW := Color(1.0, 0.9, 0.35)
func _fill_col(f: float) -> Color:
	return RED if f >= 0.999 else (YELLOW if f >= 0.7 else UIStyle.GREEN)


## A lit number with a quiet word after it ("8/60 OUTFIT"). Returns the width.
func _num_word(p: Vector2, num: String, word: String, col: Color, a: float, glow := false) -> float:
	var w: float = ui._t(p, num, 20, Color(col, a), glow)
	return w + ui._t(Vector2(p.x + w + 6, p.y), word, 14, Color(DIM, a)) + 6.0


func _stat(p: Vector2, cur: int, nw: int, comp: bool, a: float) -> void:
	if not comp or cur == nw:
		ui._t(p, Career.fmt(nw), 22, Color(WHITE, a))
		return
	var w: float = ui._t(p, Career.fmt(cur), 22, Color(DIM, a))
	w += ui._t(p + Vector2(w + 8, 0), ">", 22, Color(OFF, a)) + 16.0
	ui._t(p + Vector2(w, 0), Career.fmt(nw), 22, Color(UIStyle.GREEN if nw > cur else RED, a))


## A framed verb. Returns its width plus the gap after it.
func _button(p: Vector2, text: String, ok: bool, col: Color, cb: Callable) -> float:
	var f: Font = Data.font_talk
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
	var r := Rect2(p.x, p.y - 25, w + 24, 36)
	var c: Color = col if ok else OFF
	var hot := r.has_point(ui.get_local_mouse_position())
	ui.draw_rect(r, Color(c, (0.24 if hot and ok else 0.12)))
	ui.draw_rect(r, Color(c, 0.85), false, 1.5)
	ui.draw_string(f, Vector2(p.x + 12, p.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, c)
	if ok:
		ui._card_btns.append([r, func():
			cb.call()
			ui._refresh()])
	return r.size.x + 14.0


func _draw_fit(x0: float, rx: float, top: float, sel: Dictionary) -> void:
	var a: float = ui._flick(2)
	var lw := _list_w(x0, rx)
	var sh := fit_ship()
	var cat := ""
	for i in ui._items.size():
		var it: Dictionary = ui._items[i]
		var on: bool = it == sel
		var r: Rect2 = it["rect"]
		var y := r.position.y + 22.0
		if it["kind"] == "shop":
			var o: Dictionary = Data.outfits[it["outfit"]]
			y = r.end.y - 7.0
			if it["cat"] != cat:
				cat = it["cat"]
				ui._tracked(Vector2(x0, r.position.y - 12.0), "STORED HERE" if cat == "stored" else str(cat).to_upper(), SEC, Color(DIM, a), 7.0)
			_row(it, on, a)
			var why := Fleet.why_not(sh["hull"], sh["fit"], it["outfit"])
			var n_st := Career.stored(ui.station_id, it["outfit"])
			var pw := 0.0
			if it["cat"] != "stored":
				pw = ui._t(Vector2(x0 + lw - 6, y), Career.fmt(int(o["price"])), 22, Color(UIStyle.GREEN if Career.credits >= int(o["price"]) else RED, a), false, true)
			if n_st > 0:
				pw += ui._t(Vector2(x0 + lw - 6 - pw - (14.0 if pw > 0.0 else 0.0), y), "STORED %d" % n_st, 18, Color(UIStyle.CYAN, a), false, true) + (14.0 if pw > 0.0 else 0.0)
			var mk: String = o["maker"]
			var tw := 0.0
			if mk != "common":
				tw = ui._t(Vector2(x0 + lw - 6 - pw - 14, y - 1), Data.MAKERS[mk][1], 16, Color(_maker_col(mk), a * 0.9), false, true) + 14.0
			var nc: Color = UIStyle.GOLD if on else (WHITE if why == "" else OFF)
			ui._t(Vector2(x0, y), UIStyle.fit(Data.font_talk, str(o["name"]).to_upper(), 22, lw - pw - tw - 24.0), 22, Color(nc, a), on)
	# Right: the ship, its space, what's fitted, then the picked outfit.
	var dx := _detail_x(x0, rx)
	var dw := rx - 20.0 - dx
	var b: float = ui._flick(4)
	var many := fit_ships().size() > 1
	var head := str(sh["name"]).to_upper()
	var hx := dx
	if many:
		hx += ui._t(Vector2(dx, top + 2), "<", 28, Color(UIStyle.GOLD, b)) + 14.0
	var rw := (14.0 + Data.font_talk.get_string_size(">", HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x) if many else 0.0
	var hw: float = ui._t(Vector2(hx, top + 2), UIStyle.fit(Data.font_talk, head, 28, dw - (hx - dx) - rw), 28, Color(WHITE, b), true)
	if many:
		ui._t(Vector2(hx + hw + 14, top + 2), ">", 28, Color(UIStyle.GOLD, b))
	var where := "FLYING" if sh == Career.flag_ship() else ("WITH YOU" if sh["at"] == "" else "PARKED HERE")
	ui._t(Vector2(dx, top + 28), "%s   %s" % [str(Data.hulls[sh["hull"]]["name"]).to_upper(), where], 18, Color(DIM, b))
	# Space bars: outfit, weapon, engine; then mounts.
	var picked := ""
	if not sel.is_empty() and sel["kind"] in ["shop", "fitted"]:
		picked = sel["outfit"]
	var u := Fleet.used(sh["hull"], sh["fit"])
	var sp: Array = Data.hulls[sh["hull"]].get("space", [0, 0, 0])
	var add := {}
	if picked != "" and sel["kind"] == "shop":
		var po: Dictionary = Data.outfits[picked]
		add = {"outfit": int(po["space"]), "weapon": int(po["space"]) if po["cat"] == "weapon" else 0, "engine": int(po["space"]) if po["cat"] == "engine" else 0}
	var bars := [["OUTFIT", "outfit", sp[0]], ["WEAPON", "weapon", sp[1]], ["ENGINE", "engine", sp[2]]]
	var by := top + 62.0
	for k in bars.size():
		var bb: Array = bars[k]
		var yy := by + k * 34.0
		var cap := maxi(1, int(bb[2]))
		var usedv := int(u[bb[1]])
		var extra := int(add.get(bb[1], 0))
		ui._t(Vector2(dx, yy + 6), bb[0], 18, Color(DIM, b))
		var bar := Rect2(dx + 90, yy - 6, dw - 90 - 90, 12)
		ui.draw_rect(bar, Color(1, 1, 1, 0.06 * b))
		ui.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(float(usedv) / cap, 0, 1), bar.size.y)), Color(UIStyle.GREEN, 0.8 * b))
		if extra > 0:
			var over := usedv + extra > int(bb[2])
			var x1 := bar.position.x + bar.size.x * clampf(float(usedv) / cap, 0, 1)
			var x2 := bar.position.x + bar.size.x * clampf(float(usedv + extra) / cap, 0, 1)
			ui.draw_rect(Rect2(x1, bar.position.y, maxf(2.0, x2 - x1), bar.size.y), Color(RED if over else UIStyle.GOLD, 0.7 * b))
		ui._t(Vector2(rx - 20, yy + 6), "%d / %d" % [usedv + extra, int(bb[2])], 20, Color(RED if usedv + extra > int(bb[2]) else WHITE, b), false, true)
	var mt := Fleet.mounts(sh["hull"])
	var my := by + 3 * 34.0 + 4.0
	ui._t(Vector2(dx, my), "MOUNTS", 18, Color(DIM, b))
	ui._t(Vector2(dx + 90, my), "GUN %d / %d     TURRET %d / %d" % [u["gun"], mt["gun"], u["turret"], mt["turret"]], 20, Color(WHITE, b))
	ui._tracked(Vector2(dx, top + 228.0), "FITTED", SEC, Color(DIM, b), 7.0)
	var last_fit := top + 228.0
	for i in ui._items.size():
		var it: Dictionary = ui._items[i]
		if it["kind"] != "fitted":
			continue
		var on: bool = it == sel
		_row(it, on, b)
		var r: Rect2 = it["rect"]
		ui._t(Vector2(r.position.x + 10, r.position.y + 21), UIStyle.fit(Data.font_talk, str(Data.outfits[it["outfit"]]["name"]).to_upper(), 20, r.size.x - 16), 20, Color(UIStyle.GOLD if on else BODY, b), on)
		last_fit = r.end.y
	if sh["fit"].is_empty():
		ui._t(Vector2(dx, top + 254.0), "NOTHING FITTED", 20, Color(OFF, b))
		last_fit = top + 260.0
	# The picked outfit: what it does to this ship, and its verb.
	if picked == "":
		return
	var od: Dictionary = Data.outfits[picked]
	var py := last_fit + 44.0
	ui.draw_line(Vector2(dx, py - 26), Vector2(rx - 20, py - 26), Color(1, 1, 1, 0.07 * b), 1.0)
	ui._t(Vector2(dx, py), UIStyle.fit(Data.font_talk, str(od["name"]).to_upper(), 26, dw - 120), 26, Color(UIStyle.GOLD, b), true)
	ui._t(Vector2(rx - 20, py), "%d SPACE" % int(od["space"]), 20, Color(DIM, b), false, true)
	var dh: float = Neon.draw(ui, Data.font_talk, Vector2(dx, py + 10), Neon.parse(str(od.get("desc", ""))), dw, 20, BODY, b * 0.9, 1e9, false, 2)
	var now := Fleet.ship_def(sh)
	var then_fit: Array = sh["fit"].duplicate()
	if sel["kind"] == "shop":
		then_fit.append(picked)
	else:
		then_fit.erase(picked)
	var cur := Fleet.stats(now)
	var nw := Fleet.stats(Fleet.build_def(sh["hull"], then_fit))
	var sy := py + 10.0 + dh + 28.0
	var shown := 0
	for rr in [["HULL", "hull"], ["SHIELDS", "shields"], ["THRUST", "thrust"], ["CARGO", "cargo"], ["BUNKS", "bunks"]]:
		if cur[rr[1]] == nw[rr[1]]:
			continue
		var cx := dx + (shown % 2) * (dw / 2.0)
		var cy := sy + int(shown / 2) * 28.0
		ui._t(Vector2(cx, cy), rr[0], 18, Color(DIM, b))
		_stat(Vector2(cx + 90, cy), cur[rr[1]], nw[rr[1]], true, b)
		shown += 1
	var w := str(od.get("weapon", ""))
	if w != "":
		var wd: Dictionary = Data.weapons[w]
		var dps := float(wd["damage"]) / maxf(0.01, float(wd["cooldown"]))
		var cy2 := sy + int((shown + 1) / 2) * 28.0
		ui._t(Vector2(dx, cy2), "DAMAGE", 18, Color(DIM, b))
		ui._t(Vector2(dx + 90, cy2), "%d / S" % int(dps), 22, Color(WHITE, b))
		ui._t(Vector2(dx + dw / 2.0, cy2), "RANGE", 18, Color(DIM, b))
		ui._t(Vector2(dx + dw / 2.0 + 90, cy2), Career.fmt(int(wd["range"])), 22, Color(WHITE, b))
	var vy := ui.size.y - 172.0
	if sel["kind"] == "shop":
		var why := Fleet.why_not(sh["hull"], sh["fit"], picked)
		var bx := dx
		if Career.stored(ui.station_id, picked) > 0:
			# Stored here: fit it free, or sell it back to the yard.
			bx += _button(Vector2(bx, vy), "FIT FROM STORAGE" if why == "" else why, why == "", UIStyle.GOLD, _fit_stored.bind(picked))
			_button(Vector2(dx, vy + 50.0), "SELL STORED  +%s CR" % Career.fmt(Career.stored_value(ui.station_id, picked)), true, RED, func(): Career.sell_stored(ui.station_id, picked))
		if sel.get("cat", "") != "stored":
			var price := int(od["price"])
			var bwhy := why
			if bwhy == "" and Career.credits < price:
				bwhy = "SHORT OF CREDITS"
			var label := "BUY + FIT  %s CR" % Career.fmt(price) if bwhy == "" else bwhy
			if bx > dx:
				if bwhy == "":
					label = "BUY  %s CR" % Career.fmt(price)
				label = UIStyle.fit(Data.font_talk, label, 24, rx - 20.0 - bx - 24.0)
			_button(Vector2(bx, vy if bx > dx else vy + 50.0), label, bwhy == "", UIStyle.GOLD, _install.bind(picked))
	else:
		var back := Career.outfit_value(sh, picked, int(sel.get("nth", 1)))
		_button(Vector2(dx, vy), "STORE HERE", true, WHITE, _store.bind(picked))
		_button(Vector2(dx, vy + 50.0), "SELL  +%s CR" % Career.fmt(back), true, RED, _remove.bind(picked))
