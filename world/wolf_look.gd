## How a wolf looks: fur made of shells (shaders/fur_shell.gdshader) over the body, coloured by
## the model's vertex colours or texture and tinted per wolf (grey, darker, more tawny).
class_name WolfLook
extends RefCounted

const SHELLS := 10
const FUR_LENGTH := 0.035

static func apply(model: Node, fur: Color, shells := SHELLS) -> void:
	var shader := load("res://shaders/fur_shell.gdshader") as Shader
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var tex: Texture2D = null
			var src := mi.mesh.surface_get_material(s)
			if src is BaseMaterial3D:
				tex = (src as BaseMaterial3D).albedo_texture
			var first: ShaderMaterial = null
			var prev: ShaderMaterial = null
			for i in shells + 1:
				var m := ShaderMaterial.new()
				m.shader = shader
				m.set_shader_parameter("tint", fur)
				m.set_shader_parameter("shell", float(i) / float(shells))
				# A model with painted fur needs only a short fuzz at its edges.
				m.set_shader_parameter("fur_length", FUR_LENGTH * (0.55 if tex != null else 1.0))
				m.set_shader_parameter("use_tex", tex != null)
				if tex != null:
					m.set_shader_parameter("albedo_tex", tex)
				if prev == null:
					first = m
				else:
					prev.next_pass = m
				prev = m
			mi.set_surface_override_material(s, first)
