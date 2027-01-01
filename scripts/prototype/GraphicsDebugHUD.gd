extends CanvasLayer

@onready var fps_label: Label = $Panel/VBox/FpsLabel
@onready var res_label: Label = $Panel/VBox/ResLabel
@onready var asset_label: Label = $Panel/VBox/AssetLabel
@onready var quality_opt: OptionButton = $Panel/VBox/QualityRow/QualityOption
@onready var shadow_chk: CheckBox = $Panel/VBox/ShadowCheck
@onready var ao_chk: CheckBox = $Panel/VBox/AOCheck
@onready var exp_slider: HSlider = $Panel/VBox/ExpRow/ExpSlider
@onready var exp_val: Label = $Panel/VBox/ExpRow/ExpVal
@onready var sat_slider: HSlider = $Panel/VBox/SatRow/SatSlider
@onready var sat_val: Label = $Panel/VBox/SatRow/SatVal

var gfx_mgr: PrototypeGraphicsManager = null

func bind_systems(mgr: PrototypeGraphicsManager, pbr_lib: PBRMaterialLibrary, spawner: PrototypeAssetSpawner) -> void:
	gfx_mgr = mgr

	quality_opt.clear()
	quality_opt.add_item("Medium", PrototypeGraphicsManager.Preset.MEDIUM)
	quality_opt.add_item("High", PrototypeGraphicsManager.Preset.HIGH)
	quality_opt.add_item("Ultra", PrototypeGraphicsManager.Preset.ULTRA)
	quality_opt.select(gfx_mgr.current_preset)

	shadow_chk.button_pressed = gfx_mgr.shadows_enabled
	ao_chk.button_pressed = gfx_mgr.ssao_enabled
	exp_slider.value = gfx_mgr.exposure
	sat_slider.value = gfx_mgr.saturation
	exp_val.text = "%.2f" % gfx_mgr.exposure
	sat_val.text = "%.2f" % gfx_mgr.saturation

	var total_tex := PBRMaterialLibrary.REQUIRED_MATERIALS.size()
	var total_mdl := PrototypeAssetSpawner.MODEL_PATHS.size()
	var loaded_mdl := spawner.loaded_models.size()
	asset_label.text = "PBR Tex: %d/%d | Models: %d/%d" % [pbr_lib.loaded_texture_count, total_tex, loaded_mdl, total_mdl]

	quality_opt.item_selected.connect(func(idx): gfx_mgr.apply_preset(idx as PrototypeGraphicsManager.Preset))
	shadow_chk.toggled.connect(func(on): gfx_mgr.set_shadows_enabled(on))
	ao_chk.toggled.connect(func(on): gfx_mgr.set_ssao_enabled(on))
	exp_slider.value_changed.connect(func(v):
		gfx_mgr.set_exposure(v)
		exp_val.text = "%.2f" % v
	)
	sat_slider.value_changed.connect(func(v):
		gfx_mgr.set_saturation(v)
		sat_val.text = "%.2f" % v
	)

func _process(_delta: float) -> void:
	fps_label.text = "FPS: %d" % Engine.get_frames_per_second()
	if gfx_mgr:
		res_label.text = "Render: %s" % gfx_mgr.get_render_resolution_text()
