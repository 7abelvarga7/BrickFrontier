class_name WorldEvents
extends RefCounted

signal cell_removed(chunk:Vector2i, id:String)
signal structure_damaged(chunk:Vector2i, id:String, stress:float)
signal structure_collapsed(chunk:Vector2i, ids:Array)
signal road_segment_broken(position:Vector3)
signal tree_toppled(position:Vector3)
signal brick_placed(cell:Vector3i)
signal brick_painted(cell:Vector3i, color:Color)
signal time_of_day_changed(time:float)
signal weather_changed(mode:int)
signal chunk_loaded(chunk:Vector2i)
signal chunk_unloaded(chunk:Vector2i)
