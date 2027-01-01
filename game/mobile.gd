extends RefCounted
## Cached phone/tablet check, matching ui/touch.gd wanted().
## Desktop builds and headless tests (without --touch) stay unchanged.

static var _checked := false
static var _is_mobile := false


static func on() -> bool:
	if not _checked:
		_checked = true
		if "--touch" in OS.get_cmdline_user_args():
			_is_mobile = true
		elif OS.has_feature("web"):
			var win := JavaScriptBridge.get_interface("window")
			_is_mobile = win != null and win.veilMobile == true
		else:
			_is_mobile = OS.has_feature("mobile")
	return _is_mobile
