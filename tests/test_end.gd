class_name TestEnd
extends RefCounted
## The shared ending of every test: goes quiet, prints the result and quits.


## Only true counts as a pass: a failed assert ends a test's _run early without a result.
static func finish(test: Node, test_name: String, passed: Variant) -> void:
	var tree: SceneTree = test.get_tree()
	Sfx.stop_all()
	# Stopped sounds are let go by the audio thread, which runs in real time.
	for i: int in 6:
		OS.delay_msec(20)
		await tree.process_frame
	if passed is bool and passed:
		print("%s PASSED" % test_name)
		tree.quit()
	else:
		print("%s FAILED" % test_name)
		tree.quit(1)
