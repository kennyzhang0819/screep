class_name Sim
extends RefCounted
## Whole game state and a fixed 60 Hz tick. No Node, scene or rendering code here.

const TICK_HZ := 60

var tick := 0
var money := 300
var lives := 10
var rng := RandomNumberGenerator.new()


func _init(seed_value: int = 1) -> void:
	rng.seed = seed_value


func step() -> void:
	tick += 1
