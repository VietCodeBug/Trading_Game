extends Node
## Preference is local to this installation, separate from the player's saves.

const SETTINGS := "user://language.cfg"
const DEFAULT_LOCALE := "vi"


func _enter_tree() -> void:
	restore()


func restore() -> void:
	var config := ConfigFile.new()
	var locale := DEFAULT_LOCALE
	if config.load(SETTINGS) == OK:
		var saved = config.get_value("language", "locale", DEFAULT_LOCALE)
		if saved is String and saved in TranslationServer.get_loaded_locales():
			locale = saved
	TranslationServer.set_locale(locale)


static func select_locale(locale: String) -> Error:
	if locale not in TranslationServer.get_loaded_locales():
		return ERR_INVALID_PARAMETER
	TranslationServer.set_locale(locale)
	var config := ConfigFile.new()
	config.set_value("language", "locale", locale)
	return config.save(SETTINGS)
