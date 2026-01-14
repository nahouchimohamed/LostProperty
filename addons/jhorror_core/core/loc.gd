class_name JHLoc
## Text lookup helpers. All player-facing text comes from a CSV translation file
## (columns: key, en, ja), imported by Godot. Use tr(key) for the player's language;
## use JHLoc.ja(key) / JHLoc.en(key) when both languages are shown at once.


static func in_locale(key: StringName, locale: String) -> String:
	if key == &"":
		return ""
	# The main translation domain holds every CSV (core and game); ask it in that locale.
	var d := TranslationServer.get_or_add_domain(&"")
	var prev := d.get_locale_override()
	d.set_locale_override(locale)
	var s := String(d.translate(key))
	d.set_locale_override(prev)
	return s if s != "" else String(key)


static func en(key: StringName) -> String:
	return in_locale(key, "en")


static func ja(key: StringName) -> String:
	return in_locale(key, "ja")


## Text in the player's reading language (English for this template's games).
static func text(key: StringName) -> String:
	return en(key)
