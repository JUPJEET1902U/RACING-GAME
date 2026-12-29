extends SceneTree
func _initialize():
	var notices=FileAccess.open("res://web/NOTICES.txt",FileAccess.WRITE)
	notices.store_line("Veloce Riviera   /   Third-party software and fonts\n")
	for name_ in ["barlow","barlowcondensed","unbounded"]:
		notices.store_line(FileAccess.get_file_as_string("res://fonts/"+name_+"-OFL.txt"))
	notices.store_line("Godot Engine "+Engine.get_version_info().string+"\n")
	notices.store_line(Engine.get_license_text())
	for item in Engine.get_copyright_info():
		notices.store_line(item.name)
		for part in item.parts:
			notices.store_line("\n".join(part.copyright))
			notices.store_line("License  "+part.license+"\n")
	var licenses=Engine.get_license_info()
	for id in licenses:
		notices.store_line(id+"\n"+licenses[id]+"\n")
	notices.close()
	quit()
