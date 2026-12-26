extends SceneTree

# Every text in the scripts needs a translation with the same placeholders in each
# language. The screenshots show whether the translations still fit their screens.
const Language = preload("res://scripts/language.gd")
# Names, protocol strings and node names that stay as they are.
const KEPT = ["DISPATCH_SERVER","Voice","Content-Type: application/json","Dead Letter - ","MeshInstance3D","KITE",
	"%.1f FPS    P95 %.2f ms","SUPERSHOOTER","DEAD","LETTER","KITE   /   ","ROOK   /   ","Q / LB","E / RB","Wreckage","Linux"]
var game
var failed = false

func _initialize():
	call_deferred("run")

func check(condition, message):
	if not condition:
		failed = true
		push_error(message)

func tap(code):
	for pressed in [true,false]:
		var event = InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		Input.parse_input_event(event)
		Input.flush_buffered_events()

func texts():
	var literal = RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var filler = RegEx.create_from_string("%[0-9.]*[sdf]|\\\\n")
	var letters = RegEx.create_from_string("[A-Za-z]{2}")
	var prose = RegEx.create_from_string("[A-Z ]")
	var found = {}
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		for line in FileAccess.get_file_as_string("res://scripts/"+file).split("\n"):
			if line.strip_edges().begins_with("#") or "print(" in line:
				continue
			for hit in literal.search_all(line):
				var text = hit.get_string(1)
				var rest = filler.sub(text,"",true)
				if letters.search(rest) and prose.search(rest) and "://" not in text and text not in KEPT and text not in Language.NAMES.values():
					found[text.c_unescape()] = file
	return found

func placeholders(text):
	return RegEx.create_from_string("%(?:%|[0-9.]*[sdf])").search_all(text).map(func(hit): return hit.get_string())

func catalogues():
	var source = texts()
	check(source.size()>400,"Texts found in the scripts")
	var codes = ["en"]
	for path in ProjectSettings.get_setting("internationalization/locale/translations"):
		var language = load(path)
		var code = language.locale
		codes.append(code)
		for text in source:
			var translated = String(language.get_message(text))
			check(translated!="","%s misses \"%s\" from %s" % [code,text,source[text]])
			check(translated=="" or placeholders(translated)==placeholders(text),"%s changes the placeholders of \"%s\"" % [code,text])
			for letter in translated:
				check(letter in text or ThemeDB.fallback_font.has_char(letter.unicode_at(0)),"No glyph for %s in %s" % [letter,code])
		for text in language.get_message_list():
			check(source.has(String(text)),"%s translates \"%s\", which no script uses" % [code,text])
	codes.sort()
	var offered = Language.NAMES.keys()
	offered.sort()
	check(codes==offered,"The menu offers exactly the translated languages")
	print("Checked ",source.size()," texts in ",codes)

func choice():
	var language = game.feedback.language
	TranslationServer.set_locale("de_AT")
	check(language.current()=="de","A regional system language uses its base language")
	TranslationServer.set_locale("ja")
	check(language.current()=="en" and tr("PAUSED")=="PAUSED","An unknown system language falls back to English")
	TranslationServer.set_locale("en")
	tap(KEY_L)
	check(TranslationServer.get_locale()=="cs" and language.text.ends_with("Čeština") and tr("PAUSED")=="PAUZA","L picks the next language")
	TranslationServer.set_locale("en")
	var restarted = Language.new()
	root.add_child(restarted)
	check(TranslationServer.get_locale()=="cs","The choice survives a restart")
	restarted.free()

func shot(screen):
	await process_frame
	await RenderingServer.frame_post_draw
	var name = "res://build/lang-%s-%s.jpg" % [TranslationServer.get_locale(),screen]
	check(root.get_texture().get_image().save_jpg(name,0.85)==OK,"Save "+name)

func screens():
	game.sector = 0
	game.title_screen()
	await shot("title")
	tap(KEY_G)
	await shot("gear")
	tap(KEY_G)
	tap(KEY_H)
	await shot("arsenal")
	tap(KEY_H)
	tap(KEY_I)
	var pages = game.D.RECORDS.size()+game.D.LETTERS.size()+game.D.BOOK.size()
	for page in [0,game.D.RECORDS.size(),pages,pages+1,pages+2]:
		game.page = page
		await shot("archive%d" % page)
	game.page = 0
	tap(KEY_I)
	tap(KEY_ENTER)
	await physics_frame
	game.set_physics_process(false)
	game.clock = 2.0
	game.position2.x = 8.0
	await shot("start")
	game.position2.x = 8.5
	game.chain = 3
	game.chain_time = 1.0
	game.team.callout = 0.5
	for effect in ["OVERDRIVE","CHILL","CORROSION"]:
		game.effects_active[effect] = 3.0
	await shot("hud")
	game.kit.kills = 1
	game.salvage.drop(game,game.foes[0])
	game.drops.back()[0] = game.position2+game.CHEST
	game.drops.back()[1].position = game.scene.hero.position
	game.scene.swap(true)
	await shot("loot")
	game.scene.swap(false)
	tap(KEY_G)
	await shot("contract")
	tap(KEY_G)
	game.sector = 4
	game.start_level(false)
	game.position2.x = game.finish-10
	game.scene.follow(0,game.position2,true,game.finish)
	await shot("seals")
	game.canyon.seals = 0
	game.duel.attack = game.duel.MARK
	game.duel.warn(game)
	await shot("guard")
	tap(KEY_ESCAPE)
	await shot("pause")
	game.feedback.open()
	await shot("feedback")
	game.feedback.close()
	game.checkpoint = true
	for screen in ["down","perks","end"]:
		game.mode = {"down":game.Mode.DOWN,"perks":game.Mode.TRANSIT,"end":game.Mode.END}[screen]
		await shot(screen)
	game.set_physics_process(true)

func run():
	var settings = FileAccess.get_file_as_bytes(Language.SETTINGS) if FileAccess.file_exists(Language.SETTINGS) else null
	catalogues()
	game = load("res://main.tscn").instantiate()
	root.add_child(game)
	choice()
	for code in Language.NAMES:
		TranslationServer.set_locale(code)
		game.feedback.language.label()
		await screens()
	# Leave the player's own choice as it was.
	if settings==null:
		DirAccess.remove_absolute(Language.SETTINGS)
	else:
		FileAccess.open(Language.SETTINGS,FileAccess.WRITE).store_buffer(settings)
	game.sound.silence()
	for frame in 20:
		await process_frame
	game.queue_free()
	await process_frame
	await process_frame
	quit(1 if failed else 0)
