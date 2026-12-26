extends Button

# Each language in its own name. English is the source text and has no file in lang/.
const NAMES = {"en":"English","cs":"Čeština","sk":"Slovenčina","de":"Deutsch","fr":"Français","es":"Español","pl":"Polski"}
const SETTINGS = "user://settings.cfg"

func _ready():
	pressed.connect(next)
	# Godot starts in the system language. Only a choice made here overrides it.
	var store = ConfigFile.new()
	if store.load(SETTINGS)==OK:
		TranslationServer.set_locale(store.get_value("player","language",TranslationServer.get_locale()))
	label()

func current():
	var code = TranslationServer.get_locale().get_slice("_",0)
	return code if code in NAMES else "en"

func label():
	text = "L    /    "+NAMES[current()]

func next():
	var codes = NAMES.keys()
	var code = codes[(codes.find(current())+1)%codes.size()]
	TranslationServer.set_locale(code)
	label()
	var store = ConfigFile.new()
	store.set_value("player","language",code)
	store.save(SETTINGS)
