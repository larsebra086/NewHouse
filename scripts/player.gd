## Spilleren til fots: gå med WASD, løp med Shift, hopp med mellomrom og se rundt med musen.
class_name Spiller
extends CharacterBody3D

@export var gangfart := 1.4 # m/s, vanlig gange
@export var lopefart := 5.0 # m/s
@export var hoppfart := 3.5 # m/s oppover ved hopp
@export var akselerasjon := 10.0 # hvor raskt farten følger ønsket fart
@export var musefolsomhet := 0.002 # radianer per piksel

## Ønsket retning kan settes direkte i tester. Ellers leses den fra tastaturet.
var styring_overstyrt := false
var onsket_retning := Vector2.ZERO
var onsker_lop := false
var onsker_hopp := false

@onready var hode: Node3D = $Hode

var _tyngde: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("slipp_mus"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		snu(event.relative)


## Snur kroppen sidelengs og hodet opp og ned. Hodet kan ikke vippe forbi rett opp eller ned.
func snu(relativ: Vector2) -> void:
	rotate_y(-relativ.x * musefolsomhet)
	hode.rotation.x = clampf(hode.rotation.x - relativ.y * musefolsomhet, deg_to_rad(-89), deg_to_rad(89))


func _physics_process(delta: float) -> void:
	if not styring_overstyrt:
		onsket_retning = Input.get_vector("flytt_venstre", "flytt_hoyre", "flytt_frem", "flytt_bak")
		onsker_lop = Input.is_action_pressed("lop")
		onsker_hopp = Input.is_action_just_pressed("hopp")

	if not is_on_floor():
		velocity.y -= _tyngde * delta
	elif onsker_hopp:
		velocity.y = hoppfart

	var fart := lopefart if onsker_lop else gangfart
	var retning := (transform.basis * Vector3(onsket_retning.x, 0, onsket_retning.y)).normalized()
	var mal := retning * fart
	var vekt := clampf(akselerasjon * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, mal.x, vekt)
	velocity.z = lerpf(velocity.z, mal.z, vekt)

	move_and_slide()
	if styring_overstyrt:
		onsker_hopp = false
