class_name JHLoc
## Text lookup helpers. All player-facing text comes from a CSV translation file
## (columns: key, en, ja), imported by Godot. Use tr(key) for the player's language;
## use JHLoc.ja(key) / JHLoc.en(key) when both languages are shown at once.


static func in_locale(key: StringName, locale: String) -> String:
	if key == &"":
		return ""
	var t := TranslationServer.get_translation_object(locale)
	if t == null:
		return String(key)
	var s := String(t.get_message(key))
	return s if s != "" else String(key)


static func en(key: StringName) -> String:
	return in_locale(key, "en")


static func ja(key: StringName) -> String:
	return in_locale(key, "ja")


## Text in the player's reading language (English for this template's games).
static func text(key: StringName) -> String:
	return en(key)
