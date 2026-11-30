extends Node
@warning_ignore_start("unused_signal")

signal pixel_perfect_requested(node: Node, group_name: String) # PixelPerfectLayer mete el nodo en su viewport
signal max_health_updated(max_health: int)
signal health_updated(current_health: int)
signal level_completed
signal princess_rescued
signal player_died
signal player_fell
signal hazard_respawn
signal player_teleported
signal energy_updated(current_energy: int)
signal camera_shake_requested(strength: float, duration: float)
signal camera_freeze_requested
signal enemy_killed
