extends SceneTree
## Render the two original SVGs with Godot's own SVG rasterizer. The badge
## is only a compositing background. The same vector masters drive the HUD.
const MARK := "res://assets/ui/blue_hour/wordmark.svg"
const PORTRAIT := "res://assets/ui/blue_hour/cobie_ready.svg"
const BADGE := """<svg width="1024" height="1024" xmlns="http://www.w3.org/2000/svg">
<defs>
<linearGradient id="d" x2="0" y2="1">
<stop stop-color="#286075"/><stop offset=".43" stop-color="#112843"/>
<stop offset="1" stop-color="#051126"/></linearGradient>
<linearGradient id="g" x2=".64" y2="1"><stop stop-color="#fff2b5"/>
<stop offset=".38" stop-color="#ffdd5a"/><stop offset="1" stop-color="#c9630c"/></linearGradient>
</defs>
<rect x="60" y="60" width="904" height="904" rx="201" fill="url(#d)" stroke="#05152b" stroke-width="18"/>
<rect x="85" y="85" width="854" height="854" rx="179" fill="none" stroke="url(#g)" stroke-width="13"/>
<path d="M61 638L963 239V321L61 715Z" fill="#3aaaa4"/>
<path d="M61 728L963 334V364L61 758Z" fill="#ffefae"/>
<path d="M839 153L857 211L915 229L857 241L839 301L825 241L764 229L825 211Z" fill="#fff2b5"/>
</svg>"""


func _initialize() -> void:
	var folder := OS.get_environment("COBIE_ICON_DIR")
	if folder.is_empty(): folder = ProjectSettings.globalize_path("res://assets/brand")
	var badge := Image.new()
	var portrait := Image.new()
	var title := Image.new()
	var ok := badge.load_svg_from_string(BADGE)==OK
	ok = ok and portrait.load_svg_from_string(FileAccess.get_file_as_string(PORTRAIT),1.45)==OK
	ok = ok and title.load_svg_from_string(FileAccess.get_file_as_string(MARK),.375)==OK
	if ok:
		badge.blend_rect(portrait,Rect2i(Vector2i.ZERO,portrait.get_size()),Vector2i(44,43))
		ok = badge.save_png(folder.path_join("club_pin.png"))==OK
		ok = ok and title.save_png(folder.path_join("first_light.png"))==OK
	print("CLUB PIN ",badge.get_size()," • FIRST LIGHT ",title.get_size()," • ",ok)
	quit(0 if ok else 1)
