class_name RuntimeLoadTiming
extends RefCounted

static var _started_usec := 0
static var _marks: Dictionary = {}


static func begin() -> void:
	_started_usec = Time.get_ticks_usec()
	_marks.clear()
	mark("T_START_CLICK")


static func mark(stage: String) -> void:
	if _started_usec <= 0:
		return
	var elapsed_ms := float(Time.get_ticks_usec() - _started_usec) / 1000.0
	_marks[stage] = elapsed_ms
	print("RUNTIME_LOAD_TIMING stage=%s elapsed_ms=%.3f" % [stage, elapsed_ms])


static func summary() -> Dictionary:
	return _marks.duplicate()
