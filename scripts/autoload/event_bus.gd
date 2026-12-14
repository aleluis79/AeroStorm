## Global signal bus. Scenes and systems talk through these signals so no
## scene needs a direct reference to another.
extends Node

signal enemy_killed(points: int, world_position: Vector2, enemy_type: String)
signal enemy_hit(enemy: Node2D)
signal player_shot_fired()
signal player_hit()
signal player_died()
signal bomb_fired()
signal pickup_collected(kind: String)
signal boss_spawned(boss: Node)
signal boss_phase_changed(phase: int)
signal boss_defeated()
signal stage_started(stage: int)
signal stage_cleared(stage: int)
signal game_over(final_score: int)
signal chain_broken()