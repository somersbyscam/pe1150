import api
import std/algorithm
import gamemath

const
  uiProfileValues = [0'i32, 1]
  fileStorageValues = [1'i32, 2]
  perspectiveValues = [0'i32, 1, 2]
  difficultyValues = [0'i32, 1, 2, 3]
  pitchAssistSteppingValues = [1'i32, 2, 4, -1]
  pitchAssistAngleValues = [15'i32, 30, 45, 60, 75, 90]
  aimSensitivityValues = [0'i32, 1, 2, 3, 4, 5, 6, 7]
  guiScaleValues = [-2'i32, -1, 0]
  guiScaleValuesSmall = [-1'i32, 0]
  maxFramerateValues = [0'i32, 10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140, 150, 160, 170, 180, 190, 200, 210, 220, 230, 240, 250, -1]
  debugHudValues = [0'i32, 1, 2, 3, 4]
  connectionQualityValues = [0'i32, 1, 2, 3, 4, 5]
  realmsEnvironmentValues = [0'i32, 1, 2, 3, 4]
  difficultyNames = {0'i32: "options.difficulty.peaceful", 1'i32: "options.difficulty.easy", 2'i32: "options.difficulty.normal", 3'i32: "options.difficulty.hard"}
  perspectiveNames = {0'i32: "options.thirdperson.firstperson", 1'i32: "options.thirdperson.thirdpersonback", 2'i32: "options.thirdperson.thirdpersonfront"}
  uiProfileNames = {0'i32: "options.uiprofile.classic", 1'i32: "options.uiprofile.pocket"}
  debugHudNames = {0'i32: "options.dev_enableDebugHudOverlay.off", 1'i32: "options.dev_enableDebugHudOverlay.basic", 2'i32: "options.dev_enableDebugHudOverlay.workerthreads", 3'i32: "options.dev_enableDebugHudOverlay.renderchunks", 4'i32: "options.dev_enableDebugHudOverlay.debugtextures"}
  realmsEnvironmentNames = {0'i32: "options.dev_realms_environment.production", 1'i32: "options.dev_realms_environment.staging", 2'i32: "options.dev_realms_environment.dev", 3'i32: "options.dev_realms_environment.local"}
  fileStorageNames = {1'i32: "options.filelocation.external", 2'i32: "options.filelocation.appdata"}

template staticOr(x, fallback: untyped): untyped =
  when x is typeof(fallback): x else: fallback

func flatDefaultLayers(): string =
  staticOr(FlatLevelSource.DEFAULT_LAYERS, "[7,3,3,2]")

func names(pairs: openArray[(int32, string)]): HashMap[int32, string] =
  toHashMap(pairs)

proc opt(id: OptionID): Option {.inline.} =
  Options.mOptions[id]

proc add(o: Option): Option {.discardable.} =
  Options.mOptions[o.getID()] = o
  o

proc construct(self: Options, path: string, vrMode: bool, optionValues: OptionValueInterface, a3: bool) {.impl: "options_construct".} =
  self.vrMode = vrMode
  self.primaryUserStatus = false
  self.optionValues = optionValues
  self.renderDistanceLevels = @[]
  self.unk1c = 0
  self.recentSkinIds = @[]
  Options.mPropertyFilePath = path & "/options.txt"
  Options.mGamePadRemappings[0] = newGamePadRemappingLayout(ControllerType(0), self.vrMode, a3, false)
  Options.mGamePadRemappings[1] = newGamePadRemappingLayout(ControllerType(1), self.vrMode, a3, false)
  Options.mGamePadRemappings[2] = newGamePadRemappingLayout(ControllerType(2), self.vrMode, a3, false)
  Options.mGamePadRemappings[3] = newGamePadRemappingLayout(ControllerType(3), self.vrMode, a3, true)
  Options.mKeyboardRemapping = newKeyboardRemappingLayout(self.vrMode, a3)
  Options.mMotionControllerRemapping = newGamePadRemappingLayout(ControllerType(3), true, a3, true)
  if not self.vrMode:
    self.renderDistanceLevels = self.optionValues.getRenderDistanceLevels()
  else:
    self.renderDistanceLevels = self.optionValues.getVRRenderDistanceLevels()
  block:
    let levels = self.optionValues.getRenderDistanceLevels()
    self.defaultViewDistance = levels[self.optionValues.getDefaultRenderDistanceLevel()]
  block:
    let levels = self.optionValues.getVRRenderDistanceLevels()
    self.defaultVRViewDistance = levels[self.optionValues.getDefaultVRRenderDistanceLevel()]
  if not self.vrMode:
    self.optionValues.setMSAAValue(self.optionValues.getDefaultMSAA())
  else:
    self.optionValues.setMSAAValue(self.optionValues.getDefaultVRMSAA())
  AppPlatform.singleton().setStorageDirectoryChangeDenied(proc (directory: FileStorageDirectory) {.closure, raises: [].} =
    opt(OptionID.fileStorageLocation).set(int32(directory)))
  self.registerOptions()
  Options.setOptionCallbacks()
  self.registerObservers()
  self.registerLocks()
  self.load()

proc registerOptions(self: Options) {.impl: "options_registerOptions".} =
  template NA: untyped = Options.not_available
  template DNS: untyped = Options.do_not_save
  let platform = AppPlatform.singleton()

  let singleCore = WorldSettingsScreenController.noHardwareConcurrency()
  add newStringOption(OptionID(0), "options.name", "mp_username", "Steve")
  add newEnumOption(OptionID(1), "options.difficulty", "game_difficulty_new", 1, @difficultyValues, names(difficultyNames))
  discard opt(OptionID(1)).registerTelemetryProperty("difficulty")
  add newEnumOption(OptionID(2), "options.thirdperson", "game_thirdperson", 0, @perspectiveValues, names(perspectiveNames))
  discard opt(OptionID(2)).registerTelemetryProperty("playerViewPerspective")
  add newFloatOption(OptionID(3), "options.buttonSize", "gfx_dpadscale", 0.5'f32, 0'f32, 1'f32)
  discard opt(OptionID(3)).registerTelemetryProperty("dpadScale")
  add newBoolOption(OptionID(4), "options.servervisible", "mp_server_visible", true)
  add newBoolOption(OptionID(5), "options.xboxlivevisible", "mp_xboxlive_visible", true)
  discard opt(OptionID(5)).registerTelemetryProperty("xboxLiveVisible")
  add newStringOption(OptionID(6), NA, "game_flatworldlayers", flatDefaultLayers())
  add newBoolOption(OptionID(7), "options.worldsizelimit", "game_limitworldsize", singleCore)
  discard opt(OptionID(7)).registerTelemetryProperty("limitWorldSize")
  add newStringOption(OptionID(8), NA, "game_language", "")
  discard opt(OptionID(8)).registerTelemetryProperty("")
  add newStringOption(OptionID(9), "options.skin", "game_skintypefull", "")
  add newStringOption(OptionID(10), NA, "game_lastcustomskinnew", "")
  add newStringOption(OptionID(11), NA, "game_recentskin1", "")
  add newStringOption(OptionID(12), NA, "game_recentskin2", "")
  add newStringOption(OptionID(13), NA, "game_recentskin3", "")
  add newBoolOption(OptionID(14), NA, "game_haseverloggedintoxbl", false)
  add newBoolOption(OptionID(15), NA, "game_haschosennottosignintoxbl", false)
  add newStringOption(OptionID(143), NA, "last_xuid", "")
  add newEnumOption(OptionID(16), "options.filelocation.title", "dvce_filestoragelocation", int32(platform.getStorageDirectory()), @fileStorageValues, names(fileStorageNames))
  add newInputModeFloatOption(OptionID(135), "options.sensitivity", "ctrl_sensitivity", 0.33'f32, 0'f32, 1'f32)
  discard opt(OptionID(135)).registerTelemetryProperty("sensitivity")
  add newInputModeBoolOption(OptionID(136), "options.invertYAxis", "ctrl_invertmouse", false)
  discard opt(OptionID(136)).registerTelemetryProperty("invertYMouse")
  add newBoolOption(OptionID(17), "options.lefthanded", "ctrl_islefthanded", false)
  add newBoolOption(OptionID(18), "options.usetouchpad", "ctrl_usetouchjoypad", false)
  discard opt(OptionID(18)).registerTelemetryProperty("splitControls")
  add newBoolOption(OptionID(19), "options.swapJumpAndSneak", "ctrl_swapjumpandsneak", false)
  discard opt(OptionID(19)).registerTelemetryProperty("swapJumpSneak")
  add newInputModeBoolOption(OptionID(138), "options.destroyvibration", "feedback_vibration", true)
  discard opt(OptionID(138)).registerTelemetryProperty("destroyVibration")
  add newInputModeBoolOption(OptionID(139), "options.toggleCrouch", "ctrl_togglecrouch", false, true, false, false)
  add newInputModeBoolOption(OptionID(137), "options.autojump", "ctrl_autojump", true)
  discard opt(OptionID(137)).registerTelemetryProperty("autoJump")
  add newInputModeBoolOption(OptionID.autoSprint, "options.autosprint", "ctrl_autosprint", false)
  add newIntOption(OptionID(20), "options.renderDistance", "gfx_viewdistance", self.defaultViewDistance, self.renderDistanceLevels, false)
  discard opt(OptionID(20)).registerTelemetryProperty("viewDistanceChunks")
  add newFloatOption(OptionID(21), "options.particleRenderDistance", "gfx_particleviewdistance", 0'f32, 0'f32, 1'f32)
  discard opt(OptionID(21)).registerTelemetryProperty("particleViewDistance")
  add newBoolOption(OptionID(22), "options.viewBobbing", "gfx_viewbobbing", true)
  discard opt(OptionID(22)).registerTelemetryProperty("bobView")
  add newBoolOption(OptionID(23), "options.graphics", "gfx_fancygraphics", true)
  discard opt(OptionID(23)).registerTelemetryProperty("fancyGraphics")
  add newBoolOption(OptionID(24), "options.transparentleaves", "gfx_transparentleaves", true)
  discard opt(OptionID(24)).registerTelemetryProperty("transparentLeaves")
  add newBoolOption(OptionID(25), "options.smoothlighting", "gfx_smoothlighting", true)
  add newBoolOption(OptionID(26), NA, DNS, false)
  add newBoolOption(OptionID(27), NA, DNS, false)
  add newBoolOption(OptionID(28), "options.fancyskies", "gfx_fancyskies", true)
  discard opt(OptionID(28)).registerTelemetryProperty("fancySkies")
  add newBoolOption(OptionID(29), NA, DNS, false)
  add newBoolOption(OptionID.debugMenu, "options.debugMenu", "gfx_debug_menu", false)
  add newBoolOption(OptionID.showCoordinates, "options.showCoordinates", "gfx_show_coordinates", false)
  add newBoolOption(OptionID(30), "options.hidegui", "gfx_hidegui", false)
  discard opt(OptionID(30)).registerTelemetryProperty("hideGUI")
  add newBoolOption(OptionID(31), NA, DNS, false)
  add newBoolOption(OptionID(32), NA, DNS, false)
  add newFloatOption(OptionID(33), "options.fov", "gfx_field_of_view", 70'f32, 30'f32, 110'f32)
  discard opt(OptionID(33)).registerTelemetryProperty("fieldOfView")
  add newIntOption(OptionID(34), "options.msaa", "gfx_msaa", self.optionValues.getDefaultMSAA(), self.optionValues.getSupportedMSAAValues(false), true)
  discard opt(OptionID(34)).registerTelemetryProperty("msaa")
  add newBoolOption(OptionID(35), "options.texelAA", "gfx_texel_aa_2", (if self.vrMode: self.optionValues.getDefaultVRTexelAA() else: self.optionValues.getDefaultTexelAA()))
  discard opt(OptionID(35)).registerTelemetryProperty("texelAA")
  add newFloatOption(OptionID(36), "options.gamma", "gfx_gamma", 0.5'f32, 0'f32, 1'f32)
  discard opt(OptionID(36)).registerTelemetryProperty("gamma")
  add newIntOption(OptionID.maxFramerate, "options.framerate", "gfx_max_framerate", 0, @maxFramerateValues, true)
  add newBoolOption(OptionID(38), "options.fullscreen", "gfx_fullscreen", false)
  discard opt(OptionID(38)).registerTelemetryProperty("fullscreen")
  add newBoolOption(OptionID(39), "options.showAdvancedVideoSettings", "show_advanced_video_settings", false)
  add newIntOption(OptionID(41), "options.guiScale.optionName", "gfx_guiscale_offset", 0, (if ord(platform.getUIScalingRules()) == 1: @guiScaleValuesSmall else: @guiScaleValues), true)
  discard opt(OptionID(41)).registerTelemetryProperty("guiScale")
  add newFloatOption(OptionID(42), "options.safeZone", "gfx_safearea", platform.getDefaultSafeZoneScale(), 0.85'f32, 1'f32)
  add newEnumOption(OptionID(43), "options.uiprofile", "gfx_ui_profile", int32(ord(platform.getUIScalingRules()) != 0), @uiProfileValues, names(uiProfileNames))
  add newFloatOption(OptionID(44), "options.sound", "audio_sound", 1'f32, 0'f32, 1'f32)
  discard opt(OptionID(44)).registerTelemetryProperty("soundVolume")
  add newFloatOption(OptionID(45), "options.music", "audio_music", 1'f32, 0'f32, 1'f32)
  discard opt(OptionID(45)).registerTelemetryProperty("musicVolume")
  add newFloatOption(OptionID(46), "options.vrSensitivity", "vr_sensitivity", 0.5'f32, 0'f32, 1'f32)
  add newFloatOption(OptionID(47), "options.vrGamma", "vr_gamma", 0'f32, 0'f32, 1'f32)
  discard opt(OptionID(47)).registerTelemetryProperty("gamma")
  add newBoolOption(OptionID(48), "options.vrResetPlayerAlignment", DNS, false)
  add newFloatOption(OptionID(49), "options.vrParticleRenderDistance", "vr_particle_view_dist", 0.25'f32, 0'f32, 1'f32)
  add newBoolOption(OptionID(50), "options.StutterTurn", "vr_stutter_turn", true)
  discard opt(OptionID(50)).registerTelemetryProperty("stutterTurn")
  add newBoolOption(OptionID(51), "options.vrHideGUI", "vr_hide_gui", false)
  discard opt(OptionID(51)).registerTelemetryProperty("hideGUI")
  add newBoolOption(OptionID(52), "options.StutterTurnSound", "vr_stutter_turn_sound", true)
  discard opt(OptionID(52)).registerTelemetryProperty("vrStutterTurnSound")
  add newBoolOption(OptionID(53), "options.vrHMDdisplacement", "vr_hmd_displacement", false)
  add newIntOption(OptionID(54), "options.vrRenderDistance", "vr_renderdistance", self.defaultVRViewDistance, self.renderDistanceLevels, false)
  discard opt(OptionID(54)).registerTelemetryProperty("viewDistanceChunks")
  add newBoolOption(OptionID(55), "options.vrAutojump", "vr_autojump", true)
  discard opt(OptionID(55)).registerTelemetryProperty("autoJump")
  add newBoolOption(OptionID(56), "options.vrLinearMotion", "vr_head_steering", true)
  discard opt(OptionID(56)).registerTelemetryProperty("headSteering")
  add newBoolOption(OptionID(57), "options.StutterConstantAngleOrTime", "vr_stutter_turn_constant_time", true)
  discard opt(OptionID(57)).registerTelemetryProperty("vrStutterTurnByTime")
  add newBoolOption(OptionID(58), "options.3DRendering", "vr_stereorendering", true)
  discard opt(OptionID(58)).registerTelemetryProperty("stereoRendering")
  add newBoolOption(OptionID(60), "options.HitReactions", "vr_use_normal_hit", false)
  add newBoolOption(OptionID(61), "options.vrUsesRedFlashForHit", "vr_use_red_flash", true)
  add newBoolOption(OptionID(62), "options.vrRightStickPitchAssist", "vr_rstick_pitch_assist", false)
  add newBoolOption(OptionID(63), "options.vrRightStickDeadband", DNS, true)
  add newBoolOption(OptionID(64), "options.vrRightStickGazeAdjust", "vr_rstick_gazeadjust", false)
  add newBoolOption(OptionID(65), "options.vrGazePitchBoost", "vr_gaze_pitch_boost", true)
  discard opt(OptionID(65)).registerTelemetryProperty("vrGazePitchBoost")
  add newBoolOption(OptionID(66), "options.vrHudDrifts", "vr_hud_drift", true)
  discard opt(OptionID(66)).registerTelemetryProperty("vrHUDdrifts")
  add newBoolOption(OptionID(67), "options.vrLivingRoomCursorCentered", "vr_living_room_cursor_centered", true)
  discard opt(OptionID(67)).registerTelemetryProperty("vrLivingRoomCursorCentered")
  add newBoolOption(OptionID(68), "options.vrLinearJump", "vr_linear_jump", true)
  discard opt(OptionID(68)).registerTelemetryProperty("vrLinearJump")
  add newBoolOption(OptionID(69), "options.vrLinearMotion", "vr_linear_motion", true)
  discard opt(OptionID(69)).registerTelemetryProperty("vrLinearMotion")
  add newBoolOption(OptionID(70), "options.stickyMining", "vr_sticky_mining", true)
  discard opt(OptionID(70)).registerTelemetryProperty("vrStickyMining")
  add newBoolOption(OptionID(71), "options.stickyMiningHand", "vr_sticky_mining_hand", false)
  add newBoolOption(OptionID(72), "options.vrTapTurn", "vr_tap_turn", false)
  discard opt(OptionID(72)).registerTelemetryProperty("vrTapTurning")
  add newFloatOption(OptionID(73), "options.vrTapTurnSensitivity", "vr_tapturn_sensitivity", 0.375'f32, 0.1875'f32, 1'f32)
  discard opt(OptionID(73)).registerTelemetryProperty("vrTapTurningSensitivity")
  add newFloatOption(OptionID(74), "options.vrRollTurnSensitivity", "vr_wheelturn_sensitivity", 50'f32, 0'f32, 100'f32)
  discard opt(OptionID(74)).registerTelemetryProperty("vrRollTurningSensitivity")
  add newBoolOption(OptionID(75), "options.vrRollTurning", "vr_wheelturning_withLowDeadzone_controller", false)
  discard opt(OptionID(75)).registerTelemetryProperty("vrRollTurning")
  add newBoolOption(OptionID(76), "options.vr180Turning", "vr_180_turns", false)
  add newBoolOption(OptionID(77), "options.comfortControls", "vr_use_comfort_controls_2", true)
  discard opt(OptionID(77)).registerTelemetryProperty("vrUseComfortControls")
  add newBoolOption(OptionID(78), "options.ShowComfortSelectScreen", "vr_show_comfort_select_screen", true)
  discard opt(OptionID(78)).registerTelemetryProperty("vrShowComfortSelector")
  add newIntOption(OptionID(79), "options.vrLivingRoomHintTime", "vr_livingroom_hint_time", 32000, true, int32.low, int32.high)
  add newBoolOption(OptionID(80), "options.vrMirrorTexture", "vr_mirror_texture", true)
  discard opt(OptionID(80)).registerTelemetryProperty("vrMirrorTexture")
  add newBoolOption(OptionID(81), "options.vrHandControlsItem", "vr_hand_controls_item", true)
  discard opt(OptionID(81)).registerTelemetryProperty("vrHandControlsItem")
  add newBoolOption(OptionID(82), "options.vrHandControlsHUD", "vr_hand_controls_hud", true)
  discard opt(OptionID(82)).registerTelemetryProperty("vrHandControlsHUD")
  add newBoolOption(OptionID(83), "options.vrHandPointer", "vr_hand_pointer", true)
  discard opt(OptionID(83)).registerTelemetryProperty("vrHandPointer")
  add newBoolOption(OptionID(84), "options.vrHandsVisible", "vr_hands_visible", true)
  discard opt(OptionID(84)).registerTelemetryProperty("vrHandsVisible")
  add newFloatOption(OptionID(85), "options.vrUIMouseSensitivity", "vr_ui_mouse_sensitivity", 1'f32, 0.25'f32, 4'f32)
  add newIntOption(OptionID(86), "options.vrMsaa", "vr_msaa", self.optionValues.getDefaultVRMSAA(), self.optionValues.getSupportedMSAAValues(true), true)
  discard opt(OptionID(86)).registerTelemetryProperty("vrMsaa")
  add newBoolOption(OptionID(87), "options.vrLivingRoom", DNS, true)
  add newBoolOption(OptionID(88), "options.RightStickAim", DNS, false)
  add newIntOption(OptionID(89), "options.RightStickAimSensitivity", DNS, 4, @aimSensitivityValues, true)
  add newIntOption(OptionID(90), "options.vrRightStickPitchAssistMaxAngle", DNS, 45, @pitchAssistAngleValues, true)
  add newIntOption(OptionID(91), "options.vrRightStickPitchAssistSteppings", DNS, 4, @pitchAssistSteppingValues, true)
  add newBoolOption(OptionID(92), NA, "store_has_purchased_coins", false)

  add newBoolOption(OptionID(93), "options.dev_showChunkMap", DNS, false)
  add newBoolOption(OptionID(122), "options.dev_showBuildInfo", DNS, true)
  add newBoolOption(OptionID(94), "options.dev_enableProfiler", DNS, false)
  add newIntOption(OptionID(95), "dev_benchmark_mode_time", DNS, 0, true, int32.low, int32.high)
  add newBoolOption(OptionID(96), "options.dev_useLocalServer", DNS, true)
  add newIntOption(OptionID(97), "options.dev_connectionQuality", DNS, 0, @connectionQualityValues, true)
  add newBoolOption(OptionID(98), "options.dev_renderBoundingBox", DNS, false)
  add newBoolOption(OptionID(99), "options.dev_renderPaths", DNS, false)
  add newBoolOption(OptionID(100), "options.dev_renderGoalState", DNS, false)
  add newBoolOption(OptionID(101), NA, DNS, false)
  add newBoolOption(OptionID(102), NA, DNS, false)
  add newBoolOption(OptionID(103), "options.dev_achievementsAlwaysEnabled", DNS, false)
  add newBoolOption(OptionID(104), "options.dev_createRealmWithoutPurchase", DNS, false)
  add newBoolOption(OptionID(105), "options.dev_useIPv6Only", DNS, false)
  add newBoolOption(OptionID(106), "options.dev_useRetailXboxSandbox", DNS, true)
  add newEnumOption(OptionID(107), "options.dev_realmsEnvironment", DNS, 0, @realmsEnvironmentValues, names(realmsEnvironmentNames))
  add newBoolOption(OptionID(112), "options.dev_offersUnlocked", DNS, false)
  add newBoolOption(OptionID(113), "options.dev_storeOfferQueryRequiresXbl", DNS, false)
  add newBoolOption(OptionID(114), "options.dev_resetClientId", DNS, false)
  add newBoolOption(OptionID(115), NA, DNS, false)
  add newBoolOption(OptionID(116), NA, DNS, false)
  add newBoolOption(OptionID(117), NA, DNS, false)
  add newBoolOption(OptionID(118), NA, DNS, false)
  add newIntOption(OptionID(119), NA, DNS, -1, true, int32.low, int32.high)
  add newIntOption(OptionID(120), NA, DNS, -1, true, int32.low, int32.high)
  add newEnumOption(OptionID(121), "options.dev_enableDebugHudOverlay", DNS, 0, @debugHudValues, names(debugHudNames))
  add newIntOption(OptionID(123), NA, "old_game_version_major", 0, true, int32.low, int32.high)
  add newIntOption(OptionID(124), NA, "old_game_version_minor", 0, true, int32.low, int32.high)
  add newIntOption(OptionID(125), NA, "old_game_version_patch", 0, true, int32.low, int32.high)
  add newIntOption(OptionID(126), NA, "old_game_version_beta", 0, true, int32.low, int32.high)
  add newBoolOption(OptionID(127), NA, "realms_show_friend_invites_only", false)
  add newIntOption(OptionID(128), NA, "number_of_owned_realms", 0, true, int32.low, int32.high)
  add newIntOption(OptionID(129), NA, "number_of_friends_realms", 0, true, int32.low, int32.high)
  add newIntOption(OptionID(130), NA, "realms_view_upsell_screen_count", 3, true, int32.low, int32.high)
  add newBoolOption(OptionID(131), NA, "show_worlds_trial_button", true)
  add newBoolOption(OptionID(132), "options.allowCellularData", "allow_cellular_data", false)
  add newBoolOption(OptionID(133), "options.websocketencryption", "websocket_encryption", false)
  add newBoolOption(OptionID(134), "options.enableChatTextToSpeech", "chat_text_to_speech", false)
  add newBoolOption(OptionID(142), "options.multiplayergame", DNS, true)
  discard opt(OptionID(142)).registerTelemetryProperty("multiplayerGame")
  add newInputModeFloatOption(OptionID(140), NA, DNS, 0.33'f32, 0'f32, 1'f32)
  add newFloatOption(OptionID(141), NA, DNS, 0.5'f32, 0'f32, 1'f32)
  if self.vrMode:
    discard opt(OptionID.vrGameSensitivity).registerTelemetryProperty("gameSensitivity")
  else:
    discard opt(OptionID.gameSensitivity).registerTelemetryProperty("gameSensitivity")

func sensitivityCurve(v: float32): float32 =
  let p = pow(v * 1.1'f32, 1.3'f32)
  p * 0.42'f32 + 0.3'f32

proc setOptionCallbacks(T: typedesc[Options]) {.impl: "options_setOptionCallbacks".} =
  opt(OptionID.devAchievementsAlwaysEnabled).setValueFilter(proc (value: bool): bool {.closure, raises: [].} = false)
  let toBlocks = proc (value: int32): int32 {.closure, raises: [].} = value shl 4
  opt(OptionID.viewDistance).setSaveCallBack(toBlocks)
  opt(OptionID.vrViewDistance).setSaveCallBack(toBlocks)

proc registerObservers(self: Options) {.impl: "options_registerObservers".} =
  let self {.cursor.} = self
  let owner = cast[pointer](self)
  block:
    let o {.cursor.} = opt(OptionID.sensitivity)
    o.registerObserver(owner, proc (mode: InputMode) {.closure, raises: [].} =
      opt(OptionID.gameSensitivity).set(mode, sensitivityCurve(o.getFloat(mode))))
  block:
    let o {.cursor.} = opt(OptionID.vrSensitivity)
    o.registerObserver(owner, proc () {.closure, raises: [].} =
      FloatOption(opt(OptionID.vrGameSensitivity)).set(sensitivityCurve(o.getFloat())))
  block:
    let o {.cursor.} = opt(OptionID.msaa)
    o.registerObserver(owner, proc () {.closure, raises: [].} =
      if not self.vrMode:
        self.optionValues.setMSAAValue(o.getInt()))
  block:
    let o {.cursor.} = opt(OptionID.vrMSAA)
    o.registerObserver(owner, proc () {.closure, raises: [].} =
      if self.vrMode:
        self.optionValues.setMSAAValue(o.getInt()))
  block:
    let o {.cursor.} = opt(OptionID.fileStorageLocation)
    o.registerObserver(owner, proc () {.closure, raises: [].} =
      AppPlatform.singleton().setStorageDirectory(FileStorageDirectory(o.getInt()), false))

proc registerLocks(self: Options) {.impl: "options_registerLocks".} =
  let self {.cursor.} = self
  let owner = cast[pointer](self)
  opt(OptionID.vrAutoJump).registerLock(owner, proc (): bool {.closure, raises: [].} =
    if not self.vrMode:
      return false
    not opt(OptionID.vrLivingRoomMode).getBool())
  opt(OptionID.fullscreen).registerLock(owner, proc (): bool {.closure, raises: [].} =
    not self.vrMode)

proc load(self: Options) {.impl: "options_load".} =
  var props = PropertyFile.readPropertyMapFromFile(Options.mPropertyFilePath)
  self.loadSpecialOptions(props)
  for o in Options.mOptions:
    if o != nil:
      o.load(props)
  var keys: seq[string] = @[]
  for k in props.keys:
    keys.add k
  keys.sort()
  for k in keys:
    if Util.startsWith(k, "ctrl_type"):
      self.readGamepadMapping(k, props.getOrDefault(k))
    elif Util.startsWith(k, "key_"):
      self.readKeyboardMapping(k, props.getOrDefault(k))

proc destruct(self: Options) {.impl: "options_destruct".} =
  for o in Options.mOptions:
    if o != nil:
      discard o.unregisterObserver(cast[pointer](self))
  self.recentSkinIds = @[]
  self.renderDistanceLevels = @[]
  self.optionValues = nil

proc unregisterObserver(self: Options, owner: pointer) {.impl: "options_unregisterObserver".} =
  for o in Options.mOptions:
    if o != nil:
      discard o.unregisterObserver(owner)

proc saveLayout(props: var seq[PropertyFileProperty], layout: RemappingLayout) =
  var i = 0'u32
  while i < uint32(layout.getNumKeymappings()):
    let mapping = layout.getKeymappingByIndex(i)
    let action = mapping[].getAction()
    var value: string
    if mapping[].getKeyCount() == 0:
      value = "0"
    else:
      let keys = mapping[].getKeys()
      value = $keys[0]
      for k in 1 ..< keys.len:
        value.add ","
        value.add $keys[k]
    props.add PropertyFileProperty(key: layout.getSaveString(action), value: value)
    inc i

proc save(T: typedesc[Options]) {.impl: "options_save".} =
  var props: seq[PropertyFileProperty] = @[]
  for o in Options.mOptions:
    if o != nil and o.getSaveTag() != Options.do_not_save:
      o.save(props)
  for layout in Options.mGamePadRemappings:
    saveLayout(props, layout)
  saveLayout(props, Options.mKeyboardRemapping)
  PropertyFile.savePropertiesToFile(Options.mPropertyFilePath, props)

proc readKeys(value: string): seq[int32] =
  var parts: seq[string] = @[]
  Util.splitString(value, ',', parts)
  for part in parts:
    var key = 0'i32
    discard Option.read(part, key)
    result.add key

proc readGamepadMapping(self: Options, key: string, value: string) {.impl: "options_readGamepadMapping".} =
  var parts: seq[string] = @[]
  Util.splitString(key, '_', parts)
  if parts.len == 4:
    let keys = readKeys(value)
    let action = parts[3]
    var controller = 0'i32
    if Util.toInt(parts[2], controller, 0, 2) == 0:
      Options.mGamePadRemappings[controller].setMapping(action, keys)

proc readKeyboardMapping(self: Options, key: string, value: string) {.impl: "options_readKeyboardMapping".} =
  let keys = readKeys(value)
  var parts: seq[string] = @[]
  Util.splitString(key, '_', parts)
  if parts.len > 0:
    Options.mKeyboardRemapping.setMapping(parts[^1], keys)

proc loadSpecialOptions(self: Options, props: var SortedMap[string, string]) {.impl: "options_loadSpecialOptions".} =
  if "gfx_pixeldensity" in props:
    discard Option.read(props.getOrDefault("gfx_pixeldensity"), self.unk1c)
    props.del("gfx_pixeldensity")
  if "game_difficulty" in props:
    var v = -1'i32
    discard Option.read(props.getOrDefault("game_difficulty"), v)
    if v == 2:
      v = 1
    opt(OptionID.difficulty).set(v)
    props.del("game_difficulty")
  block:
    let tag = opt(OptionID.flatWorldLayers).getSaveTag()
    if tag in props:
      let v = props.getOrDefault(tag)
      StringOption(opt(OptionID.flatWorldLayers)).set(if v.len != 0: v else: flatDefaultLayers())
      props.del(tag)
  block:
    let tag = opt(OptionID.limitWorldSize).getSaveTag()
    if tag in props:
      var v = false

      if WorldSettingsScreenController.noHardwareConcurrency():
        discard Option.read(props.getOrDefault(tag), v)
      BoolOption(opt(OptionID.limitWorldSize)).set(v)
      props.del(tag)
  if "gfx_renderdistance" in props:
    var v: int32
    discard Option.read(props.getOrDefault("gfx_renderdistance"), v)
    var index = 3 - v
    let last = int32(self.optionValues.getRenderDistanceLevels().len) - 1
    if index > last:
      index = last
    let levels = self.optionValues.getRenderDistanceLevels()

    if index >= 0:
      opt(OptionID.viewDistance).set(levels[index])
    props.del("gfx_renderdistance")
  block:
    let tag = opt(OptionID.viewDistance).getSaveTag()
    if tag in props:
      var v = 0'i32
      discard Option.read(props.getOrDefault(tag), v)
      v = v div 16
      let levels = self.optionValues.getRenderDistanceLevels()
      opt(OptionID.viewDistance).set(max(levels[0], v))
      props.del(tag)
  block:
    let tag = opt(OptionID.vrViewDistance).getSaveTag()
    if tag in props:
      var v = 0'i32
      discard Option.read(props.getOrDefault(tag), v)
      v = v div 16
      let levels = self.optionValues.getVRRenderDistanceLevels()
      opt(OptionID.vrViewDistance).set(max(levels[0], v))
      props.del(tag)

proc setDifficulty(self: Options, value: int32) {.impl: "options_setDifficulty".} =
  Options.mOptions[OptionID.difficulty].set(value)

proc getPrimaryUserStatus(self: Options): bool {.impl: "options_getPrimaryUserStatus".} =
  self.primaryUserStatus

proc setPrimaryUserStatus(self: Options, value: bool) {.impl: "options_setPrimaryUserStatus".} =
  self.primaryUserStatus = value

proc unregisterLocks(self: Options, owner: pointer) {.impl: "options_unregisterLocks".} =
  for o in Options.mOptions:
    if o != nil:
      discard o.unregisterLock(owner)

proc checkVersionUpdate(self: Options): bool {.impl: "options_checkVersionUpdate".} =
  let major = opt(OptionID.oldGameVersionMajor)
  let minor = opt(OptionID.oldGameVersionMinor)
  let patch = opt(OptionID.oldGameVersionPatch)
  let beta = opt(OptionID.oldGameVersionBeta)
  let curMajor = staticOr(SharedConstants.MajorVersion, 1'i32)
  let curMinor = staticOr(SharedConstants.MinorVersion, 1'i32)
  let curPatch = staticOr(SharedConstants.PatchVersion, 5'i32)
  let curRevision = staticOr(SharedConstants.RevisionVersion, 0'i32)
  if major.getInt() == curMajor and minor.getInt() == curMinor and
      patch.getInt() == curPatch and beta.getInt() == curRevision:
    return false
  major.set(curMajor)
  minor.set(curMinor)
  patch.set(curPatch)
  beta.set(curRevision)
  true

proc onScreenSizeChanged(self: Options, width: int32, height: int32) {.impl: "options_onScreenSizeChanged".} =
  if fne(self.unk1c, 0'f32):
    FloatOption(opt(OptionID.dpadScale)).set((self.unk1c + -3.0'f32) / (float32(height) * 0.010416667'f32 + -3.0'f32))
    self.unk1c = 0

proc getTelemetryOptions(self: Options, ids: var seq[OptionID]) {.impl: "options_getTelemetryOptions".} =
  for o in Options.mOptions:
    if o != nil and o.getTelemetryProperty().len != 0:
      ids.add o.id

proc updateInputMode(self: Options, mode: InputMode) {.impl: "options_updateInputMode".} =
  opt(OptionID.sensitivity).notifyOptionValueChanged(mode)
  opt(OptionID.invertYMouse).notifyOptionValueChanged(mode)
  opt(OptionID.autoJump).notifyOptionValueChanged(mode)
  opt(OptionID.autoSprint).notifyOptionValueChanged(mode)
  opt(OptionID.destroyVibration).notifyOptionValueChanged(mode)
  opt(OptionID.toggleCrouch).notifyOptionValueChanged(mode)

proc setFullscreen(self: Options, value: bool) {.impl: "options_setFullscreen".} =
  if not self.vrMode:
    BoolOption(Options.mOptions[OptionID.fullscreen]).set(value)

proc getFullscreen(self: Options): bool {.impl: "options_getFullscreen".} =
  if not self.vrMode:
    return Options.mOptions[OptionID.fullscreen].getBool()
  false

proc setUsername(self: Options, value: string) {.impl: "options_setUsername".} =
  StringOption(Options.mOptions[OptionID.username]).set(value)

proc getUsername(self: Options): string {.impl: "options_getUsername".} =
  Options.mOptions[OptionID.username].getString()

proc getDevAchievmentsAlwaysEnabled(self: Options): bool {.impl: "options_getDevAchievmentsAlwaysEnabled".} =
  false

proc setMusic(self: Options, value: float32) {.impl: "options_setMusic".} =
  FloatOption(Options.mOptions[OptionID.music]).set(value)

proc getMusic(self: Options): float32 {.impl: "options_getMusic".} =
  Options.mOptions[OptionID.music].getFloat()

proc setSound(self: Options, value: float32) {.impl: "options_setSound".} =
  FloatOption(Options.mOptions[OptionID.sound]).set(value)

proc getSound(self: Options): float32 {.impl: "options_getSound".} =
  Options.mOptions[OptionID.sound].getFloat()

proc setSensitivity(self: Options, value: float32, mode: InputMode) {.impl: "options_setSensitivity".} =
  if self.vrMode and not opt(OptionID.vrLivingRoomMode).getBool():
    FloatOption(opt(OptionID.vrSensitivity)).set(value)
    return
  opt(OptionID.sensitivity).set(mode, value)

proc getVRLivingRoomMode(self: Options): bool {.impl: "options_getVRLivingRoomMode".} =
  Options.mOptions[OptionID.vrLivingRoomMode].getBool()

proc getSensitivity(self: Options, mode: InputMode): float32 {.impl: "options_getSensitivity".} =
  if self.vrMode and not opt(OptionID.vrLivingRoomMode).getBool():
    return opt(OptionID.vrSensitivity).getFloat()
  opt(OptionID.sensitivity).getFloat(mode)

proc setFileStorageLocation(self: Options, value: FileStorageDirectory) {.impl: "options_setFileStorageLocation".} =
  Options.mOptions[OptionID.fileStorageLocation].set(int32(value))

proc getFileStorageLocation(self: Options): FileStorageDirectory {.impl: "options_getFileStorageLocation".} =
  FileStorageDirectory(Options.mOptions[OptionID.fileStorageLocation].getInt())

proc getGameSensitivity(self: Options, mode: InputMode): float32 {.impl: "options_getGameSensitivity".} =
  if not self.vrMode:
    return opt(OptionID.gameSensitivity).getFloat(mode)
  opt(OptionID.vrGameSensitivity).getFloat()

proc getVRMouseUISensitivity(self: Options): float32 {.impl: "options_getVRMouseUISensitivity".} =
  Options.mOptions[OptionID.vrMouseUISensitivity].getFloat()

proc getInvertYMouse(self: Options, mode: InputMode): bool {.impl: "options_getInvertYMouse".} =
  Options.mOptions[OptionID.invertYMouse].getBool(mode)

proc getViewDistanceChunks(self: Options): int32 {.impl: "options_getViewDistanceChunks".} =
  Options.mOptions[if not self.vrMode: OptionID.viewDistance else: OptionID.vrViewDistance].getInt()

proc getMaxViewDistanceChunks(self: Options): int32 {.impl: "options_getMaxViewDistanceChunks".} =
  self.renderDistanceLevels[^1]

proc getParticleViewDistance(self: Options): float32 {.impl: "options_getParticleViewDistance".} =
  Options.mOptions[if not self.vrMode: OptionID.particleViewDistance else: OptionID.vrParticleViewDistance].getFloat()

proc getBobView(self: Options): bool {.impl: "options_getBobView".} =
  if self.vrMode and not opt(OptionID.vrLivingRoomMode).getBool():
    return false
  opt(OptionID.bobView).getBool()

proc getStereoRendering(self: Options): bool {.impl: "options_getStereoRendering".} =
  if self.vrMode:
    return Options.mOptions[OptionID.stereoRendering].getBool()
  false

proc getVRUsesNormalHitEffect(self: Options): bool {.impl: "options_getVRUsesNormalHitEffect".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrUsesNormalHitEffect].getBool()
  true

proc getVROptionsComfortControls(self: Options): bool {.impl: "options_getVROptionsComfortControls".} =
  if self.vrMode:
    return Options.mOptions[OptionID.vrComfortControls].getBool()
  false

proc getVRUsesRedFlashForHitEffect(self: Options): bool {.impl: "options_getVRUsesRedFlashForHitEffect".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrUsesRedFlashForHitEffect].getBool()
  false

proc getVRRightStickPitchAssist(self: Options): bool {.impl: "options_getVRRightStickPitchAssist".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrRightStickPitchAssist].getBool()
  false

proc getVRRightStickDeadBand(self: Options): bool {.impl: "options_getVRRightStickDeadBand".} =
  Options.mOptions[OptionID.vrRightStickDeadBand].getBool()

proc getVRRightStickGazeAdjust(self: Options): bool {.impl: "options_getVRRightStickGazeAdjust".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrRightStickGazeAdjust].getBool()
  false

proc getVRGazePitchBoost(self: Options): bool {.impl: "options_getVRGazePitchBoost".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrGazePitchBoost].getBool()
  false

proc getVRHudDrifts(self: Options): bool {.impl: "options_getVRHudDrifts".} =
  Options.mOptions[OptionID.vrHudDrifts].getBool()

proc getVRLivingRoomCursorCentered(self: Options): bool {.impl: "options_getVRLivingRoomCursorCentered".} =
  Options.mOptions[OptionID.vrLivingRoomCursorCentered].getBool()

proc getVRJoystickAim(self: Options): bool {.impl: "options_getVRJoystickAim".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrJoystickAim].getBool()
  false

proc setVROptionsComfortControls(self: Options, value: bool) {.impl: "options_setVROptionsComfortControls".} =
  BoolOption(Options.mOptions[OptionID.vrComfortControls]).set(value)

proc getVRShowComfortSelectScreen(self: Options): bool {.impl: "options_getVRShowComfortSelectScreen".} =
  Options.mOptions[OptionID.vrShowComfortSelectScreen].getBool()

proc getVRLinearJump(self: Options): bool {.impl: "options_getVRLinearJump".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrLinearJump].getBool()
  false

proc getVRLinearMotion(self: Options): bool {.impl: "options_getVRLinearMotion".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrLinearMotion].getBool()
  false

proc setVRLivingRoomMode(self: Options, value: bool) {.impl: "options_setVRLivingRoomMode".} =
  BoolOption(Options.mOptions[OptionID.vrLivingRoomMode]).set(value)

proc getVRStickyMining(self: Options): bool {.impl: "options_getVRStickyMining".} =
  Options.mOptions[OptionID.vrStickyMining].getBool()

proc getVRStickyMiningHandPointer(self: Options): bool {.impl: "options_getVRStickyMiningHandPointer".} =
  Options.mOptions[OptionID.vrStickyMiningHandPointer].getBool()

proc setVRLivingRoomHintTime(self: Options, value: int32) {.impl: "options_setVRLivingRoomHintTime".} =
  Options.mOptions[OptionID.vrLivingRoomHintTime].set(value)

proc getVRLivingRoomHintTime(self: Options): int32 {.impl: "options_getVRLivingRoomHintTime".} =
  Options.mOptions[OptionID.vrLivingRoomHintTime].getInt()

proc getVRTapTurn(self: Options): bool {.impl: "options_getVRTapTurn".} =
  Options.mOptions[OptionID.vrTapTurn].getBool()

proc getVRTapTurningSensitivity(self: Options): float32 {.impl: "options_getVRTapTurningSensitivity".} =
  Options.mOptions[OptionID.vrTapTurningSensitivity].getFloat()

proc getVRRollTurningSensitivity(self: Options): float32 {.impl: "options_getVRRollTurningSensitivity".} =
  (Options.mOptions[OptionID.vrRollTurningSensitivity].getFloat() + 50.0'f32) * 0.01'f32

proc getVRRollTurning(self: Options): bool {.impl: "options_getVRRollTurning".} =
  Options.mOptions[OptionID.vrRollTurning].getBool()

proc getVR180Turning(self: Options): bool {.impl: "options_getVR180Turning".} =
  Options.mOptions[OptionID.vr180Turning].getBool()

proc getVRMirrorTexture(self: Options): bool {.impl: "options_getVRMirrorTexture".} =
  if not MceRenderDevice.instance[].checkFeatureSupport(MceRenderFeature(7)):
    return false
  Options.mOptions[OptionID.vrMirrorTexture].getBool()

proc getVRHandControlsItem(self: Options): bool {.impl: "options_getVRHandControlsItem".} =
  Options.mOptions[OptionID.vrHandControlsItem].getBool()

proc getVRHandControlsHUD(self: Options): bool {.impl: "options_getVRHandControlsHUD".} =
  Options.mOptions[OptionID.vrHandControlsHUD].getBool()

proc getVRHandPointer(self: Options): bool {.impl: "options_getVRHandPointer".} =
  Options.mOptions[OptionID.vrHandPointer].getBool()

proc getVRHandsVisible(self: Options): bool {.impl: "options_getVRHandsVisible".} =
  Options.mOptions[OptionID.vrHandsVisible].getBool()

proc setResetPlayerAlignment(self: Options, value: bool) {.impl: "options_setResetPlayerAlignment".} =
  BoolOption(Options.mOptions[OptionID.vrResetPlayerAlignment]).set(value)

proc getResetPlayerAlignment(self: Options): bool {.impl: "options_getResetPlayerAlignment".} =
  Options.mOptions[OptionID.vrResetPlayerAlignment].getBool()

proc setFancyGraphics(self: Options, value: bool) {.impl: "options_setFancyGraphics".} =
  BoolOption(Options.mOptions[OptionID.fancyGraphics]).set(value)

proc getFancyGraphics(self: Options): bool {.impl: "options_getFancyGraphics".} =
  Options.mOptions[OptionID.fancyGraphics].getBool()

proc getTransparentLeaves(self: Options): bool {.impl: "options_getTransparentLeaves".} =
  Options.mOptions[OptionID.fancyGraphics].getBool()

proc getSmoothLighting(self: Options): bool {.impl: "options_getSmoothLighting".} =
  Options.mOptions[OptionID.smoothLighting].getBool()

proc getPreferPolyTessellation(self: Options): bool {.impl: "options_getPreferPolyTessellation".} =
  Options.mOptions[OptionID.preferPolyTessellation].getBool()

proc getUseMouseForDigging(self: Options): bool {.impl: "options_getUseMouseForDigging".} =
  false

proc isLeftHanded(self: Options): bool {.impl: "options_isLeftHanded".} =
  Options.mOptions[OptionID.leftHanded].getBool()

proc getDestroyVibration(self: Options, mode: InputMode): bool {.impl: "options_getDestroyVibration".} =
  Options.mOptions[OptionID.destroyVibration].getBool(mode)

proc getAutoJump(self: Options, mode: InputMode): bool {.impl: "options_getAutoJump".} =
  if self.vrMode and not opt(OptionID.vrLivingRoomMode).getBool():
    return opt(OptionID.vrAutoJump).getBool()
  opt(OptionID.autoJump).getBool(mode)

proc getGamePadRemappingByType(self: Options, controllerType: ControllerType): GamePadRemappingLayout {.impl: "options_getGamePadRemappingByType".} =
  Options.mGamePadRemappings[int32(controllerType)]

proc setLanguage(self: Options, value: string) {.impl: "options_setLanguage".} =
  StringOption(Options.mOptions[OptionID.language]).set(value)

proc getLanguage(self: Options): string {.impl: "options_getLanguage".} =
  Options.mOptions[OptionID.language].getString()

proc setHideGui(self: Options, value: bool) {.impl: "options_setHideGui".} =
  BoolOption(Options.mOptions[if not self.vrMode: OptionID.hideGui else: OptionID.vrHideGui]).set(value)

proc getHideGui(self: Options): bool {.impl: "options_getHideGui".} =
  Options.mOptions[if not self.vrMode: OptionID.hideGui else: OptionID.vrHideGui].getBool()

proc setHideScreens(self: Options, value: bool) {.impl: "options_setHideScreens".} =
  BoolOption(Options.mOptions[OptionID.hideScreens]).set(value)

proc getHideScreens(self: Options): bool {.impl: "options_getHideScreens".} =
  Options.mOptions[OptionID.hideScreens].getBool()

proc setHideItemInHand(self: Options, value: bool) {.impl: "options_setHideItemInHand".} =
  BoolOption(Options.mOptions[OptionID.hideItemInHand]).set(value)

proc getHideItemInHand(self: Options): bool {.impl: "options_getHideItemInHand".} =
  Options.mOptions[OptionID.hideItemInHand].getBool()

proc setPlayerViewPerspective(self: Options, value: int32) {.impl: "options_setPlayerViewPerspective".} =
  Options.mOptions[OptionID.playerViewPerspective].set(value)

proc getPlayerViewPerspective(self: Options): int32 {.impl: "options_getPlayerViewPerspective".} =
  Options.mOptions[OptionID.playerViewPerspective].getInt()

proc getUIProfile(self: Options): int32 {.impl: "options_getUIProfile".} =
  Options.mOptions[OptionID.uiProfile].getInt()

proc setForceUseUnsortedPolys(self: Options, value: bool) {.impl: "options_setForceUseUnsortedPolys".} =
  BoolOption(Options.mOptions[OptionID.forceUseUnsortedPolys]).set(value)

proc getForceUseUnsortedPolys(self: Options): bool {.impl: "options_getForceUseUnsortedPolys".} =
  Options.mOptions[OptionID.forceUseUnsortedPolys].getBool()

proc setRenderDebug(self: Options, value: DebugHudOptions) {.impl: "options_setRenderDebug".} =
  Options.mOptions[OptionID.devRenderDebug].set(int32(value))

proc getRenderDebug(self: Options): DebugHudOptions {.impl: "options_getRenderDebug".} =
  DebugHudOptions(Options.mOptions[OptionID.devRenderDebug].getInt())

proc getGamma(self: Options): float32 {.impl: "options_getGamma".} =
  Options.mOptions[if not self.vrMode: OptionID.gamma else: OptionID.vrGamma].getFloat()

proc setMSAA(self: Options, value: int32) {.impl: "options_setMSAA".} =
  Options.mOptions[OptionID.msaa].set(value)

proc setVRMSAA(self: Options, value: int32) {.impl: "options_setVRMSAA".} =
  Options.mOptions[OptionID.vrMSAA].set(value)

proc setTexelAA(self: Options, value: bool) {.impl: "options_setTexelAA".} =
  BoolOption(opt(OptionID.texelAA)).set(value)
  self.optionValues.setTexelAA(value)

proc setFixedCamera(self: Options, value: bool) {.impl: "options_setFixedCamera".} =
  BoolOption(Options.mOptions[OptionID.fixedCamera]).set(value)

proc getFixedCamera(self: Options): bool {.impl: "options_getFixedCamera".} =
  Options.mOptions[OptionID.fixedCamera].getBool()

proc getGuiScale(self: Options): int32 {.impl: "options_getGuiScale".} =
  if not self.vrMode:
    return Options.mOptions[OptionID.guiScale].getInt()
  0

proc setSkinId(self: Options, value: string) {.impl: "options_setSkinId".} =
  StringOption(Options.mOptions[OptionID.skinId]).set(value)

proc getSkinId(self: Options): string {.impl: "options_getSkinId".} =
  Options.mOptions[OptionID.skinId].getString()

proc setLastCustomSkinId(self: Options, value: string) {.impl: "options_setLastCustomSkinId".} =
  StringOption(Options.mOptions[OptionID.lastCustomSkinId]).set(value)

proc getLastCustomSkinId(self: Options): string {.impl: "options_getLastCustomSkinId".} =
  Options.mOptions[OptionID.lastCustomSkinId].getString()

proc setRecentSkinIds(self: Options, skinIds: seq[string]) {.impl: "options_setRecentSkinIds".} =
  self.recentSkinIds = skinIds
  self.recentSkinIds.setLen(3)
  StringOption(opt(OptionID.recentSkin1)).set(self.recentSkinIds[0])
  StringOption(opt(OptionID.recentSkin2)).set(self.recentSkinIds[1])
  StringOption(opt(OptionID.recentSkin3)).set(self.recentSkinIds[2])

proc getRecentSkinIds(self: Options): seq[string] {.impl: "options_getRecentSkinIds".} =
  self.recentSkinIds.setLen(3)
  self.recentSkinIds[0] = opt(OptionID.recentSkin1).getString()
  self.recentSkinIds[1] = opt(OptionID.recentSkin2).getString()
  self.recentSkinIds[2] = opt(OptionID.recentSkin3).getString()
  self.recentSkinIds

proc setServerVisible(self: Options, value: bool) {.impl: "options_setServerVisible".} =
  BoolOption(Options.mOptions[OptionID.serverVisible]).set(value)

proc getServerVisible(self: Options): bool {.impl: "options_getServerVisible".} =
  Options.mOptions[OptionID.serverVisible].getBool()

proc setSplitControls(self: Options, value: bool) {.impl: "options_setSplitControls".} =
  BoolOption(Options.mOptions[OptionID.splitControls]).set(value)

proc getSplitControls(self: Options): bool {.impl: "options_getSplitControls".} =
  Options.mOptions[OptionID.splitControls].getBool()

proc getSwapJumpAndSneak(self: Options): bool {.impl: "options_getSwapJumpAndSneak".} =
  Options.mOptions[OptionID.swapJumpAndSneak].getBool()

proc getFancySkies(self: Options): bool {.impl: "options_getFancySkies".} =
  Options.mOptions[OptionID.fancySkies].getBool()

proc getDevAutoLoadLevel(self: Options): bool {.impl: "options_getDevAutoLoadLevel".} =
  Options.mOptions[OptionID.devAutoLoadLevel].getBool()

proc getDevShowChunkMap(self: Options): bool {.impl: "options_getDevShowChunkMap".} =
  Options.mOptions[OptionID.devShowChunkMap].getBool()

proc getDevCreateRealmWithoutPurchase(self: Options): bool {.impl: "options_getDevCreateRealmWithoutPurchase".} =
  Options.mOptions[OptionID.devCreateRealmWithoutPurchase].getBool()

proc getDevOffersUnlocked(self: Options): bool {.impl: "options_getDevOffersUnlocked".} =
  Options.mOptions[OptionID.devOffersUnlocked].getBool()

proc setDevRenderBoundingBoxes(self: Options, value: bool) {.impl: "options_setDevRenderBoundingBoxes".} =
  BoolOption(Options.mOptions[OptionID.devRenderBoundingBoxes]).set(value)

proc getDevRenderBoundingBoxes(self: Options): bool {.impl: "options_getDevRenderBoundingBoxes".} =
  Options.mOptions[OptionID.devRenderBoundingBoxes].getBool()

proc setDevRenderPaths(self: Options, value: bool) {.impl: "options_setDevRenderPaths".} =
  BoolOption(Options.mOptions[OptionID.devRenderPaths]).set(value)

proc getDevRenderPaths(self: Options): bool {.impl: "options_getDevRenderPaths".} =
  Options.mOptions[OptionID.devRenderPaths].getBool()

proc setDevRenderGoalState(self: Options, value: bool) {.impl: "options_setDevRenderGoalState".} =
  BoolOption(Options.mOptions[OptionID.devRenderGoalState]).set(value)

proc getDevRenderGoalState(self: Options): bool {.impl: "options_getDevRenderGoalState".} =
  Options.mOptions[OptionID.devRenderGoalState].getBool()

proc setDevRenderCoordinateSystems(self: Options, value: bool) {.impl: "options_setDevRenderCoordinateSystems".} =
  BoolOption(Options.mOptions[OptionID.devRenderCoordinateSystems]).set(value)

proc getDevRenderCoordinateSystems(self: Options): bool {.impl: "options_getDevRenderCoordinateSystems".} =
  Options.mOptions[OptionID.devRenderCoordinateSystems].getBool()

proc getDevResetClientId(self: Options): bool {.impl: "options_getDevResetClientId".} =
  Options.mOptions[OptionID.devResetClientId].getBool()

proc getDevEnableProfilerOutput(self: Options): bool {.impl: "options_getDevEnableProfilerOutput".} =
  Options.mOptions[OptionID.devEnableProfilerOutput].getBool()

proc getDevBenchmarkModeTime(self: Options): int32 {.impl: "options_getDevBenchmarkModeTime".} =
  Options.mOptions[OptionID.devBenchmarkModeTime].getInt()

proc getUseLocalServer(self: Options): bool {.impl: "options_getUseLocalServer".} =
  Options.mOptions[OptionID.devUseLocalServer].getBool()

proc getDevConnectionQuality(self: Options): int32 {.impl: "options_getDevConnectionQuality".} =
  Options.mOptions[OptionID.devConnectionQuality].getInt()

proc setDevLogFlushImmediate(self: Options, value: bool) {.impl: "options_setDevLogFlushImmediate".} =
  BoolOption(Options.mOptions[OptionID.devLogFlushImmediate]).set(value)

proc getDevLogFlushImmediate(self: Options): bool {.impl: "options_getDevLogFlushImmediate".} =
  Options.mOptions[OptionID.devLogFlushImmediate].getBool()

proc setDevLogTimestamp(self: Options, value: bool) {.impl: "options_setDevLogTimestamp".} =
  BoolOption(Options.mOptions[OptionID.devLogTimestamp]).set(value)

proc getDevLogTimestamp(self: Options): bool {.impl: "options_getDevLogTimestamp".} =
  Options.mOptions[OptionID.devLogTimestamp].getBool()

proc setDevLogTrace(self: Options, value: bool) {.impl: "options_setDevLogTrace".} =
  BoolOption(Options.mOptions[OptionID.devLogTrace]).set(value)

proc getDevLogTrace(self: Options): bool {.impl: "options_getDevLogTrace".} =
  Options.mOptions[OptionID.devLogTrace].getBool()

proc setDevLogAppend(self: Options, value: bool) {.impl: "options_setDevLogAppend".} =
  BoolOption(Options.mOptions[OptionID.devLogAppend]).set(value)

proc getDevLogAppend(self: Options): bool {.impl: "options_getDevLogAppend".} =
  Options.mOptions[OptionID.devLogTrace].getBool()

proc toggleDevLogPriorityFilter(self: Options, mask: int32) {.impl: "options_toggleDevLogPriorityFilter".} =
  let o = Options.mOptions[OptionID.devLogPriorityFilter]
  var v = o.getInt()
  if (v and mask) == 0:
    v = v or mask
  else:
    v = v and not mask
  o.set(v)

proc getDevLogPriorityFilter(self: Options): int32 {.impl: "options_getDevLogPriorityFilter".} =
  Options.mOptions[OptionID.devLogPriorityFilter].getInt()

proc toggleDevLogAreaFilter(self: Options, mask: int32) {.impl: "options_toggleDevLogAreaFilter".} =
  let o = Options.mOptions[OptionID.devLogAreaFilter]
  var v = o.getInt()
  if (v and mask) == 0:
    v = v or mask
  else:
    v = v and not mask
  o.set(v)

proc getDevLogAreaFilter(self: Options): int32 {.impl: "options_getDevLogAreaFilter".} =
  Options.mOptions[OptionID.devLogAreaFilter].getInt()

proc getLimitWorldSize(self: Options): bool {.impl: "options_getLimitWorldSize".} =
  Options.mOptions[OptionID.limitWorldSize].getBool()

proc setMultiPlayerGame(self: Options, value: bool) {.impl: "options_setMultiPlayerGame".} =
  BoolOption(Options.mOptions[OptionID.multiPlayerGame]).set(value)

proc getMultiPlayerGame(self: Options): bool {.impl: "options_getMultiPlayerGame".} =
  Options.mOptions[OptionID.multiPlayerGame].getBool()

proc setXboxLiveVisible(self: Options, value: bool) {.impl: "options_setXboxLiveVisible".} =
  BoolOption(Options.mOptions[OptionID.xboxLiveVisible]).set(value)

proc getHMDPositionDisplacement(self: Options): bool {.impl: "options_getHMDPositionDisplacement".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.hmdPositionDisplacement].getBool()
  false

proc setVRHeadSteering(self: Options, value: bool) {.impl: "options_setVRHeadSteering".} =
  BoolOption(Options.mOptions[OptionID.vrHeadSteering]).set(value)

proc getVRHeadSteering(self: Options): bool {.impl: "options_getVRHeadSteering".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.vrHeadSteering].getBool()
  false

proc getStutterTurn(self: Options): bool {.impl: "options_getStutterTurn".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.stutterTurn].getBool()
  false

proc getStutterTurnSound(self: Options): bool {.impl: "options_getStutterTurnSound".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.stutterTurnSound].getBool()
  false

proc getStutterConstantTimeMode(self: Options): bool {.impl: "options_getStutterConstantTimeMode".} =
  if self.vrMode and Options.mOptions[OptionID.vrComfortControls].getBool():
    return Options.mOptions[OptionID.stutterConstantTimeMode].getBool()
  true

proc getVRRightStickPitchAssistSteppings(self: Options): int32 {.impl: "options_getVRRightStickPitchAssistSteppings".} =
  Options.mOptions[OptionID.vrRightStickPitchAssistSteppings].getInt()

proc getVRRightStickPitchMaxAngle(self: Options): int32 {.impl: "options_getVRRightStickPitchMaxAngle".} =
  Options.mOptions[OptionID.vrRightStickPitchMaxAngle].getInt()

proc setHasEverLoggedIntoXbl(self: Options, value: bool) {.impl: "options_setHasEverLoggedIntoXbl".} =
  BoolOption(Options.mOptions[OptionID.hasEverLoggedIntoXbl]).set(value)

proc getHasEverLoggedIntoXbl(self: Options): bool {.impl: "options_getHasEverLoggedIntoXbl".} =
  Options.mOptions[OptionID.hasEverLoggedIntoXbl].getBool()

proc setHasChosenNotToSignInToXbl(self: Options, value: bool) {.impl: "options_setHasChosenNotToSignInToXbl".} =
  BoolOption(Options.mOptions[OptionID.hasChosenNotToSignInToXbl]).set(value)

proc getHasChosenNotToSignInToXbl(self: Options): bool {.impl: "options_getHasChosenNotToSignInToXbl".} =
  Options.mOptions[OptionID.hasChosenNotToSignInToXbl].getBool()

proc setRealmsInviteShowFriendsOption(self: Options, value: bool) {.impl: "options_setRealmsInviteShowFriendsOption".} =
  BoolOption(Options.mOptions[OptionID.realmsInviteShowFriendsOption]).set(value)

proc getRealmsInviteShowFriendsOption(self: Options): bool {.impl: "options_getRealmsInviteShowFriendsOption".} =
  Options.mOptions[OptionID.realmsInviteShowFriendsOption].getBool()

proc setNumberOfOwnedRealms(self: Options, value: int32) {.impl: "options_setNumberOfOwnedRealms".} =
  Options.mOptions[OptionID.numberOfOwnedRealms].set(value)

proc getNumberOfOwnedRealms(self: Options): int32 {.impl: "options_getNumberOfOwnedRealms".} =
  Options.mOptions[OptionID.numberOfOwnedRealms].getInt()

proc setNumberOfFriendsRealms(self: Options, value: int32) {.impl: "options_setNumberOfFriendsRealms".} =
  Options.mOptions[OptionID.numberOfFriendsRealms].set(value)

proc getNumberOfFriendsRealms(self: Options): int32 {.impl: "options_getNumberOfFriendsRealms".} =
  Options.mOptions[OptionID.numberOfFriendsRealms].getInt()

proc setCreateRealmUpsellCount(self: Options, value: int32) {.impl: "options_setCreateRealmUpsellCount".} =
  Options.mOptions[OptionID.createRealmUpsellCount].set(value)

proc getCreateRealmUpsellCount(self: Options): int32 {.impl: "options_getCreateRealmUpsellCount".} =
  Options.mOptions[OptionID.createRealmUpsellCount].getInt()

proc setShowRealmsTrialButtonFromPlayScreen(self: Options, value: bool) {.impl: "options_setShowRealmsTrialButtonFromPlayScreen".} =
  BoolOption(Options.mOptions[OptionID.showRealmsTrialButtonFromPlayScreen]).set(value)

proc getShowRealmsTrialButtonFromPlayScreen(self: Options): bool {.impl: "options_getShowRealmsTrialButtonFromPlayScreen".} =
  Options.mOptions[OptionID.showRealmsTrialButtonFromPlayScreen].getBool()

proc setCanUseCellularData(self: Options, value: bool) {.impl: "options_setCanUseCellularData".} =
  BoolOption(Options.mOptions[OptionID.canUseCellularData]).set(value)

proc getCanUseCellularData(self: Options): bool {.impl: "options_getCanUseCellularData".} =
  Options.mOptions[OptionID.canUseCellularData].getBool()

proc setRequireWebsocketEncryption(self: Options, value: bool) {.impl: "options_setRequireWebsocketEncryption".} =
  BoolOption(Options.mOptions[OptionID.requireWebsocketEncryption]).set(value)

proc getRequireWebsocketEncryption(self: Options): bool {.impl: "options_getRequireWebsocketEncryption".} =
  Options.mOptions[OptionID.requireWebsocketEncryption].getBool()

proc setChatTextToSpeechEnabled(self: Options, value: bool) {.impl: "options_setChatTextToSpeechEnabled".} =
  BoolOption(Options.mOptions[OptionID.canUseCellularData]).set(value)

proc getChatTextToSpeechEnabled(self: Options): bool {.impl: "options_getChatTextToSpeechEnabled".} =
  Options.mOptions[OptionID.chatTextToSpeechEnabled].getBool()

proc setUseIPv6Only(self: Options, value: bool) {.impl: "options_setUseIPv6Only".} =
  BoolOption(Options.mOptions[OptionID.devUseIPv6Only]).set(value)

proc getUseIPv6Only(self: Options): bool {.impl: "options_getUseIPv6Only".} =
  Options.mOptions[OptionID.devUseIPv6Only].getBool()

proc getXboxLiveSandbox(self: Options): string {.impl: "options_getXboxLiveSandbox".} =
  Options.xboxLiveSandbox

proc setRealmsEnvironment(self: Options, value: RealmsEnvironment) {.impl: "options_setRealmsEnvironment".} =
  Options.mOptions[OptionID.devRealmsEnvironment].set(int32(value))

proc getRealmsEnvironment(self: Options): RealmsEnvironment {.impl: "options_getRealmsEnvironment".} =
  RealmsEnvironment(Options.mOptions[OptionID.devRealmsEnvironment].getInt())

proc setRealmsEndpoint(self: Options, value: string) {.impl: "options_setRealmsEndpoint".} =
  StringOption(Options.mOptions[OptionID.devRealmsEndpoint]).set(value)

proc getRealmsEndpoint(self: Options): string {.impl: "options_getRealmsEndpoint".} =
  Options.realmsEndpoint

proc setRealmsEndpointPayment(self: Options, value: string) {.impl: "options_setRealmsEndpointPayment".} =
  StringOption(Options.mOptions[OptionID.devRealmsEndpointPayment]).set(value)

proc getRealmsEndpointPayment(self: Options): string {.impl: "options_getRealmsEndpointPayment".} =
  Options.realmsEndpointPayment

proc setRealmsRelyingParty(self: Options, value: string) {.impl: "options_setRealmsRelyingParty".} =
  StringOption(Options.mOptions[OptionID.devRealmsRelyingParty]).set(value)

proc getRealmsRelyingParty(self: Options): string {.impl: "options_getRealmsRelyingParty".} =
  Options.realmsEndpoint

proc setRealmsRelyingPartyPayment(self: Options, value: string) {.impl: "options_setRealmsRelyingPartyPayment".} =
  StringOption(Options.mOptions[OptionID.devRealmsRelyingPartyPayment]).set(value)

proc getRealmsRelyingPartyPayment(self: Options): string {.impl: "options_getRealmsRelyingPartyPayment".} =
  Options.realmsEndpointPayment

proc getKeyboardRemapping(T: typedesc[Options]): KeyboardRemappingLayout {.impl: "options_getKeyboardRemapping".} =
  Options.mKeyboardRemapping

proc getMotionControllerRemapping(T: typedesc[Options]): GamePadRemappingLayout {.impl: "options_getMotionControllerRemapping".} =
  Options.mMotionControllerRemapping

proc setStoreHasPurchasedCoins(self: Options, value: bool) {.impl: "options_setStoreHasPurchasedCoins".} =
  BoolOption(Options.mOptions[OptionID.storeHasPurchasedCoins]).set(value)

proc getStoreHasPurchasedCoins(self: Options): bool {.impl: "options_getStoreHasPurchasedCoins".} =
  Options.mOptions[OptionID.storeHasPurchasedCoins].getBool()
