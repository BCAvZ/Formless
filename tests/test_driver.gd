# tests/test_driver.gd
# Finds every suite in tests/suites/, runs each test_* method, prints a
# summary and quits with exit code 1 if anything failed.
extends Node

const SUITES_DIR = "res://tests/suites/"


func _ready() -> void:
	await get_tree().process_frame
	var filter := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		filter = args[0]

	var total_checks := 0
	var all_failures: Array[String] = []
	var ran := 0

	var files := DirAccess.get_files_at(SUITES_DIR)
	files.sort()
	for f in files:
		if not f.ends_with(".gd"):
			continue
		var script = load(SUITES_DIR + f)
		if script == null or not script.can_instantiate():
			all_failures.append("%s: suite failed to load (parse error?)" % f)
			print("BROKEN SUITE ", f)
			continue
		var suite: TestBase = script.new()
		add_child(suite)
		for m in suite.get_method_list():
			var mname: String = m["name"]
			if not mname.begins_with("test_"):
				continue
			if filter != "" and not (f + ":" + mname).contains(filter):
				continue
			print("RUN  %s:%s" % [f, mname])
			suite.current_test = f + ":" + mname
			suite.reset_game()
			suite.release_all()
			var before := suite.failures.size()
			await suite.call(mname)
			suite.release_all()
			ran += 1
			print("  %s" % ("ok" if suite.failures.size() == before else "FAILED"))
		total_checks += suite.checks
		all_failures.append_array(suite.failures)
		suite.queue_free()

	print("\n==== %d tests, %d checks, %d failures ====" % [ran, total_checks, all_failures.size()])
	for fail in all_failures:
		print("  - ", fail)
	get_tree().quit(1 if all_failures.size() > 0 else 0)
