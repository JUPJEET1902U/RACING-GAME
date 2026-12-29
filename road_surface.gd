extends RefCounted

func make(fast: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://sprint.gdshader") if fast else preload("res://asphalt.gdshader")
	material.set_shader_parameter("grain", preload("res://asphalt_grain.png"))
	if not fast:
		material.set_shader_parameter("wear", preload("res://asphalt_wear.png"))
	return material
