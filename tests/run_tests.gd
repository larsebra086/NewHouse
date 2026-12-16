## Kjører alle tester i tests/unit uten skjerm:
## godot --headless --path . --script res://tests/run_tests.gd
extends SceneTree


func _initialize() -> void:
	_kjor.call_deferred()


func _kjor() -> void:
	var antall := 0
	var feilet := 0
	var mappe := "res://tests/unit"
	var filer := Array(DirAccess.get_files_at(mappe)).filter(func(f): return f.begins_with("test_") and f.ends_with(".gd"))
	filer.sort()
	for fil in filer:
		var skript: GDScript = load("%s/%s" % [mappe, fil])
		for metode in skript.get_script_method_list():
			var navn: String = metode.name
			if not navn.begins_with("test_"):
				continue
			var test = skript.new()
			test.tre = self
			await test.call(navn)
			antall += 1
			if test.feil.is_empty():
				print("  ok    %s › %s" % [fil, navn])
			else:
				feilet += 1
				print("  FEIL  %s › %s" % [fil, navn])
				for m in test.feil:
					print("        - " + m)
			if test.has_method("rydd"):
				test.rydd()
	print("\n%d tester, %d feilet" % [antall, feilet])
	quit(1 if feilet > 0 else 0)
