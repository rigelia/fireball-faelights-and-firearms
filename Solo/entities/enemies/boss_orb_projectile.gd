class_name BossOrbProjectile
extends EnemyProjectile

const BOSS_ORB := preload("res://assets/Another Metroidvania Asset Pack Vol. 1 ver. 1.7/Boss/static-vertical-idle-effect sprites/lord_wizard_attack_orb_anim.png")

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	sprite.sprite_frames = _build_sprite_frames(BOSS_ORB, 4, 12.0)
	sprite.play(&"fly")
