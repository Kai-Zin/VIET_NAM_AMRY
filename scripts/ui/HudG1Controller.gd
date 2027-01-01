extends CanvasLayer

@onready var fps_label: Label = $MarginContainer/TopBar/InfoPanel/VBox/FpsLabel
@onready var quality_option: OptionButton = $MarginContainer/TopBar/ControlsPanel/HBox/QualityOption
@onready var reset_btn: Button = $MarginContainer/TopBar/ControlsPanel/HBox/ResetCamButton

var camera_controller: Node = null

func _ready() -> void:
	quality_option.clear()
	quality_option.add_item("Low", GraphicsManager.QualityLevel.LOW)
	quality_option.add_item("Medium", GraphicsManager.QualityLevel.MEDIUM)
	quality_option.add_item("High", GraphicsManager.QualityLevel.HIGH)
	quality_option.add_item("Ultra", GraphicsManager.QualityLevel.ULTRA)
	quality_option.select(GraphicsManager.current_quality)

	quality_option.item_selected.connect(_on_quality_selected)
	reset_btn.pressed.connect(_on_reset_pressed)
	camera_controller = get_tree().root.get_node_or_null("Main/RTSCameraRig")

func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d | G1 3D Foundation" % Engine.get_frames_per_second()

func _on_quality_selected(index: int) -> void:
	GraphicsManager.apply_quality(index as GraphicsManager.QualityLevel)

func _on_reset_pressed() -> void:
	if camera_controller and camera_controller.has_method("reset_camera"):
		camera_controller.reset_camera()
