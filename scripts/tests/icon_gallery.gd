extends Node2D
## Art gallery for checking UI icons at a glance: giver emblems at three
## sizes, category badges and NPC portraits. Run this scene directly; with
## --save it writes docs/icon_gallery.png and quits.

const PROVIDERS := ["venti", "zhongli", "bennett", "kazuha", "xiangling", "fischl", "xingqiu", "nahida", "duo"]


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.04, 0.05, 0.08))
	queue_redraw()
	if "--save" in OS.get_cmdline_user_args():
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://docs/icon_gallery.png")
		get_tree().quit()


func _draw() -> void:
	var font := ThemeDB.fallback_font
	for i in PROVIDERS.size():
		var p: String = PROVIDERS[i]
		var x := 110.0 + float(i) * 200.0
		RewardIcons.draw_reward_icon(self, Vector2(x, 110), "blessing", p, 60.0)
		RewardIcons.draw_reward_icon(self, Vector2(x - 40, 230), "blessing", p, 30.0)
		RewardIcons.draw_reward_icon(self, Vector2(x + 40, 230), "blessing", p, 15.0)
		draw_string(font, Vector2(x - 90, 290), p, HORIZONTAL_ALIGNMENT_CENTER, 180, 20, Color(0.8, 0.8, 0.85))
	var cats: Array = Emblems.CATEGORY_ICONS.keys()
	for i in cats.size():
		var x := 80.0 + float(i) * 120.0
		Emblems.draw_category_badge(self, Vector2(x, 360), str(cats[i]), 26.0, Color(1.0, 0.8, 0.35), "Hydro")
		draw_string(font, Vector2(x - 60, 410), str(cats[i]), HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(0.8, 0.8, 0.85))
	var npcs: Array = NpcArt.NPCS.keys()
	for i in npcs.size():
		NpcArt.draw_portrait(self, str(npcs[i]), Rect2(Vector2(15 + float(i) * 235, 450), Vector2(220, 260)))
	for i in npcs.size():
		draw_set_transform(Vector2(125 + float(i) * 235, 1000), 0.0, Vector2(1.4, 1.4))
		NpcArt.draw_npc(self, str(npcs[i]), 0.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
