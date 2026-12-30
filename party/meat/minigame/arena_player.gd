extends CharacterBody3D
## A meat puppet in a MEAT PARTY arena minigame. Whoever controls it (the human's own
## machine, or the server for a bot) moves it and sends its position to everyone; the
## server's copy of the game decides who dies. The game (the parent, a MeatArena) says
## which way the floor drags you, whether there is floor under you, and what bots want.

const SPEED := 4.2
const PUSH_RANGE := 1.35
const PUSH_FORCE := 7.5
const PUSH_COOLDOWN := 0.9
const GRAVITY := 22.0

var info: Lobby.PlayerInfo
var ai_difficulty: int
var team := 0

var out := false
var frozen := false
var floor_y := 0.0
var speed_mul := 1.0
var knock := Vector3.ZERO
var vy := 0.0
var falling := false
## the action button held down (synced; for games that use holding)
var holding := false
var _push_cd := 0.0
var _anim := ""
var _lock := 0.0
var _facing := 0.0
## free for a game's own use (a seat, a carried thing...)
var data := {}

@onready var game = get_parent()


func _ready() -> void:
	set_multiplayer_authority(info.addr.peer_id)
	add_to_group("players")
	_play("idle")


func is_mine() -> bool:
	return is_multiplayer_authority()


func _play(anim: String) -> void:
	if anim == _anim:
		return
	_anim = anim
	if has_node("Model"):
		$Model.play_animation(anim)


func _physics_process(dt: float) -> void:
	if not is_mine() or out:
		return
	_push_cd = maxf(0.0, _push_cd - dt)
	_lock = maxf(0.0, _lock - dt)
	var dir := Vector2.ZERO
	var want_push := false
	if not frozen and game.started and not game.finished:
		if info.is_ai():
			var a: Dictionary = game.ai(self, dt)
			dir = a.get("dir", Vector2.ZERO)
			want_push = a.get("push", false)
			holding = a.get("hold", false)
		else:
			var id := info.player_id
			dir = Vector2(Input.get_action_strength("player%d_right" % id) - Input.get_action_strength("player%d_left" % id),
				Input.get_action_strength("player%d_down" % id) - Input.get_action_strength("player%d_up" % id))
			want_push = Input.is_action_just_pressed("player%d_action1" % id)
			holding = Input.is_action_pressed("player%d_action1" % id)
	if dir.length() > 1.0:
		dir = dir.normalized()
	var v: Vector3 = Vector3(dir.x, 0, dir.y) * SPEED * speed_mul * game.speed_of(self)
	if game.started and not game.finished:
		v += game.drift(self)
	v += knock
	knock = knock.move_toward(Vector3.ZERO, 14.0 * dt)
	velocity = Vector3(v.x, 0, v.z)
	move_and_slide()
	position = game.clamp_pos(self, position)
	# the floor: none under you, and you fall
	if not falling and game.started and not game.ground_at(self, position):
		falling = true
		vy = 1.5
	if falling:
		vy -= GRAVITY * dt
		position.y += vy * dt
	else:
		position.y = floor_y + game.height_at(self, position)
	if dir.length() > 0.1:
		_facing = atan2(dir.x, dir.y)
	rotation.y = lerp_angle(rotation.y, _facing, minf(1.0, 14.0 * dt))
	var anim := "jump" if falling else ("run" if dir.length() > 0.1 else "idle")
	if not frozen and _lock <= 0.0:
		_play(anim)
	if want_push and _push_cd <= 0.0:
		_push_cd = game.action_cooldown(self)
		if not game.on_action(self):
			_do_push()
	game.send(_sync.bind(position, rotation.y, _anim, falling, holding))


@rpc("unreliable") func _sync(pos: Vector3, rot: float, anim: String, f: bool, h: bool) -> void:
	holding = h
	if out:
		return
	_lock = maxf(0.0, _lock - 0.016)
	if _lock > 0.0:
		anim = _anim
	position = pos
	rotation.y = rot
	falling = f
	_play(anim)


func _do_push() -> void:
	_act("punch")
	game.send(_pushed_anim)
	var fwd := Vector3(sin(rotation.y), 0, cos(rotation.y))
	for p in game.players:
		if p == self or p.out:
			continue
		var d: Vector3 = p.position - position
		d.y = 0
		if d.length() < PUSH_RANGE and fwd.dot(d.normalized()) > 0.2:
			var imp := d.normalized() * PUSH_FORCE
			game.on_push(self, p)
			if p.is_mine():
				p.shoved(imp)
			else:
				p.shoved.rpc_id(p.info.addr.peer_id, imp)


@rpc("unreliable") func _pushed_anim() -> void:
	_act("punch")


@rpc("any_peer") func shoved(imp: Vector3) -> void:
	knock += imp
	_act("hit")


## a one-off animation that locomotion won't cut off for a moment
func _act(anim: String, hold := 0.45) -> void:
	_anim = ""
	_play(anim)
	_lock = hold


## the server's verdict, on every copy
func die(how: String) -> void:
	out = true
	frozen = true
	velocity = Vector3.ZERO
	if how == "fall":
		var tw := create_tween()
		tw.tween_property(self, "position:y", position.y - 6.0, 0.8)
		tw.tween_callback(hide)
	else:
		_play("death")
