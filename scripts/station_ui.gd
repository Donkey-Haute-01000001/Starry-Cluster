extends Control
## The docked screen, in neon (docs/design/ui-look.md). Time is paused while
## it's open, like landing in Endless Sky. The station hangs on the left; one
## page on the dark fade to the right: market, ledger, jobs, the Charter
## account and the station's notices. Comms play under the station.
## Jobs sit on top as cards; click one to open its five facts and its verb.
## Up/down picks, left/right sells/buys (Shift 10, Ctrl all), Enter opens,
## F undocks.

const Neon = preload("res://scripts/neon.gd")
const NeonNotice = preload("res://scripts/neon_notice.gd")
const YardPage = preload("res://scripts/yard_page.gd")

const WHITE := Color(0.9, 0.9, 0.94)
const DIM := Color(0.47, 0.49, 0.56)
const OFF := Color(0.3, 0.31, 0.37)
const BODY := Color(0.63, 0.65, 0.71)
const RED := Color(1.0, 0.3, 0.33)
const BG := Color(0.016, 0.02, 0.047)
const ROW := 26          ## market row text size (quieter than jobs)
const ROW_H := 32.0
const CARD_H := 46.0     ## a job card, shut
const CARD_OPEN_H := 148.0
const CARD_GAP := 10.0
const ACT := 26          ## Charter / notice row text size
const SMALL := 20
const SEC := 18          ## section label size
const HINT := 24

var main: Node
var station_id := ""

## Everything you can land on, in order: {"kind", "rect", ...}.
## kind "good": {"good"}; kind "act": {"text", "cb", "on"}.
var _items: Array = []
var _sel := 0
var _age := 0.0
var _hint_rects: Array = []
var _sub_rects: Array = []     ## [Rect2, dir, tons] for SELL ALL / FILL HOLD on the picked good
var _card_btns: Array = []     ## [Rect2, Callable]: the open job card's verb
var _open_job := ""            ## the job card opened by a click
var _card_h := CARD_H         ## shut card height, tightened when the page is full
var _card_gap := CARD_GAP
var _row_h := ROW_H
var _folded := 0               ## shut cards that didn't fit: "+N MORE"
var _fold_y := 0.0
var _flash := ["", 9.0]        ## [job key, age]: a gold flash on the card you just took
var _tab := "market"           ## "jobs" or "market": one at a time (Vishnu 2026-12-04, "super busy")
var _tab_rects: Array = []     ## [Rect2, tab]
var _dispatch_y := -1.0        ## the CHARTER DISPATCH label above this week's runs
var _dispatch_line := ""
var _market_y := 0.0
var _pop_x := 0.0
var _acts_y := 0.0
var _pops: Array = []          ## [text, colour, row y, age]: "+320 CR PROFIT" on a sale
var _log: Array = []
var _comms_text: RichTextLabel
var _notice: Control
var _yard: RefCounted   ## SHIPS and FIT (yard_page.gd)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_comms_text = RichTextLabel.new()
	_comms_text.bbcode_enabled = true
	_comms_text.fit_content = true
	_comms_text.scroll_active = false
	_comms_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_comms_text.add_theme_font_size_override("normal_font_size", 24)
	if Data.font_talk:
		_comms_text.add_theme_font_override("normal_font", Data.font_talk)
	_comms_text.add_theme_color_override("default_color", Data.TALK_BODY)
	_comms_text.meta_underlined = false
	# Highlighted words open their journal page.
	_comms_text.meta_clicked.connect(func(m):
		var bits := str(m).split("|")
		if bits.size() == 2:
			main.journal.open_to(bits[0], bits[1]))
	add_child(_comms_text)
	_yard = YardPage.new(self)
	Career.changed.connect(_refresh)
	Career.comms.connect(_on_comms)
	resized.connect(_refresh)
	visible = false


func open(id: String) -> void:
	_close_notice()
	if _yard and _yard.editing():
		_yard.end_rename()
	station_id = id
	_log.clear()
	_comms_text.text = ""
	_comms_text.visible = false
	_sel = 0
	_age = 0.0
	_open_job = ""
	_tab = "jobs" if _jobs_news() else "market"
	_yard.fit_uid = -1
	var seen: Dictionary = Career.flags.get("board_seen", {})
	seen[id] = Career.week()
	Career.flags["board_seen"] = seen
	_pops.clear()
	visible = true
	Sfx.play("neon", -12.0)
	_refresh()


## Open on JOBS when there's something new: a held job ends or starts here,
## an offer on the notices, or this week's runs not yet seen at this station.
func _jobs_news() -> bool:
	for j in Career.jobs:
		if j["to"] == station_id or (j["from"] == station_id and not j["loaded"]):
			return true
	for n in _notices():
		if n.has("job") and n["job"].get("offer", false):
			return true
	if Career.flags.get("starter_done", false) and int((Career.flags.get("board_seen", {}) as Dictionary).get(station_id, 0)) != Career.week():
		return not Career.board(station_id).is_empty()
	return false


## The tabs this station has: SHIPS and FIT only where there's a yard.
func _tabs() -> Array:
	var out := [["jobs", "JOBS", UIStyle.CYAN], ["market", "MARKET", WHITE], ["loan", "LOAN", Neon.color("charter")]]
	if YardPage.has_ships(station_id):
		out.append(["ships", "SHIPS", WHITE])
	if YardPage.has_fit(station_id):
		out.append(["fit", "FIT", WHITE])
	return out


func _set_tab(t: String) -> void:
	if t == _tab:
		return
	_yard.end_rename()
	_tab = t
	_open_job = ""
	_sel = 0
	_age = 0.18   # the page flickers in again, the header stays lit
	Sfx.play("tick", -10.0, 1.2)
	_refresh()


func _process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_flash[1] += delta
	for p in _pops:
		p[3] += delta
	_pops = _pops.filter(func(p): return p[3] < 1.8)
	if _comms_text.visible:
		_place_comms()   # the line's height settles a frame after it's set
	queue_redraw()   # flicker on, the station turning, the pick's glow


# --- Layout ------------------------------------------------------------------------

func _x0() -> float:
	return roundf(size.x * 0.4375)


func _refresh() -> void:
	if not visible or station_id == "":
		return
	var keep: Dictionary = _items[_sel] if _sel < _items.size() else {}
	_items.clear()
	var x0 := _x0()
	var rx := size.x - 60.0
	# Jobs first: a card each, the most important thing on the page.
	# Everything must fit above the bottom bar (nothing overlaps, Vishnu
	# 2026-12-04): tighter cards and rows first, then shut cards fold into a
	# "+N MORE" line (all of them are in the journal).
	var cards := _job_cards()
	var has_acts := false
	for n in _notices():
		has_acts = has_acts or (not n.has("job") and _tab == "jobs")
	if _tab != "jobs":
		cards = []
	var goods: Array = Data.goods_order if _tab == "market" else []
	if _tab in ["ships", "fit"]:
		cards = []
		has_acts = false
	var limit := size.y - 78.0 - (34.0 if has_acts else 0.0)
	var fold := 0
	for step in 12:
		var tight := mini(step, 2)
		_card_h = [CARD_H, 40.0, 36.0][tight]
		_card_gap = [CARD_GAP, 6.0, 4.0][tight]
		_row_h = [ROW_H + 6.0, ROW_H, 27.0][tight]
		fold = maxi(0, step - 2)
		var hh := 0.0
		var shut := 0      # held jobs, shut: these can fold (the journal lists them)
		for c in cards:
			if c.get("dispatch", false):
				continue
			if c["key"] == _open_job:
				hh += CARD_OPEN_H + _card_gap
			elif c.get("offer", false):
				hh += _card_h + _card_gap
			else:
				shut += 1
		hh += (shut - mini(fold, shut)) * (_card_h + _card_gap) + (26.0 if fold > 0 else 0.0)
		if cards.any(func(c): return str(c["key"]).begins_with("board_") and c.get("offer", false)):
			hh += 40.0   # the CHARTER DISPATCH label
		if _jobs_top() + 44.0 + hh + 20.0 <= limit or fold >= shut:
			break
	_folded = 0
	var y := _jobs_top() + 44.0
	var shut_seen := 0
	var shut_total := 0
	for c in cards:
		if not c.get("dispatch", false) and not c.get("offer", false) and c["key"] != _open_job:
			shut_total += 1
	_dispatch_y = -1.0
	for c in cards:
		if c.get("dispatch", false):
			continue
		if _dispatch_y < 0.0 and c.get("offer", false) and str(c["key"]).begins_with("board_"):
			_dispatch_y = y + 22.0
			y += 40.0
		var is_open: bool = c["key"] == _open_job
		if not is_open and not c.get("offer", false):
			shut_seen += 1
			if shut_seen > shut_total - fold:
				_folded += 1
				continue
		var h := CARD_OPEN_H if is_open else _card_h
		var inset := 28.0 if c.get("offer", false) and str(c["key"]).begins_with("board_") else 0.0
		_items.append({"kind": "job", "card": c, "rect": Rect2(x0 - 14 + inset, y, rx - x0 + 14 - inset, h)})
		y += h + _card_gap
	_fold_y = y + 16.0
	if _folded > 0:
		y += 26.0
	_market_y = (y + 46.0 + 30.0) if _tab == "jobs" else _jobs_top() + 124.0
	y = _market_y if _tab == "market" else (_jobs_top() + 404.0 if _tab == "loan" else y)
	for g in goods:
		_items.append({"kind": "good", "good": g, "rect": Rect2(x0 - 30, y - _row_h * 0.5 - 6, rx - x0 + 30, _row_h)})
		y += _row_h
	# One line under the market: the Charter account, then the notices.
	var ax := x0 + 120.0
	var ay := y + 24.0
	_acts_y = ay
	var row := []
	if _charter_open() and _tab == "loan":
		row.append_array(_charter_acts())
	for n in _notices():
		if not n.has("job") and _tab == "jobs":
			row.append([n["row"], _open_notice.bind(n), true, n.get("tint", WHITE)])
	for a in row:
		var w: float = Data.font_talk.get_string_size(str(a[0]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, ACT).x
		var it := {"kind": "act", "text": a[0], "cb": a[1], "on": a[2], "rect": Rect2(ax - 4, ay - 22, w + 8, 30)}
		if a.size() > 3:
			it["tint"] = a[3]
		_items.append(it)
		ax += w + 30.0
	# Keep the pick on the same thing if it's still here.
	_sel = 0
	for i in _items.size():
		if _same(_items[i], keep):
			_sel = i
	if _tab in ["ships", "fit"]:
		_items = _yard.items(x0, rx, _jobs_top() + 96.0)
		_sel = 0
		for i in _items.size():
			if _same(_items[i], keep):
				_sel = i
	_place_comms()
	queue_redraw()


func _same(a: Dictionary, b: Dictionary) -> bool:
	if b.is_empty() or a["kind"] != b["kind"]:
		return false
	match a["kind"]:
		"ship", "hull", "shop", "fitted": return _yard.same(a, b)
		"job": return a["card"]["key"] == b["card"]["key"]
		"good": return a["good"] == b["good"]
	return a.get("text", "") == b.get("text", "")


func _jobs_top() -> float:
	return 70.0


func _charter_open() -> bool:
	return station_id == "counter" and Career.loan_balance > 0


func _charter_acts() -> Array:
	var out := []
	if Career.arrears > 0:
		out.append(["PAY OVERDUE", func(): Career.pay_extra(Career.arrears), Career.credits >= Career.arrears])
	out.append(["PAY 1,000 EXTRA", func(): Career.pay_extra(1000), Career.credits > 0])
	out.append(["PAY IN FULL", func(): Career.pay_extra(Career.loan_balance), Career.credits >= Career.loan_balance])
	return out


func _place_name(sid: String) -> String:
	var st: Dictionary = Data.stations[sid]
	return "%s, %s" % [str(st["nick"]).to_upper(), str(Data.systems[st["system"]]["name"]).to_upper()]


## Every job you hold, then the ones on offer here. Each states the same five
## facts: what, where, pay, by when, risk. {"key", "head", "next", "what",
## "where", "pay", "pays", "when", "risk", "verb", "cb", "offer"}
func _job_cards() -> Array:
	var out := []
	for j in Career.jobs:
		if j.get("board", false):
			out.append(_board_card(j, false))
			continue
		var g: String = Data.goods[j["good"]]["name"]
		var c := {"key": j["id"], "head": ("%s TO %s" % [g, Data.stations[j["to"]]["nick"]]).to_upper(),
			"next": ("DELIVER AT %s" % Data.stations[j["to"]]["nick"]) if j["loaded"] else ("PICK UP AT %s" % Data.stations[j["from"]]["nick"]),
			"what": ("%d T %s" % [j["tons"], g]).to_upper(), "where": "%s TO %s" % [str(Data.stations[j["from"]]["nick"]).to_upper(), _place_name(j["to"])],
			"pay": Career.fmt(j["pay"]), "pays": "ON DELIVERY", "when": "NO DEADLINE", "risk": "NONE", "risk_col": UIStyle.GREEN}
		if j["id"] == "shady":
			c["risk"] = "NAVY SCAN: CRATES SEIZED, %s FINE" % Career.fmt(Data.LOAN_WEEKLY)
			c["risk_col"] = RED
		out.append(c)
	for n in _notices():
		if n.has("job"):
			out.append(n["job"])
	# Charter Dispatch: one row, shut; open, this week's runs as cards.
	var runs: Array = Career.board(station_id) if Career.flags.get("starter_done", false) else []
	if not runs.is_empty():
		var best := 0
		for r in runs:
			best = maxi(best, int(r["pay"]))
		_dispatch_line = "%d RUN%s THIS WEEK   UP TO %s CR" % [runs.size(), "" if runs.size() == 1 else "S", Career.fmt(best)]
		for r in runs:
			out.append(_board_card(r, true))
	return out


## A Charter Dispatch run as a card: the five facts. Held, its verb is DROP IT.
func _board_card(j: Dictionary, offer: bool) -> Dictionary:
	var to: Dictionary = Data.stations[j["to"]]
	var what: String = ("%d T %s" % [j["tons"], Career.job_load(j)]) if j["tons"] > 0 else Career.job_load(j)
	var tags := "%d JUMP%s" % [j["jumps"], "" if j["jumps"] == 1 else "S"] if j["jumps"] > 0 else "IN SYSTEM"
	var c := {"key": j["id"], "head": ("%s TO %s" % [Career.job_load(j), to["nick"]]).to_upper(),
		"what": what.to_upper(), "where": "%s TO %s" % [str(Data.stations[j["from"]]["nick"]).to_upper(), _place_name(j["to"])],
		"pay": Career.fmt(j["pay"]), "pays": "ON DELIVERY", "when": "NO DEADLINE",
		"risk": "BELT RAIDERS" if j["belt"] else "NONE", "risk_col": RED if j["belt"] else UIStyle.GREEN,
		"rush": j["rush"], "offer": offer}
	if j["rush"]:
		c["pays"] = "IF FAST, %s LATE" % Career.fmt(j["base_pay"])
		c["when"] = "RUSH"
	if offer:
		c["next"] = ("%d T   " % j["tons"] if j["tons"] > 0 else "") + tags
		c["verb"] = "TAKE IT"
		c["cb"] = func():
			Sfx.play("tick")
			Career.take_board(j)
	else:
		c["next"] = "DELIVER AT %s" % to["nick"]
		c["drop"] = "DROP IT: %s ON YOUR %s" % [Career.fmt(j["value"]), "LIEN" if Career.loan_balance > 0 else "ACCOUNT"]
		c["drop_cb"] = func():
			Sfx.play("stamp", -6.0)
			Career.drop_board(j["id"])
	return c


## The station's notices: each a row that opens as a neon file.
## {"row", "issuer", "form", "body", "pen" (pink), "sign", "verb", "cb", "done"}
func _notices() -> Array:
	var out := []
	var side: String = Career.flags.get("side", "")
	if station_id == "four" and Career.flags.get("franz_met", false) and not Career.flags.get("bounty_paid", false):
		var b: Dictionary = Data.bounty
		var state := ""
		if Career.flags.get("bounty_killed", false):
			state = "DONE, COLLECT HERE"
		elif Career.flags.get("bounty_taken", false):
			state = "TAKEN"
		var take := func():
			Sfx.play("tick")
			Career.take_bounty()
		out.append({"row": b["title"], "issuer": "NAVY NOTICE", "form": "MARCELLUS PATROL", "body": b["text"], "sign": b["sign"],
			"verb": "TAKE IT", "done": state, "cb": take,
			"job": {"key": "bounty", "head": str(b["title"]).replace("pirate skiff ", "").to_upper(), "next": state,
				"what": "SINK OR BOARD THE RED STORK", "where": "NEAR %s" % _place_name(b["station"]),
				"pay": Career.fmt(b["pay"]), "pays": "ALIVE %s" % Career.fmt(b["pay_alive"]), "when": "NO DEADLINE",
				"risk": "A FIGHT. SHE SHOOTS BACK", "risk_col": RED, "offer": state == "", "verb": "TAKE IT", "cb": take}})
	if station_id == "four" and Career.flags.get("franz_pitch", false) and side == "" and not Career.flags.get("tally_job", false):
		out.append({"row": "NAVY COMMISSION", "issuer": "NAVY COMMISSION", "form": "MARCELLUS PATROL", "body": Data.forks["navy_offer"],
			"sign": "Lt. F. Kessler", "verb": "SIGN IT", "cb": func():
				Sfx.play("stamp")
				Career.sign_navy()})
	if station_id == "ambers" and Career.flags.get("tally_offered", false) and side == "" and not Career.flags.get("tally_job", false):
		out.append({"row": "ONE RIG", "issuer": "ONE RIG", "form": "", "body": Data.forks["tally_offer"],
			"sign": "IIII IIII IIII II", "verb": "I'M IN", "tint": Neon.color("tally"), "cb": func():
				Sfx.play("stamp")
				Career.take_tally_job()})
	var shady := Career.shady_offer(station_id)
	if not shady.is_empty():
		Career.flags["shady_seen"] = true
		out.append({"row": Data.shady["title"], "issuer": Data.shady["title"], "form": "",
			"pen": Data.shady["text"] % [Data.stations[shady["to"]]["nick"], Career.fmt(shady["pay"])],
			"sign": "- " + Data.shady["sign"], "verb": "TAKE THE CRATES", "cb": func():
				Sfx.play("tick")
				Career.take_shady(shady),
			"job": {"key": "shady_offer", "head": ("%s TO %s" % [Data.goods["sealed"]["name"], Data.stations[shady["to"]]["nick"]]).to_upper(),
				"next": "", "what": "%d T SEALED, NO MANIFEST" % shady["tons"], "where": "%s TO %s" % [str(Data.stations[station_id]["nick"]).to_upper(), _place_name(shady["to"])],
				"pay": Career.fmt(shady["pay"]), "pays": "ON DELIVERY", "when": "NO DEADLINE",
				"risk": "NAVY SCAN: CRATES SEIZED, %s FINE" % Career.fmt(Data.LOAN_WEEKLY), "risk_col": RED,
				"offer": true, "verb": "TAKE THE CRATES", "cb": func():
					Sfx.play("tick")
					Career.take_shady(shady)}})
	if station_id == "saltgate":
		for id in Data.captain_order:
			var c: Dictionary = Data.captains[id]
			var hired: bool = Career.crew.has(id)
			out.append({"row": "%s   %s CR/WK%s" % [c["name"], Career.fmt(c["wage"]), "   HIRED" if hired else ""],
				"issuer": "SALTGATE BAR", "form": "BY THE DOOR", "pen": "%s %s cr/week" % [c["note"], Career.fmt(c["wage"])],
				"body": c["pitch"], "sign": c["full"], "portrait": c.get("name", id), "verb": "HIRE",
				"done": "HIRED" if hired else ("" if Career.credits >= c["wage"] else "SHORT OF CREDITS"), "cb": func():
					Sfx.play("stamp", -6.0)
					Career.hire(id)})
	return out


## The last line said, under the station, growing up from the bottom.
## (The journal's Radio keeps the rest.)
func _place_comms() -> void:
	var w := _x0() - 120.0 - 170.0
	_comms_text.custom_minimum_size.x = w
	_comms_text.size = Vector2(w, 0)
	_comms_text.reset_size()
	_comms_text.position = Vector2(170, size.y - 48.0 - _comms_text.get_content_height())


# --- Input -------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not visible or is_instance_valid(_notice) or _yard.editing():
		return
	if event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		main.undock()
		return
	if not (event is InputEventKey and event.pressed):
		return
	var n := 10 if event.shift_pressed else (9999 if event.ctrl_pressed else 1)
	match event.keycode:
		KEY_UP, KEY_W:
			_pick(posmod(_sel - 1, _items.size()))
		KEY_DOWN, KEY_S:
			_pick(posmod(_sel + 1, _items.size()))
		KEY_LEFT, KEY_A:
			if _tab == "fit":
				_yard.cycle_ship(-1)
				_refresh()
			else:
				_trade(-1, n)
		KEY_RIGHT, KEY_D:
			if _tab == "fit":
				_yard.cycle_ship(1)
				_refresh()
			else:
				_trade(1, n)
		KEY_ENTER, KEY_KP_ENTER:
			if event.echo:
				return
			_act()
		KEY_TAB:
			var order: Array = _tabs().map(func(t): return t[0])
			_set_tab(order[posmod(order.find(_tab) + (-1 if event.shift_pressed else 1), order.size())])
		_:
			return
	get_viewport().set_input_as_handled()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		# Hover picks jobs and notices; a good stays picked till you click another,
		# so the mouse can travel down to its SELL ALL / FILL HOLD.
		var i := _item_at(event.position)
		if i >= 0 and i != _sel and _items[i]["kind"] != "good":
			_pick(i)
	elif event is InputEventMouseButton and event.pressed:
		var n := 10 if event.shift_pressed else (9999 if event.ctrl_pressed else 1)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_pick(posmod(_sel + 1, _items.size()))
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_pick(posmod(_sel - 1, _items.size()))
		elif event.button_index == MOUSE_BUTTON_LEFT:
			for t in _tab_rects:
				if t[0].has_point(event.position):
					_set_tab(t[1])
					accept_event()
					return
			for h in _hint_rects:
				if h[0].has_point(event.position):
					h[1].call()
					accept_event()
					return
			for b in _card_btns:
				if b[0].has_point(event.position):
					b[1].call()
					accept_event()
					return
			for s in _sub_rects:
				if s[0].has_point(event.position):
					_trade(s[1], s[2])
					accept_event()
					return
			var i := _item_at(event.position)
			if i >= 0:
				_sel = i
				if _items[i]["kind"] != "good":
					_act()  # a good's row just picks it; its buttons trade
		accept_event()


func _item_at(p: Vector2) -> int:
	for i in _items.size():
		if _items[i]["rect"].has_point(p):
			return i
	return -1


func _pick(i: int) -> void:
	if i == _sel or _items.is_empty():
		return
	_sel = i
	Sfx.play("tick", -16.0, 1.4)
	queue_redraw()


## Left sells, right buys, on the picked good. A sale pops what it made you.
func _trade(dir: int, n: int) -> void:
	if _items.is_empty() or _items[_sel]["kind"] != "good":
		return
	var g: String = _items[_sel]["good"]
	var row_y: float = _items[_sel]["rect"].get_center().y
	var each := Career.sell_price(station_id, g) - int(Career.paid.get(g, 0))
	var done := Career.buy(station_id, g, n) if dir > 0 else Career.sell(station_id, g, n)
	if done > 0:
		Sfx.play("tick", -8.0, 1.0 + 0.1 * dir)
		if dir < 0:
			var p := each * done
			_pops.append(["%s%s CR %s" % ["+" if p >= 0 else "", Career.fmt(p), "PROFIT" if p >= 0 else "LOSS"],
				UIStyle.GREEN if p >= 0 else RED, row_y, 0.0])


func _act() -> void:
	if _items.is_empty():
		return
	var it: Dictionary = _items[_sel]
	if it["kind"] in ["ship", "hull", "shop", "fitted"]:
		_yard.act(it)
		_refresh()
		return
	if it["kind"] == "job":
		# Open the card, or shut it.
		var k: String = it["card"]["key"]
		_open_job = "" if _open_job == k else k
		Sfx.play("tick", -10.0, 1.2)
		_refresh()
		return
	if it["kind"] != "act" or not it["on"]:
		return
	Sfx.play("tick", -6.0)
	it["cb"].call()


func _open_notice(n: Dictionary) -> void:
	_notice = NeonNotice.new()
	_notice.notice = n
	_notice.back.connect(_close_notice)
	_notice.chosen.connect(func(_i):
		n["cb"].call()
		_close_notice())
	add_child(_notice)


func _close_notice() -> void:
	if is_instance_valid(_notice):
		_notice.queue_free()
	_notice = null
	_age = 1.0
	_refresh()


func _on_comms(speaker: String, text: String) -> void:
	_log = [[speaker, text]]
	_comms_text.text = Neon.bbcode(text)
	_comms_text.visible = true
	_place_comms()
	queue_redraw()


# --- Drawing -----------------------------------------------------------------------

## Flicker on: each part stutters in, one after the other.
func _flick(i: int) -> float:
	var t := _age - 0.04 * mini(i, 10)
	if t <= 0.0:
		return 0.0
	if t > 0.22:
		return 1.0
	return [1.0, 0.15, 0.8, 0.0, 1.0, 0.4][int(t / 0.04) % 6]


func _t(pos: Vector2, s: String, sz: int, col: Color, glow := false, right := false) -> float:
	var f: Font = Data.font_talk
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	if right:
		pos.x -= w
	if glow:
		for o in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-3, -3), Vector2(3, 3)]:
			draw_string(f, pos + o, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, Color(col, 0.13 * col.a))
	draw_string(f, pos, s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
	return w


## Small tracked caps: section labels and the header.
func _tracked_w(s: String, sz: int, gap: float, font: Font = null) -> float:
	var f: Font = font if font else Data.font_talk
	var w := 0.0
	for ch in s:
		w += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
	return w


func _tracked(pos: Vector2, s: String, sz: int, col: Color, gap: float, font: Font = null) -> float:
	var f: Font = font if font else Data.font_talk
	var x := pos.x
	for ch in s:
		draw_string(f, Vector2(x, pos.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)
		x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x + gap
	return x - pos.x


func _draw() -> void:
	if station_id == "":
		return
	var st: Dictionary = Data.stations[station_id]
	var x0 := _x0()
	# The dark, a few stars, the station turning slowly on the left.
	draw_rect(Rect2(Vector2.ZERO, size), BG)
	var rng := RandomNumberGenerator.new()
	rng.seed = station_id.hash()
	for i in 90:
		var p := Vector2(rng.randf() * x0, rng.randf() * size.y)
		draw_rect(Rect2(p, Vector2(2, 2)), Color(1, 0.95, 0.85, rng.randf_range(0.1, 0.5)))
	var art := str(st.get("art", ""))
	if art != "":
		var frames := Art.frames("stations/" + art)
		var tex: Texture2D = frames[int(_age * 6.0) % frames.size()] if not frames.is_empty() else null
		draw_set_transform(Vector2(x0 * 0.45, size.y * 0.67), 0.0, Vector2.ONE)
		Art.draw_fit(self, "stations/%s/00.png" % art, minf(x0 * 0.45, size.y * 0.27), Color(1, 1, 1, 0.92), tex)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var fade_from := x0 - 300.0
	for k in 30:
		var x := fade_from + 300.0 * k / 30.0
		draw_rect(Rect2(x, 0, 300.0 / 30.0 + 1.0, size.y), Color(BG, 0.9 * float(k) / 30.0))
	draw_rect(Rect2(x0, 0, size.x - x0, size.y), Color(BG, 0.9))
	for y in range(0, int(size.y), 3):
		draw_line(Vector2(x0 - 120.0, y), Vector2(size.x, y), Color(0, 0, 0, 0.22), 1.0)

	var a := _flick(0)
	var rx := size.x - 60.0
	# Left: who this station is, then where you stand. The right is only the tab.
	var lx := 70.0
	var lw := x0 - 150.0
	var sys: Dictionary = Data.systems[st["system"]]
	var sec := str(sys.get("security", ""))
	var sec_col: Color = UIStyle.GREEN if sec == "Core" else (RED if sec == "Rough" else (UIStyle.GOLD if sec == "Mid" else UIStyle.CYAN))
	# Neon (Vishnu 2026-12-04): the name lit in the colour of whose territory this
	# is, then who holds it and how safe, the place in the places colour, the note
	# with its world words lit. Every word follows the neon rules.
	var power := str(sys.get("power", "navy"))
	var pc: Color = Neon.color(power)
	var nm := UIStyle.fit(Data.font_bold, str(st["nick"]).to_upper(), 38, lw)
	for k in 3:
		_tracked(Vector2(lx, 86), nm, 38, Color(pc, 0.12 * a), 9.0, Data.font_bold)
	_tracked(Vector2(lx, 86), nm, 38, Color(1, 1, 1, a), 9.0, Data.font_bold)
	draw_rect(Rect2(lx, 100, 46, 3), Color(pc, a))
	var sx := lx + _tracked(Vector2(lx, 132), "%s TERRITORY" % power.to_upper(), 20, Color(pc, a), 4.0) + 22.0
	_tracked(Vector2(sx, 132), sec.to_upper(), 20, Color(sec_col, a), 4.0)
	var px := lx + _tracked(Vector2(lx, 160), ("%s, %s" % [sys["name"], sys["nick"]]).to_upper(), 18, Color(Neon.color("places"), a), 4.0) + 22.0
	_tracked(Vector2(px, 160), UIStyle.fit(Data.font_talk, str(st["name"]).to_upper(), 16, lx + lw - px), 16, Color(OFF, a), 4.0)
	var dh := Neon.draw(self, Data.font_talk, Vector2(lx, 180), Neon.parse(str(st["desc"])), lw, 22, BODY, a * 0.95, 1e9, false, 3)
	_draw_ledger(lx, lx + lw, 180.0 + dh + 50.0, a)
	# The right panel: a quiet frame so the tab stands alone.
	var pr := Rect2(x0 - 34, _jobs_top() + 34, rx - x0 + 54, size.y - 92 - (_jobs_top() + 34))
	draw_rect(pr, Color(1, 1, 1, 0.025 * a))
	draw_rect(pr, Color(1, 1, 1, 0.07 * a), false, 1.0)

	_draw_tabs(x0)
	_draw_loan(x0, rx)
	_draw_jobs(x0, rx)
	_draw_market(x0, rx)
	_draw_acts(x0)
	if _tab in ["ships", "fit"]:
		_yard.draw(x0, rx, _jobs_top() + 96.0, _items[_sel] if _sel < _items.size() else {})
	_draw_comms()
	if not is_instance_valid(_notice):
		_draw_hints(x0)


## Your money and your hold, on one line under the header.
func _draw_ledger(x0: float, rx: float, y: float, a: float) -> void:
	var job_t := 0
	for k in Career.job_cargo:
		job_t += int(Career.job_cargo[k])
	var cells := [["CREDITS", Career.fmt(Career.credits), UIStyle.GREEN, ""],
		["HOLD", "%d / %d T" % [Career.cargo_used(), Career.cargo_capacity], UIStyle.GREEN, ("%d T JOB" % job_t) if job_t > 0 else ""]]
	if Career.loan_balance > 0:
		var days_left := int(Career.next_payment_day) - int(Career.day)
		cells.append(["LOAN", Career.fmt(Career.loan_balance), RED, ""])
		cells.append(["DUE DAY %d" % (int(Career.next_payment_day) + 1), Career.fmt(mini(Data.LOAN_WEEKLY, Career.loan_balance)), RED if days_left <= 1 else UIStyle.GREEN, ""])
		if Career.arrears > 0:
			cells.append(["OVERDUE", Career.fmt(Career.arrears), RED, ""])
	else:
		cells.append(["LOAN", "PAID", UIStyle.GREEN, ""])
	# Escorts (Vishnu 2026-12-04): Dez and the hired captains fly their own
	# ships in your fleet, M&B-party style, so they read as escorts.
	var esc: Array = []
	if Career.friend_with_you():
		esc.append(str(Career.friend["name"]).to_upper())
	for id in Career.crew:
		esc.append(str(Data.captains[id]["name"]).to_upper())
	if not esc.is_empty():
		cells.append(["ESCORTS", ", ".join(esc), Neon.color("people"), ""])
	cells.append(["WEEK %d" % Career.week(), "DAY %d" % (int(Career.day) + 1), WHITE, ""])
	var cw := (rx - x0) / 2.0
	for k in cells.size():
		var c: Array = cells[k]
		var cx := x0 + (k % 2) * cw
		var cy := y + int(k / 2) * 62.0
		_tracked(Vector2(cx, cy), c[0], 16, Color(DIM, a), 4.0)
		var vw := _t(Vector2(cx, cy + 30), UIStyle.fit(Data.font_talk, c[1], 28, cw - 20.0), 28, Color(c[2], a))
		if c[3] != "":
			_t(Vector2(cx + vw + 14, cy + 30), UIStyle.fit(Data.font_talk, c[3], 22, cw - vw - 34.0), 22, Color(UIStyle.CYAN, a))


## Jobs: cyan cards on top, so the eye lands there first. Shut, a card is one
## line: the job and its pay. Open, the five facts and its verb.
func _draw_jobs(x0: float, rx: float) -> void:
	var a := _flick(1)
	_card_btns.clear()
	var cy := UIStyle.CYAN
	var top := _jobs_top()
	if _tab != "jobs":
		return
	if _dispatch_y >= 0.0:
		var dx := x0 + 14.0 + _tracked(Vector2(x0 + 14.0, _dispatch_y), "CHARTER DISPATCH", SEC, Color(cy, a * 0.8), 7.0) + 16.0
		_t(Vector2(dx, _dispatch_y + 1), _dispatch_line, 20, Color(WHITE, a * 0.7))
	var any := false
	for i in _items.size():
		var it: Dictionary = _items[i]
		if it["kind"] != "job":
			continue
		any = true
		var c: Dictionary = it["card"]
		var r: Rect2 = it["rect"]
		var on := i == _sel
		var open: bool = c["key"] == _open_job
		var pulse := 0.5 + 0.5 * sin(_age * 3.0)
		# The frame: a glow, a cyan edge, a bar down the left.
		draw_rect(r, Color(cy, 0.06 if not on else 0.11))
		draw_rect(r.grow(3), Color(cy, (0.10 + (0.08 * pulse if c.get("offer", false) else 0.0)) * a), false, 4.0)
		draw_rect(r, Color(cy, (0.95 if on else 0.6) * a), false, 1.5)
		draw_rect(Rect2(r.position, Vector2(6, r.size.y)), Color(cy, a))
		if c["key"] == _flash[0] and _flash[1] < 0.9:
			var fk: float = 1.0 - _flash[1] / 0.9
			draw_rect(r, Color(UIStyle.GOLD, 0.35 * fk * fk))
			draw_rect(r.grow(2.0 + 10.0 * (1.0 - fk)), Color(UIStyle.GOLD, 0.6 * fk), false, 2.0)
		var hy := r.position.y + (32.0 if open else r.size.y * 0.5 + 9.0)
		var hx := r.position.x + 24.0
		var hw := _t(Vector2(hx, hy), c["head"], 30, Color(WHITE, a), on)
		if c.get("rush", false):
			hw += _tracked(Vector2(hx + hw + 18, hy - 4), "RUSH", 18, Color(RED, a), 3.0) + 18.0
		if c.get("offer", false) and str(c["key"]).begins_with("board_"):
			if not open:
				_t(Vector2(hx + hw + 18, hy - 2), str(c["next"]), 22, Color(cy, a * 0.85))
		elif c.get("offer", false):
			_tracked(Vector2(hx + hw + 18, hy - 4), "NEW", 18, Color(UIStyle.GOLD, a * (0.55 + 0.45 * pulse)), 3.0)
		elif str(c.get("next", "")) != "" and not open:
			_t(Vector2(hx + hw + 18, hy - 2), str(c["next"]).to_upper(), 22, Color(cy, a * 0.85))
		var pr := r.end.x - 20.0
		_t(Vector2(pr, hy), c["pay"] + " CR", 30, Color(UIStyle.GREEN, a), on, true)
		if not open:
			continue
		# The five facts, two to a line.
		var fy := hy + 38.0
		var lx := hx
		var vx := hx + 70.0
		var mx := r.position.x + r.size.x * 0.44
		var facts := [["WHAT", c["what"], WHITE, lx], ["WHERE", c["where"], Neon.color("places"), mx],
			["PAY", c["pay"] + " " + c["pays"], UIStyle.GREEN, lx], ["BY", c["when"], WHITE, mx],
			["RISK", c["risk"], c.get("risk_col", WHITE), lx]]
		for k in facts.size():
			var f: Array = facts[k]
			var yy := fy + int(k / 2) * 30.0
			_t(Vector2(f[3], yy), f[0], 22, Color(DIM, a))
			var fw: float = (mx - 16.0 if f[3] == lx else r.end.x - 20.0) - (f[3] + 70.0)
			if k == 4:
				fw = r.end.x - 20.0 - (f[3] + 70.0) - 330.0   # the verb sits bottom right
			_t(Vector2(f[3] + 70.0, yy), UIStyle.fit(Data.font_talk, str(f[1]), 24, fw), 24, Color(f[2], a))
		# The verb, bottom right: TAKE IT on an offer; where to go on a job you hold.
		var by := fy + 60.0
		if c.get("offer", false):
			var vw := Data.font_talk.get_string_size(c["verb"], HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
			var br := Rect2(pr - vw - 24, by - 26, vw + 24, 36)
			draw_rect(br, Color(UIStyle.GOLD, 0.14 * a))
			draw_rect(br, Color(UIStyle.GOLD, 0.9 * a), false, 1.5)
			_t(Vector2(br.position.x + 12, by), c["verb"], 28, Color(UIStyle.GOLD, a), true)
			_card_btns.append([br, func():
				c["cb"].call()
				_flash = [c["key"], 0.0]
				Sfx.play("stamp", -8.0)
				_open_job = ""
				_refresh()])
		elif str(c.get("next", "")) != "":
			var nw := _t(Vector2(pr, by), str(c["next"]).to_upper(), 26, Color(cy, a), true, true)
			if c.has("drop"):
				var dw := Data.font_talk.get_string_size(c["drop"], HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
				var dr := Rect2(pr - nw - 40 - dw - 20, by - 24, dw + 20, 32)
				draw_rect(dr, Color(RED, 0.10 * a))
				draw_rect(dr, Color(RED, 0.8 * a), false, 1.5)
				_t(Vector2(dr.position.x + 10, by - 2), c["drop"], 22, Color(RED, a))
				var dcb: Callable = c["drop_cb"]
				_card_btns.append([dr, func():
					dcb.call()
					_open_job = ""
					_refresh()])
	if _folded > 0:
		_t(Vector2(x0 + 10, _fold_y), "+%d MORE JOB%s IN THE JOURNAL (J)" % [_folded, "" if _folded == 1 else "S"], 20, Color(cy, a * 0.7))
	if not any:
		_t(Vector2(x0, top + 70), "NO JOBS HERE THIS WEEK.", 24, Color(OFF, a))


## LOAN: the Charter's hold on the rig, in big numbers. Payments only at the
## Counter (Charter offices); elsewhere it says where to go.
func _draw_loan(x0: float, rx: float) -> void:
	if _tab != "loan":
		return
	var a := _flick(2)
	var ch: Color = Neon.color("charter")
	var top := _jobs_top() + 96.0
	var total := float(Data.LOAN_TOTAL)
	var paid := clampf(1.0 - float(Career.loan_balance) / total, 0.0, 1.0)
	_tracked(Vector2(x0, top), "CHARTER COMPANY FINANCING", SEC, Color(ch, a), 7.0)
	if Career.loan_balance <= 0:
		_t(Vector2(x0, top + 70), "PAID IN FULL. THE RIG IS YOURS.", 40, Color(UIStyle.GREEN, a), true)
		_t(Vector2(x0, top + 116), "PAPERS ON FILE AT THE COUNTER.", 24, Color(BODY, a))
		return
	# Owed, big; the bar fills as the rig becomes yours.
	_t(Vector2(x0, top + 44), "OWED", 18, Color(DIM, a))
	_t(Vector2(x0, top + 100), Career.fmt(Career.loan_balance) + " CR", 56, Color(RED, a), true)
	_t(Vector2(rx - 20, top + 100), "%d%% YOURS" % int(paid * 100.0), 28, Color(UIStyle.GREEN, a), false, true)
	var bar := Rect2(x0, top + 120, rx - x0 - 20, 10)
	draw_rect(bar, Color(1, 1, 1, 0.06 * a))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * paid, bar.size.y)), Color(UIStyle.GREEN, 0.85 * a))
	# This week, strikes, overdue: three blocks.
	var days_left := int(Career.next_payment_day) - int(Career.day)
	var due := mini(Data.LOAN_WEEKLY, Career.loan_balance)
	var blocks := [["DUE DAY %d" % (int(Career.next_payment_day) + 1), Career.fmt(due) + " CR", RED if days_left <= 1 else WHITE],
		["STRIKES", "%d OF 2" % Career.strikes, RED if Career.strikes > 0 else UIStyle.GREEN],
		["OVERDUE", Career.fmt(Career.arrears) + " CR" if Career.arrears > 0 else "NONE", RED if Career.arrears > 0 else UIStyle.GREEN]]
	var bw := (rx - x0 - 20) / 3.0
	for k in blocks.size():
		var b: Array = blocks[k]
		var bx := x0 + k * bw
		_tracked(Vector2(bx, top + 180), b[0], 16, Color(DIM, a), 4.0)
		_t(Vector2(bx, top + 216), UIStyle.fit(Data.font_talk, b[1], 30, bw - 20.0), 30, Color(b[2], a))
	var note := "A missed week is a strike and %d%% on the balance. Two strikes and Charter Recovery sends a cutter." % int(Data.LOAN_INTEREST * 100.0)
	Neon.draw(self, Data.font_talk, Vector2(x0, top + 248), Neon.parse(note), rx - x0 - 20, 20, BODY, a * 0.8, 1e9, false, 2)
	if not _charter_open():
		_t(Vector2(x0, top + 326), "PAY EARLY AT THE COUNTER, AURELIA.", 24, Color(OFF, a))


## The tabs, top of the page: JOBS and MARKET, one shown at a time.
func _draw_tabs(x0: float) -> void:
	_tab_rects.clear()
	var a := _flick(1)
	var x := x0 - 34.0
	var y := _jobs_top() + 16.0
	var base := _jobs_top() + 34.0   # the panel's top edge
	for t in _tabs():
		var on: bool = _tab == t[0]
		var w := _tracked_w(t[1], 24, 7.0)
		var r := Rect2(x, base - 50, w + 48, 50)
		_tab_rects.append([r, t[0]])
		var hot := r.has_point(get_local_mouse_position())
		if on:
			# The open tab joins the panel: same fill, no line under it.
			draw_rect(r, Color(BG, 1.0))
			draw_rect(r, Color(1, 1, 1, 0.025 * a))
			draw_line(r.position, Vector2(r.end.x, r.position.y), Color(t[2], 0.9 * a), 2.0)
			draw_line(r.position, Vector2(r.position.x, base), Color(1, 1, 1, 0.07 * a), 1.0)
			draw_line(Vector2(r.end.x, r.position.y), Vector2(r.end.x, base), Color(1, 1, 1, 0.07 * a), 1.0)
			draw_line(Vector2(r.position.x + 1, base), Vector2(r.end.x - 1, base), Color(BG, 1.0), 2.0)
		_tracked(Vector2(x + 24, y), t[1], 24, Color(t[2] if on else (WHITE if hot else OFF), a), 7.0)
		x += r.size.x + 6.0
	_t(Vector2(x + 14.0, y - 2), "TAB", 18, Color(UIStyle.GOLD, a * 0.7))


func _draw_market(x0: float, rx: float) -> void:
	var a := _flick(2)
	var top := _market_y
	if _tab != "market":
		return
	var trader: bool = Career.friend_with_you() and Career.friend["role"] == "trader"
	var c_price := x0 + 290.0
	var c_take := x0 + 360.0
	var c_margin := x0 + 640.0
	var c_hold := x0 + 740.0
	_t(Vector2(c_price, top - 26), "BUY / SELL" if trader else "PRICE", 18, Color(OFF, a), false, true)
	# Key to the price colours.
	var kx := x0
	kx += _t(Vector2(kx, top - 54), "SURPLUS", 18, Color(UIStyle.GREEN, a)) + 16.0
	kx += _t(Vector2(kx, top - 54), "FAIR", 18, Color(WHITE, a * 0.8)) + 16.0
	_t(Vector2(kx, top - 54), "SCARCE", 18, Color(RED, a))
	_t(Vector2(c_take, top - 26), "DESTINATION", 18, Color(OFF, a))
	_t(Vector2(c_margin, top - 26), "PROFIT / T", 18, Color(OFF, a), false, true)
	_t(Vector2(c_hold, top - 26), "HOLD", 18, Color(OFF, a), false, true)
	# Where each good sells best, and the margin. No BEST RUN tag: the price
	# colours do that work (Vishnu 2026-12-04, "too hand holdey").
	var rows := {}
	for g in Data.goods_order:
		var bp := Career.buy_price(station_id, g)
		var owned: int = Career.cargo.get(g, 0)
		var best: Array = Career.best_market(g)
		var cost: int = int(Career.paid.get(g, bp)) if owned > 0 else bp
		var m: int = int(best[1]) - cost if best[0] != "" and best[0] != station_id else 0
		rows[g] = [best, m]
	var gi := 0
	for i in _items.size():
		if _items[i]["kind"] != "good":
			continue
		var g: String = _items[i]["good"]
		var ra := _flick(3 + gi)
		var y := top + gi * _row_h + ROW * 0.3
		gi += 1
		var on := _sel == i
		if on:
			draw_rect(Rect2(x0 - 14, y - 24, rx - x0 + 14, _row_h - 2), Color(UIStyle.GOLD, 0.07 * ra))
		var col := UIStyle.GOLD if on else Color(WHITE, 0.85)
		var nw := _t(Vector2(x0, y), str(Data.goods[g]["name"]).to_upper(), ROW, Color(col, ra), on)
		var bp := Career.buy_price(station_id, g)
		var sp := Career.sell_price(station_id, g)
		var ptxt := Career.fmt(bp) if bp == sp else "%s / %s" % [Career.fmt(bp), Career.fmt(sp)]
		# The price's colour says it: green surplus (cheap), red scarce (dear), white fair.
		var f := float(Career.price(station_id, g)) / maxf(1.0, float(Data.goods[g]["base"]))
		var pc: Color = UIStyle.GREEN if f < 0.9 else (RED if f > 1.1 else WHITE)
		_t(Vector2(c_price, y), ptxt, ROW, Color(pc, ra), on, true)
		var best: Array = rows[g][0]
		var m: int = rows[g][1]
		if best[0] == station_id:
			_t(Vector2(c_take, y), "SELL HERE", 24, Color(UIStyle.GREEN, ra))
		elif best[0] != "":
			_t(Vector2(c_take, y), UIStyle.fit(Data.font_talk, str(Data.stations[best[0]]["nick"]).to_upper(), 24, c_margin - c_take - 80.0), 24, Color(Neon.color("places"), ra * 0.9))
			_t(Vector2(c_margin, y), "%s%s" % ["+" if m >= 0 else "", Career.fmt(m)], 24, Color(UIStyle.GREEN if m > 0 else RED, ra), false, true)
		var owned: int = Career.cargo.get(g, 0)
		# Under HOLD, right-aligned: yours in green, then cargo you're hauling for a
		# job in cyan (the job colour), so it's never mistaken for yours.
		var job: int = Career.job_cargo.get(g, 0)
		var hx := c_hold
		if job > 0:
			hx -= _t(Vector2(hx, y), "%d JOB" % job, 24, Color(UIStyle.CYAN, ra), false, true) + 12.0
		if owned > 0:
			_t(Vector2(hx, y), str(owned), 24, Color(UIStyle.GREEN, ra), false, true)
	# What the last sale made you, at the end of the bottom bar where you sold.
	for p in _pops:
		var t: float = p[3]
		var pa := clampf(2.0 - t * 1.1, 0.0, 1.0)
		_t(Vector2(_pop_x, size.y - 44.0 - t * 14.0), p[0], 24, Color(p[1], pa), true)


## The Charter account and the station's other notices, one line.
func _draw_acts(x0: float) -> void:
	var a := _flick(12)
	var has := false
	for i in _items.size():
		var it: Dictionary = _items[i]
		if it["kind"] != "act":
			continue
		has = true
		var on := i == _sel
		var r: Rect2 = it["rect"]
		var p := Vector2(r.position.x + 4, r.position.y + 22)
		var col: Color = OFF if not it["on"] else (UIStyle.GOLD if on else it.get("tint", WHITE))
		_t(p, str(it["text"]).to_upper(), ACT, Color(col, a), on and it["on"])
		if on:
			draw_line(Vector2(r.position.x + 4, r.end.y), Vector2(r.end.x - 4, r.end.y), Color(UIStyle.GOLD, a * 0.8), 2.0)
	if has:
		if _tab != "loan":
			_tracked(Vector2(x0, _acts_y), "NOTICES", SEC, Color(DIM, a), 7.0)


func _draw_comms() -> void:
	if _log.is_empty():
		return
	var who := str(_log[-1][0])
	var top := _comms_text.position.y
	var r := Rect2(Vector2(70, top - 26), Vector2(80, 96))
	UIStyle.draw_id_photo(self, r, Data.portrait_for(who), "", who.hash(), who)
	draw_rect(r.grow(6), Color(UIStyle.GOLD, 0.15), false, 4.0)
	draw_rect(r.grow(6), Color(UIStyle.GOLD, 0.6), false, 1.0)
	_tracked(Vector2(170, top - 10), who.to_upper(), 22, UIStyle.GOLD, 4.0)


## The bottom bar: what you can do with what's picked, then the keys.
## On a good: SELL ALL and FILL HOLD as buttons, with the tons they'd move.
func _draw_hints(x0: float) -> void:
	_hint_rects.clear()
	_sub_rects.clear()
	var a := _flick(12)
	var f: Font = Data.font_talk
	var hx := x0
	var hy := size.y - 44.0
	var it: Dictionary = _items[_sel] if _sel < _items.size() else {}
	if it.get("kind", "") == "good":
		var g: String = it["good"]
		var owned: int = Career.cargo.get(g, 0)
		var bp := Career.buy_price(station_id, g)
		var can_fill := mini(Career.cargo_free(), Career.credits / maxi(1, bp))
		# Two plain groups: SELL 1 / 10 / ALL, BUY 1 / 10 / FILL. Tons on the big ones.
		var groups := [["SELL", -1, owned, [["1", 1], ["10", 10], ["ALL %d T" % owned, 9999]]],
			["BUY", 1, can_fill, [["1", 1], ["10", 10], ["FILL %d T" % can_fill, 9999]]]]
		for grp in groups:
			hx += _t(Vector2(hx, hy), grp[0], HINT, Color(WHITE, a * 0.85)) + 12.0
			for b in grp[3]:
				var ok: bool = grp[2] >= mini(b[1], 1) and grp[2] > 0
				var w := f.get_string_size(b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT).x
				var r := Rect2(hx, hy - 24, w + 22, 34)
				var col: Color = UIStyle.GOLD if ok else OFF
				var hot := r.has_point(get_local_mouse_position())
				draw_rect(r, Color(col, (0.24 if hot and ok else 0.1) * a))
				draw_rect(r, Color(col, 0.8 * a), false, 1.5)
				draw_string(f, Vector2(hx + 11, hy), b[0], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT, Color(col, a))
				_sub_rects.append([r, grp[1], b[1]])
				hx += r.size.x + 8.0
			hx += 30.0
		_pop_x = hx - 10.0
	else:
		# Nothing to trade picked yet: say how.
		var hint := {"market": "CLICK A GOOD TO BUY OR SELL", "jobs": "CLICK A JOB TO OPEN IT", "fit": "< > SHIP" if _yard.fit_ships().size() > 1 else ""}.get(_tab, "") as String
		if hint != "":
			_t(Vector2(hx, hy), hint, HINT, Color(DIM, a))
	# The keys, pinned right.
	var hs := [["F", "UNDOCK", func(): main.undock()]]
	if it.get("kind", "") == "job":
		hs = [["CLICK", "CLOSE" if it["card"]["key"] == _open_job else "OPEN", Callable()], ["F", "UNDOCK", func(): main.undock()]]
	elif it.get("kind", "") == "act":
		hs = [["CLICK", "PAY" if _tab == "loan" else "OPEN", Callable()], ["F", "UNDOCK", func(): main.undock()]]
	var total := 0.0
	for h in hs:
		total += f.get_string_size(h[0] + "  " + h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT).x + 40.0
	hx = maxf(hx, size.x - 60.0 - total + 40.0)
	for h in hs:
		var kw := f.get_string_size(h[0] + "  ", HORIZONTAL_ALIGNMENT_LEFT, -1, HINT).x
		var vw := f.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT).x
		draw_string(f, Vector2(hx, hy), h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT, Color(UIStyle.GOLD, a))
		draw_string(f, Vector2(hx + kw, hy), h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, HINT, Color(DIM, a))
		if h[2].is_valid():
			_hint_rects.append([Rect2(hx - 6, hy - 22, kw + vw + 12, 30), h[2]])
		hx += kw + vw + 40.0
