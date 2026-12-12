extends Control

const Cascades := preload("res://scripts/ui/cascades.gd")
const Panorama := preload("res://scripts/ui/blue_hour_panorama.gd")

@onready var card_row: HBoxContainer = %CardRow
@onready var preview: TextureRect = %Preview
@onready var episode_label: Label = %EpisodeLabel
@onready var title_label: Label = %LevelTitle
@onready var description_label: Label = %Description
@onready var difficulty_label: Label = %Difficulty
@onready var details_label: Label = %Details
@onready var status_label: Label = %StatusLabel
@onready var play_button: Button = %PlayButton
@onready var sounds: ProceduralAudio = %ProceduralAudio
@onready var difficulty_row: HBoxContainer = %DifficultyRow
@onready var difficulty_blurb: Label = %DifficultyBlurb

var _cards: Array[Button] = []
var _difficulty_buttons: Array[Button] = []
const PLACES := ["SALMON CREEK", "RAIN CITY", "MOUNT HOOD", "THE MOON", "VENTURA"]
const SCENES := [
	preload("res://assets/ui/blue_hour/creek.svg"),
	preload("res://assets/ui/blue_hour/harbour.svg"),
	preload("res://assets/ui/blue_hour/hood.svg"),
	preload("res://assets/ui/blue_hour/moon.svg"),
	preload("res://assets/ui/blue_hour/ventura.svg"),
]
var _rain: Control
var _entry: Tween
var _scene: Panorama
var _paws: Array[TextureRect] = []


func _dress_cards() -> void:
	_scene = Panorama.new()
	_scene.name = "MovingScenery"
	preview.add_child(_scene)
	_rain = Cascades.rain(preview, true)
	Cascades.veil(preview, [0, .24, .39, .58, 1],
			[Color("08152bfe"), Color("08152bf5"), Color("08162ed6"), Color("0a153100"), Color("0a153100")])
	Cascades.veil(preview, [0, .34, .54, .72, 1],
			[Color.TRANSPARENT, Color.TRANSPARENT, Color("071329ba"), Color("09132b"), Color("070e20")], true)
	Cascades.letter(episode_label, 12, Cascades.MINT)
	Cascades.letter(title_label, 32)
	Cascades.letter(description_label, 10, Cascades.IVORY, false)
	description_label.add_theme_constant_override(&"line_spacing", 0)
	Cascades.letter(difficulty_label, 11, Cascades.GOLD)
	for i in 5:
		var paw := TextureRect.new()
		paw.texture = Cascades.symbol(Cascades.Icon.PAW)
		paw.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		difficulty_label.add_child(paw)
		_paws.append(paw)
	Cascades.letter(details_label, 10)
	Cascades.letter(%DifficultyCaption, 11, Cascades.MINT)
	Cascades.letter(status_label, 10, Cascades.MIST)
	Cascades.letter(difficulty_blurb, 9, Cascades.MIST, false)
	Cascades.decorate(play_button, Cascades.Treatment.ACTION, Cascades.Icon.NONE, 16)
	Cascades.decorate(%BackButton, Cascades.Treatment.BACK, Cascades.Icon.BACK, 13)
	var inset := StyleBoxEmpty.new()
	inset.content_margin_left = 4
	inset.content_margin_right = 4
	%CourseScroll.add_theme_stylebox_override("panel", inset)


func _layout() -> void:
	var safe := Cascades.safe_bounds(self)
	var h := safe.size.y
	var u := h / 360.0
	var w := minf(safe.size.x - 30 * u, 729 * u)
	var text := Cascades.type_scale(self)
	var column := minf(w * .438, 265 * u)
	var pad := 3.0 * u
	Cascades.place($SafeArea, safe.position.x + (safe.size.x-w)*.5, safe.position.y, w, h)
	Cascades.place(episode_label, pad, 16*u, column, 16*u)
	Cascades.fit(episode_label, 12*u, column, episode_label.text)
	Cascades.place(title_label, pad, 35*u, column, 43*u)
	Cascades.fit(title_label, 39*u, column, title_label.text)
	Cascades.place(description_label, pad, 81*u, column, 48*u)
	var font := description_label.get_theme_font(&"font")
	var point := clampi(roundi(10 * u * text), 8, 13)
	while point > 8 and font.get_multiline_string_size(description_label.text, HORIZONTAL_ALIGNMENT_LEFT, column, point).y > 47 * u:
		point -= 1
	description_label.add_theme_font_size_override("font_size", point)
	Cascades.place(difficulty_label, pad, 135*u, column, 16*u)
	Cascades.fit(difficulty_label, minf(14, 11 * text)*u, column - 87 * u, difficulty_label.text)
	var x := difficulty_label.get_minimum_size().x + 7*u
	for paw in _paws:
		Cascades.place(paw, x, 0, 15*u, 15*u)
		x += 16 * u
	Cascades.place(details_label, pad, 152*u, column, 21*u)
	Cascades.fit(details_label, 11*u * text, column, details_label.text)
	Cascades.place(%CourseScroll, -4, 186*u, w + 8, 43*u)
	var width := (w - (_cards.size()-1) * 8) / maxf(1, _cards.size())
	for card in _cards:
		Cascades.fit(card, minf(15, 12 * text) * u, width - 14, "SALMON CREEK")
	Cascades.place(%DifficultySection, 0, 237*u, w, 53*u)
	var choices_width := w * .53
	Cascades.place(%DifficultyCaption, pad, 1*u, choices_width, 14*u)
	Cascades.place(difficulty_row, 0, 19*u, choices_width, 30*u)
	for button in _difficulty_buttons:
		Cascades.fit(button, minf(15, 13 * text) * u, (choices_width-14)/3.0-11, button.text)
	Cascades.place(difficulty_blurb, choices_width + 14*u, 0, w - choices_width - 14*u, 53*u)
	difficulty_blurb.add_theme_font_size_override("font_size", roundi(minf(10, 9 * text)) if w > 545 else 8)
	Cascades.place(%Footer, 0, 302*u, w, 39*u)
	var back_width := 72 * u
	var start_width := minf(w*.28, 159*u)
	Cascades.place(%BackButton, 0, 2*u, back_width, 35*u)
	Cascades.place(play_button, w - start_width, 0, start_width, 39*u)
	Cascades.fit(play_button, 17*u*text, start_width-41, "START MISSION")
	Cascades.place(status_label, back_width + 9*u, 0, w-back_width-start_width-18*u, 39*u)
	status_label.add_theme_font_size_override("font_size", roundi(minf(11,10*text)*u))
