class_name BlastEars
extends Node
## What a blast close by does to the ears: for a second everything else is heard dull, with a thin
## ring, and then it comes back. The blast's own bus is left alone, so the bang itself stays sharp.

const DULLED: Array[StringName] = [&"World", &"Weapons", &"Voices"]
## Low-pass at its dullest, in Hz, and in the clear.
const DULL_HZ := 650.0
const CLEAR_HZ := 20000.0
## Seconds from dull back to clear.
const RECOVER := 1.6

var _filters: Array[AudioEffectLowPassFilter] = []
## 1 just hit, 0 clear.
var _left := 0.0
var _strength := 0.0


func _ready() -> void:
	for name_ in DULLED:
		var filter := AudioEffectLowPassFilter.new()
		filter.cutoff_hz = CLEAR_HZ
		var bus := AudioServer.get_bus_index(name_)
		AudioServer.add_bus_effect(bus, filter)
		_filters.append(filter)
		_switch(filter, name_, false)
	set_process(false)


func _exit_tree() -> void:
	for i in _filters.size():
		var bus := AudioServer.get_bus_index(DULLED[i])
		for k in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, k) == _filters[i]:
				AudioServer.remove_bus_effect(bus, k)


## strength 0 to 1: how close it was.
func hit(strength: float) -> void:
	_strength = maxf(strength, _strength * _left)
	_left = 1.0
	for i in _filters.size():
		_switch(_filters[i], DULLED[i], true)
	set_process(true)


## How dull it is now, 0 to 1, for tests.
func dullness() -> float:
	return _strength * _left


func _process(delta: float) -> void:
	_left = maxf(_left - delta / RECOVER, 0.0)
	# Stays dull for a moment, then clears faster and faster.
	var share := _strength * minf(_left * 1.5, 1.0)
	for filter in _filters:
		filter.cutoff_hz = CLEAR_HZ * pow(DULL_HZ / CLEAR_HZ, share)
	if _left <= 0.0:
		for i in _filters.size():
			_switch(_filters[i], DULLED[i], false)
		set_process(false)


func _switch(filter: AudioEffect, name_: StringName, on: bool) -> void:
	var bus := AudioServer.get_bus_index(name_)
	for k in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, k) == filter:
			AudioServer.set_bus_effect_enabled(bus, k, on)
