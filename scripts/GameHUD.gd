class_name GameHUD
extends CanvasLayer

var hex_grid: Node = null

func _ready() -> void:
	# Find GameWorld2D (can be sibling or in SubViewport)
	_find_hex_grid()
	if hex_grid == null:
		push_error("GameHUD: Could not find HexGrid")
		return
	_setup_hud()


func _find_hex_grid() -> void:
	# Try parent (sibling GameWorld2D)
	var parent: Node = get_parent()
	if parent != null:
		var gw: Node = parent.get_node_or_null("GameWorld2D")
		if gw != null:
			var hg: Node = gw.get_node_or_null("HexGrid")
			if hg != null:
				hex_grid = hg
				return
	# Try root
	var root: Node = get_tree().root
	var world: Node = root.get_node_or_null("GameWorld2D")
	if world != null:
		hex_grid = world.get_node_or_null("HexGrid")
		return
	# Try SubViewport path
	var viewport: Node = get_node_or_null("/root/TabletopViewPrototype/MapViewport/GameWorld2D/HexGrid")
	if viewport != null:
		hex_grid = viewport
		return


func _setup_hud() -> void:
	if hex_grid == null or not hex_grid.has_method("get_turn_label"):
		return
	# Currently stub — HexGrid.gd still owns all UI creation from _create_minimal_ui
	# In future rounds this will host the resource bar, buttons, etc.
	pass
