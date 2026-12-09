class_name AdsProvider
extends Node
## SDK-agnostic ad provider interface. AdsManager talks only to this, so the
## ad network can be swapped without touching gameplay.
##
## Contract:
##  - load_*() starts loading; emit loaded(kind) or load_failed(kind, reason).
##  - show_rewarded(token): emit earned(token) ONLY when the network confirms the
##    user completed the ad, then closed("rewarded"). A failed show emits
##    show_failed("rewarded", reason) and never earned().
##  - show_interstitial(): emit closed("interstitial") or show_failed(...).

signal loaded(kind: String)
signal load_failed(kind: String, reason: String)
signal earned(token: String)
signal closed(kind: String)
signal show_failed(kind: String, reason: String)

var units := {}          # {"rewarded": id, "interstitial": id}
var personalized := false


func provider_name() -> String:
	return "none"


func initialize(_units: Dictionary, _personalized: bool) -> void:
	units = _units
	personalized = _personalized


func is_available() -> bool:
	return false


func load_ad(kind: String) -> void:
	load_failed.emit(kind, "no provider")


func is_ready(_kind: String) -> bool:
	return false


func show_rewarded(_token: String) -> void:
	show_failed.emit("rewarded", "no provider")


func show_interstitial() -> void:
	show_failed.emit("interstitial", "no provider")


## Consent (UMP on real devices). Returns via callback: "obtained" |
## "not_required" | "required" | "unknown".
func request_consent(done: Callable) -> void:
	done.call("not_required")


func can_show_privacy_options() -> bool:
	return false


func show_privacy_options(done: Callable) -> void:
	done.call()
