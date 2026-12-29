extends Node
## What is free, what is still boarded up, and what somebody has bought. It is there from the start under the name Shop.
##
## Two ways of working:
##  - trial: there is no App ID in the project settings (shop/meta_app_id). Tickets cost nothing. They are remembered on the headset all the same,
##    so everything can be tried the way it will be.
##  - the real thing: with an App ID and the Godot Meta Toolkit in the project, Meta's own store says what is owned, shows its own prices and takes the money.
## How to get from one to the other stands in README.md under "Selling it".

signal changed(episodes: Array)          # these have just been opened

const FREE: Array[String] = ["cold_storage", "warning_light"]
const PACKS := {
	"scream_pack_deep_water_storms": {"price": "$2.99", "of": ["slack_water", "it_never_rains"]},
	"scream_pack_bugs_snakes": {"price": "$2.99", "of": ["no_vacancy", "dont_let_it_rattle_you"]},
	"scream_pack_needles_holes": {"price": "$2.99", "of": ["eye_of_the_needle", "hole_in_one"]},
	"scream_pack_birds_dark": {"price": "$2.99", "of": ["birds_of_a_feather", "meet_your_match"]},
}
const ALL := "scream_everything"         # and whatever comes later
const ALL_PRICE := "$9.99"
const KEPT := "user://tickets.cfg"
enum { BOUGHT, NOT_BOUGHT, NO_ANSWER }

var trial := true
var _app := ""
var _own := {}
var _price := {}
var _store: Object                       # MetaPlatformSDK, once it has answered

func _ready() -> void:
	_app = str(ProjectSettings.get_setting("shop/meta_app_id", "")).strip_edges(); trial = _app == ""; _recall()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--owned="): _forget = true; _own.clear(); for s in a.trim_prefix("--owned=").split(",", false): _own[ALL if s == "all" else s] = true          # when testing
	if not trial: _wake_store()

## episode is the name of its folder.
func locked(episode: String) -> bool:
	if episode in FREE or _own.has(ALL): return false
	var s := pack_of(episode); return s == "" or not _own.has(s)

func pack_of(episode: String) -> String:
	for s: String in PACKS: if episode in PACKS[s]["of"]: return s
	return ""

func price(sku: String) -> String: return _price.get(sku, ALL_PRICE if sku == ALL else PACKS.get(sku, {}).get("price", ""))

## Returns when it is settled one way or the other.
func buy(sku: String) -> int:
	if trial: await get_tree().create_timer(.7).timeout; _have(sku); return BOUGHT
	if _store == null: await _wake_store()
	if _store == null: return NO_ANSWER
	var m = await _store.iap_launch_checkout_flow_async(sku).completed
	if m.is_error():
		if await _ask_what_is_owned() and _own.has(sku): return BOUGHT          # it was yours already
		push_warning("checkout: " + str(m.error.message)); return NO_ANSWER
	var got = m.get_purchase()
	if got == null or got.sku != sku: return NOT_BOUGHT                         # changed your mind: the store sends an empty one
	_have(sku); return BOUGHT

func _have(sku: String) -> void:
	var was := {}; for s in PACKS: for e in PACKS[s]["of"]: was[e] = locked(e)
	_own[sku] = true; _remember(); changed.emit(was.keys().filter(func(e): return was[e] and not locked(e)))

# ---------------------------------------------------------------- the store

var _asking := false
func _wake_store() -> void:
	if _asking or not Engine.has_singleton("MetaPlatformSDK"): return
	_asking = true; var s := Engine.get_singleton("MetaPlatformSDK"); var m = await s.initialize_platform_async(_app).completed
	if not m.is_error(): m = await s.entitlement_get_is_viewer_entitled_async().completed
	if m.is_error(): push_warning("the store: " + str(m.error.message)); _asking = false; return
	_store = s; _asking = false
	await _ask_what_is_owned(); await _ask_prices()

## What the store says counts, also when something has been given back. Without a line to it, the headset's own copy of the list does.
func _ask_what_is_owned() -> bool:
	var m = await _store.iap_get_viewer_purchases_async().completed
	if m.is_error(): m = await _store.iap_get_viewer_purchases_durable_cache_async().completed
	if m.is_error(): return false
	var had := _own.duplicate(); var was := {}; for s in PACKS: for e in PACKS[s]["of"]: was[e] = locked(e)
	var now := {}; var a = m.get_purchase_array()
	while a != null:
		for i in a.size(): now[a.get_element(i).sku] = true
		if not a.has_next_page(): break
		m = await _store.iap_get_next_purchase_array_page_async(a).completed; if m.is_error(): return false
		a = m.get_purchase_array()
	_own = now
	if now != had: _remember(); var open := was.keys().filter(func(e): return was[e] and not locked(e)); if not open.is_empty(): changed.emit(open)
	return true

func _ask_prices() -> void:
	var m = await _store.iap_get_products_by_sku_async(PackedStringArray(PACKS.keys() + [ALL])).completed
	if m.is_error(): return
	var a = m.get_product_array(); if a == null: return
	for i in a.size(): var q = a.get_element(i); if q.formatted_price != "": _price[q.sku] = q.formatted_price

# ---------------------------------------------------------------- what the headset remembers

## A ticket from a trial is worth nothing in the real thing.
func _recall() -> void:
	var c := ConfigFile.new(); if c.load(KEPT) != OK or c.get_value("tickets", "app", "") != _app: return
	for s in c.get_value("tickets", "own", []): _own[s] = true
var _forget := false                      # a test leaves nothing behind
func _remember() -> void:
	if _forget: return
	var c := ConfigFile.new(); c.set_value("tickets", "app", _app); c.set_value("tickets", "own", _own.keys()); c.save(KEPT)
