class_name Clip
extends RefCounted
## Reads what the player copied elsewhere, when they press Paste. In a browser
## only the page itself may ask for it, and on a phone there's no other way to
## paste into the game.

## Kept here, or the browser would call something that's gone.
static var _heard: JavaScriptObject


## Hands the text to `then`, "" when there is none. A browser that says no shows
## a box of its own to paste into, with `ask` over it.
static func read(ask: String, then: Callable) -> void:
	if not OS.has_feature("web"):
		then.call(DisplayServer.clipboard_get())
		return
	_heard = JavaScriptBridge.create_callback(func(args: Array) -> void: then.call(str(args[0])))
	JavaScriptBridge.get_interface("window").vrakiPasted = _heard
	JavaScriptBridge.eval("""
		(navigator.clipboard && navigator.clipboard.readText ? navigator.clipboard.readText() : Promise.reject())
			.catch(() => window.prompt(%s) || '')
			.then((text) => window.vrakiPasted(text));
	""" % JSON.stringify(ask), true)
