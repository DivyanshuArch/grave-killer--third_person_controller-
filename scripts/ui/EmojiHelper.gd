class_name EmojiHelper
extends Node

const EMOJI_MAP = {
	":skull:": "res://assets/icons/ui/skull.svg",
	"💀": "res://assets/icons/ui/skull.svg",
	"☠": "res://assets/icons/ui/skull.svg",
	":crown:": "res://assets/icons/ui/crown.svg",
	"👑": "res://assets/icons/ui/crown.svg",
	":warning:": "res://assets/icons/ui/warning.svg",
	"⚠️": "res://assets/icons/ui/warning.svg",
	"⚠": "res://assets/icons/ui/warning.svg",
	":bomb:": "res://assets/icons/ui/bomb.svg",
	"💣": "res://assets/icons/ui/bomb.svg",
	":zap:": "res://assets/icons/ui/zap.svg",
	"⚡": "res://assets/icons/ui/zap.svg",
	":magnet:": "res://assets/icons/ui/magnet.svg",
	"🧲": "res://assets/icons/ui/magnet.svg",
	":timer:": "res://assets/icons/ui/timer.svg",
	"⏱️": "res://assets/icons/ui/timer.svg",
	"⏱": "res://assets/icons/ui/timer.svg",
	":hourglass:": "res://assets/icons/ui/hourglass.svg",
	"⏳": "res://assets/icons/ui/hourglass.svg",
	":shield:": "res://assets/icons/ui/shield.svg",
	"🛡️": "res://assets/icons/ui/shield.svg",
	"🛡": "res://assets/icons/ui/shield.svg",
	":fire:": "res://assets/icons/ui/fire.svg",
	"🔥": "res://assets/icons/ui/fire.svg",
	":snowflake:": "res://assets/icons/ui/snowflake.svg",
	"❄️": "res://assets/icons/ui/snowflake.svg",
	"❄": "res://assets/icons/ui/snowflake.svg",
	":nuke:": "res://assets/icons/ui/nuke.svg",
	"☢️": "res://assets/icons/ui/nuke.svg",
	"☢": "res://assets/icons/ui/nuke.svg",
	":robot:": "res://assets/icons/ui/robot.svg",
	"🤖": "res://assets/icons/ui/robot.svg",
	":gold:": "res://assets/icons/ui/gold.svg",
	"💰": "res://assets/icons/ui/gold.svg",
	":heart:": "res://assets/icons/ui/heart.svg",
	"❤️": "res://assets/icons/ui/heart.svg",
	"❤": "res://assets/icons/ui/heart.svg",
	":package:": "res://assets/icons/ui/package.svg",
	"📦": "res://assets/icons/ui/package.svg",
	":boot:": "res://assets/icons/ui/boot.svg",
	"👟": "res://assets/icons/ui/boot.svg",
	":store:": "res://assets/icons/ui/store.svg",
	"🏪": "res://assets/icons/ui/store.svg",
	":star:": "res://assets/icons/ui/star.svg",
	"★": "res://assets/icons/ui/star.svg",
	":plus:": "res://assets/icons/ui/plus.svg",
	"➕": "res://assets/icons/ui/plus.svg",
	":close:": "res://assets/icons/ui/close.svg",
	"✕": "res://assets/icons/ui/close.svg"
}

static func get_icon_path_for_emoji(emoji_str: String) -> String:
	for key in EMOJI_MAP:
		if emoji_str.contains(key):
			return EMOJI_MAP[key]
	return ""

static func get_texture_for_emoji(emoji_str: String) -> Texture2D:
	var path = get_icon_path_for_emoji(emoji_str)
	if path != "":
		return load(path) as Texture2D
	return null

static func emoji_to_bbcode(text: String, icon_size: int = 24) -> String:
	var result = text
	for key in EMOJI_MAP:
		if result.contains(key):
			var img_tag = "[img width=%d height=%d]%s[/img]" % [icon_size, icon_size, EMOJI_MAP[key]]
			result = result.replace(key, img_tag)
	return result
