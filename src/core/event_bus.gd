extends Node

# Per-game, main-thread notifications emitted by the committing owner.
signal slot_selected(index: int, slot: Dictionary)
signal edit_committed(planet: int, cells: Array[Vector3i], undo: bool)
signal page_ready(planet: int, page: Vector2i, revision: int)
signal plan_changed(class_id: int, bay: int, stats: Dictionary)
signal vehicle_ready(body: RigidBody3D)
signal planet_changed(previous: int, current: int)
signal thumbnail_ready(part_id: int, color_id: int, texture: Texture2D)
signal landmark_audited(site_id: String, unique_ids: int, instances: int, boxes: int)
