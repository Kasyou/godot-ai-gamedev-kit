class_name WorldNoiseBus
extends Node
## Generic timed world noise bus for Godot 4 stealth / survival AI.
## Records short-lived noise events (pos, radius, kind, source, time) so enemy
## perception systems and tests can share a single decoupled event stream.

signal noise_emitted(event: Dictionary)

@export var radii: Dictionary = {
	"step_crouch": 1.2,
	"step_walk": 4.5,
	"step_run": 12.0,
	"step_heavy": 6.5,
	"step_land": 8.0,
	"tool_loud": 14.0,
	"pry": 10.0,
	"throw": 8.5,
	"drop": 7.0,
	"place": 3.5,
	"break_loud": 16.0,
	"radio": 6.0,
}

@export var event_ttl: float = 1.6
@export var max_events: int = 40

var events: Array[Dictionary] = []
var _clock: float = 0.0
var _next_id: int = 1


func _ready() -> void:
	add_to_group("noise_bus", true)


static func get_bus(host: Node) -> WorldNoiseBus:
	if host == null or not host.is_inside_tree():
		return null
	var n: Node = host.get_tree().get_first_node_in_group("noise_bus")
	if n is WorldNoiseBus:
		return n as WorldNoiseBus
	return null


func radius_for(kind: String) -> float:
	return float(radii.get(kind, 5.0))


func emit_noise(pos: Vector3, radius: float, kind: String, source: String = "player") -> Dictionary:
	_prune()
	var ev: Dictionary = {
		"id": _next_id,
		"pos": pos,
		"radius": maxf(radius, 0.1),
		"kind": kind,
		"source": source,
		"time": _clock,
	}
	_next_id += 1
	events.append(ev)
	while events.size() > max_events:
		events.remove_at(0)
	noise_emitted.emit(ev)
	return ev


func emit_kind(pos: Vector3, kind: String, source: String = "player") -> Dictionary:
	return emit_noise(pos, radius_for(kind), kind, source)


func get_audible_events(listener_pos: Vector3, hearing_scale: float = 1.0) -> Array[Dictionary]:
	_prune()
	var out: Array[Dictionary] = []
	for ev: Dictionary in events:
		var r: float = float(ev["radius"]) * hearing_scale
		var p: Vector3 = ev["pos"] as Vector3
		if listener_pos.distance_squared_to(p) <= r * r:
			out.append(ev)
	return out


func _prune() -> void:
	var keep_from: int = 0
	for i: int in events.size():
		if _clock - float(events[i]["time"]) <= event_ttl:
			keep_from = i
			break
		keep_from = i + 1
	if keep_from > 0:
		events = events.slice(keep_from)


func _physics_process(delta: float) -> void:
	_clock += delta
	_prune()
