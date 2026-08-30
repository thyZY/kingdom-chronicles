class_name VisualRectHexMapHelper
extends RefCounted

## Shared valid-cell layout for ordinary pointy-top battle maps.
##
## The runtime still stores and renders axial q/r coordinates.  A map made
## from this helper is a rectangle in screen space because its source grid is
## an odd-r offset rectangle and each row is converted to axial coordinates.
## Keeping the conversion here prevents the editor and future map generators
## from drifting into separate shape rules.

const LAYOUT_ID: String = "odd_r_offset_rectangle"


static func offset_to_axial(col: int, row: int, anchor_q: int = 0, anchor_r: int = 0) -> Vector2i:
	return Vector2i(anchor_q + col - int(floor(float(row) / 2.0)), anchor_r + row)


static func axial_to_offset(q: int, r: int, anchor_q: int = 0, anchor_r: int = 0) -> Vector2i:
	var local_r: int = r - anchor_r
	return Vector2i(q - anchor_q + int(floor(float(local_r) / 2.0)), local_r)


static func rectangular_axial_cells(width: int, height: int, anchor_q: int = 0, anchor_r: int = 0) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for row: int in range(maxi(0, height)):
		for col: int in range(maxi(0, width)):
			cells.append(offset_to_axial(col, row, anchor_q, anchor_r))
	return cells


static func is_in_rectangle(q: int, r: int, width: int, height: int, anchor_q: int = 0, anchor_r: int = 0) -> bool:
	if r < anchor_r or r >= anchor_r + height:
		return false
	var offset: Vector2i = axial_to_offset(q, r, anchor_q, anchor_r)
	return offset.x >= 0 and offset.x < width


static func layout_metadata(width: int, height: int, anchor_q: int = 0, anchor_r: int = 0) -> Dictionary:
	return {
		"valid_cell_layout": LAYOUT_ID,
		"logical_width": width,
		"logical_height": height,
		"layout_anchor_q": anchor_q,
		"layout_anchor_r": anchor_r,
	}
