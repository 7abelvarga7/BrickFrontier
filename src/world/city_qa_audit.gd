extends RefCounted

# Headless runs can check counts and memory, but do not render any GPU frames.
static func sample(crowd:Node3D) -> Dictionary:
	var rendered:=DisplayServer.get_name()!="headless"
	var report:Dictionary={
		"citizens":crowd.get("total"),
		"crowd_batches":crowd.get_child_count(),
		"peak_static_bytes":OS.get_static_memory_peak_usage(),
		"renderer":RenderingServer.get_current_rendering_method() if rendered else "headless"
	}
	if rendered:
		report["draw_calls"]=int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		report["fps"]=Engine.get_frames_per_second()
		report["video_bytes"]=int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	return report
