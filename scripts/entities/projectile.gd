class_name GameProjectile
extends Node2D

var vel: Vector2 = Vector2.ZERO
var dmg: float = 12.0
var from_player: bool = true
var color: Color = Color("#ffe57d")
var life: float = 1.4
var poison: bool = false
var radius: float = 4.0

var _world: Node = null

func setup(p_world: Node, start: Vector2, dir: Vector2, speed: float, p_dmg: float, p_from_player: bool, p_color: Color, p_poison: bool = false) -> void:
	_world = p_world
	global_position = start
	vel = dir.normalized() * speed
	dmg = p_dmg
	from_player = p_from_player
	color = p_color
	poison = p_poison

func _process(delta: float) -> void:
	life -= delta
	if life <= 0.0:
		queue_free()
		return
	global_position += vel * delta
	queue_redraw()
	if _world == null:
		return
	if from_player:
		var hit_enemy: Node = _world.check_projectile_hit_enemy(global_position, radius + 10.0)
		if hit_enemy != null:
			hit_enemy.take_damage(dmg, vel.normalized() * 65.0, false)
			queue_free()
			return
	else:
		var player: Node2D = _world.player
		if player != null and player.global_position.distance_to(global_position) < radius + 11.0:
			player.take_damage(dmg, poison, false)
			queue_free()
			return

func _draw() -> void:
	draw_circle(Vector2.ZERO, radius + 1.5, Color(color.r, color.g, color.b, 0.35))
	draw_circle(Vector2.ZERO, radius, color)
	draw_circle(Vector2.ZERO, radius * 0.45, Color(1, 1, 1, 0.9))
