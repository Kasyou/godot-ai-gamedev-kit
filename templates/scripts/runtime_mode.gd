class_name RuntimeMode
extends RefCounted
## Centralized automated / CLI runtime mode detection.
## Replaces divergent hardcoded --smoke-test / --capture-* / headless flag lists
## across subsystems so _ready() never races or clobbers explicit setup().


static func is_smoke_test() -> bool:
	return OS.get_cmdline_user_args().has("--smoke-test")


static func is_capture_arg(arg: String) -> bool:
	## Matches --capture-screenshots and every --capture-* / --capture-...=... flag.
	return arg.begins_with("--capture")


static func is_capture_mode() -> bool:
	for arg: String in OS.get_cmdline_user_args():
		if is_capture_arg(arg):
			return true
	return false


static func is_headless() -> bool:
	return DisplayServer.get_name().to_lower().contains("headless")


static func is_automated() -> bool:
	return is_smoke_test() or is_capture_mode() or is_headless()
