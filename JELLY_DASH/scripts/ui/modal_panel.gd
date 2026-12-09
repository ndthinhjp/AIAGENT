class_name ModalPanel
extends Control
## Base for modal cards: dimmed scrim + centred card with pop-in animation.
## Works while the tree is paused.

var card: PanelContainer
var content: VBoxContainer
var title_label: Label


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UiKit.scrim())
	var center := UiKit.center_full()
	add_child(center)
	card = UiKit.card()
	center.add_child(card)
	content = UiKit.vbox(DesignTokens.SPACE_L)
	card.add_child(content)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func add_title(key: String) -> Label:
	title_label = UiKit.label(key, "CardTitleLabel")
	content.add_child(title_label)
	return title_label


## Header row: [ghost] title [close]. The ghost balances the close button so the
## title stays centred. Returns the close button (emits via on_close).
func add_header(key: String, on_close: Callable) -> CandyButton:
	var header := UiKit.hbox()
	content.add_child(header)
	var ghost := Control.new()
	ghost.custom_minimum_size = Vector2(76, 0)
	ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(ghost)
	header.add_child(UiKit.spacer())
	title_label = UiKit.label(key, "CardTitleLabel")
	header.add_child(title_label)
	header.add_child(UiKit.spacer())
	var close_btn := CandyButton.icon("close", "primary", 76)
	close_btn.tapped.connect(on_close)
	header.add_child(close_btn)
	return close_btn


func open() -> void:
	visible = true
	await get_tree().process_frame
	UiKit.pop_in(card)


func close() -> void:
	visible = false
