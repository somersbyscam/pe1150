import api

proc construct(self: MinecraftInputHandler, client: ClientInstance) {.impl: "minecraftinputhandler_construct".} =
  self.lastGameMode = "gamePlayNormal"
  self.lastHoloUIMode = "screenGazeController"
  self.client = client
  self.interactActive = false
  self.mobEffects = false
  self.moveInputHandler = nil
  self.inputHandler = nil
  self.mappingFactory = nil
  self.bindingFactory = nil
  self.sneaking = false
  self.unk20 = false
  self.moving = false
  self.jumpButtonVisible = true
  self.sneakButtonVisible = true

  self.bindingFactory = newMinecraftBindingFactory(self)
  let vrMode = self.client.getHoloInput().isVRMode()
  let eduMode = self.client.isEduMode()
  self.mappingFactory = newMinecraftInputMappingFactory(vrMode, eduMode)
  self.inputHandler = newInputHandler(self.bindingFactory, self.mappingFactory, AppPlatform.singleton().getDefaultInputMode())
  self.mappingFactory.registerNames(self.inputHandler.getButtonRegistry()[])
  self.registerGamepadSpecificMappings()
  self.registerVoiceMappings()
  self.moveInputHandler = newMoveInputHandler(self.inputHandler, client.getOptions())
  self.registerInputHandlers()
  let mouseMapper = newMouseMapper()
  self.mouseMapper = mouseMapper
  self.inputHandler.registerInputDeviceMapper(newGazeGestureVoiceMapper())
  self.inputHandler.registerInputDeviceMapper(newKeyboardMapper())
  self.inputHandler.registerInputDeviceMapper(mouseMapper)
  self.inputHandler.registerInputDeviceMapper(newGamePadMapper())
  if (self.client.getHoloInput().holographicMode() and 0xff) == 0:
    self.inputHandler.registerInputDeviceMapper(newTouchMapper())
  self.inputHandler.registerInputDeviceMapper(newMotionControllerMapper())
  self.inputHandler.registerInputDeviceMapper(newDeviceButtonMapper())
  self.inputHandler.registerInputDeviceMapper(newBehaviorActionMapper(client.getMinecraftGame()))

proc registerButtonMappings(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_registerButtonMappings".} =
  self.mappingFactory.registerNames(self.inputHandler.getButtonRegistry()[])
  self.registerGamepadSpecificMappings()
  self.registerVoiceMappings()

proc registerInputHandlers(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_registerInputHandlers".} =
  let self {.cursor.} = self
  let ih = self.inputHandler
  template down(name: string, body: untyped) {.dirty.} =
    ih.registerButtonDownHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} = body, false)
  template up(name: string, body: untyped) {.dirty.} =
    ih.registerButtonUpHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} = body, false)
  ih.registerRawInputHandler(proc (id: int32, rawType: RawInputType, state: ButtonState, allowRemap: bool, client: ClientInstance) {.closure, raises: [].} =
    client.getScreen().handleRawInputEvent(id, rawType, state, allowRemap))
  down("button.pointer_pressed"): ClientInputCallbacks.handlePointerPressedButtonPress(client)
  down("button.pause"): ClientInputCallbacks.handlePauseButtonPress(client)
  down("button.inventory"): ClientInputCallbacks.handleInventoryButtonPress(client)
  down("button.open_crafting"): ClientInputCallbacks.handleCraftingButtonPress(client)
  down("button.drop"): ClientInputCallbacks.handleDropButtonPress(client)
  for slot in 1'i32 .. 9'i32:

    closureScope:
      let s = slot
      down("button.slot" & $s): ClientInputCallbacks.handleSlotSelectButtonPress(client, s)
  down("button.no_clip"): ClientInputCallbacks.handleToggleNoClipButtonPress(client)
  down("button.set_spawn"): ClientInputCallbacks.handleSetSpawnPositionButtonPress(client)
  down("button.show_chunk_map"): ClientInputCallbacks.handleToggleShowChunkMapButtonPress(client)
  down("button.enable_text_to_speech"): ClientInputCallbacks.handleToggleChatTextToSpeechButtonPress(client)
  down("button.show_worker_threads"): ClientInputCallbacks.handleDebugWorkerThreadsButtonPress(client)
  down("button.show_render_chunks"): ClientInputCallbacks.handleDebugRenderChunksButtonPress(client)
  down("button.show_debug_textures"): ClientInputCallbacks.handleDebugTexturesButtonPress(client)
  down("button.texel_aa"): ClientInputCallbacks.handleToggleTexelAAButtonPress(client)
  down("button.decrement_max_culling_steps"): ClientInputCallbacks.handleDecrementMaxCullingStepsButtonPress(client)
  down("button.increment_max_culling_steps"): ClientInputCallbacks.handleIncrementMaxCullingStepsButtonPress(client)
  down("button.next_avc_stat"): ClientInputCallbacks.handleNextAVCStatButtonPress(client)
  down("button.frame_timer_display"): ClientInputCallbacks.handleToggleFrameTimerDisplayButtonPress(client)
  down("button.fly_fast"): ClientInputCallbacks.handleToggleFlyFlastButtonPress(client)
  down("button.mobeffects"): ClientInputCallbacks.handleMobEffectsButtonPress(client)
  down("button.third_person_view"): ClientInputCallbacks.handleToggleThirdPersonViewButtonPress(client)
  down("button.player_mob_update"): ClientInputCallbacks.handleTogglePlayerUpdateMobsButtonPress(client)
  down("button.low_memory_warning"): ClientInputCallbacks.handleLowMemoryWarningButtonPress(client)
  down("button.day_cycle_active"): ClientInputCallbacks.handleToggleDayCycleActiveButtonPress(client)
  down("button.suspend_resume"): ClientInputCallbacks.handleSuspendResumeButtonPress(client)
  down("button.game_mode"): ClientInputCallbacks.handleToggleGameModeButtonPress(client)
  down("button.force_screens_type_pocket"): ClientInputCallbacks.handleToggleUIProfile(client)
  down("button.force_gui_scaling"): ClientInputCallbacks.handleUIScalingRuleChange(client)
  down("button.new_ui_debug"): ClientInputCallbacks.handleToggleEnableNewScreensDebugButtonPress(client)
  down("button.pick_debug_object"): ClientInputCallbacks.handlePickDebugObjectButtonPress(client)
  down("button.reload_ui_definitions"): ClientInputCallbacks.handleReloadUIDefinitions(client)
  down("button.reload_resource_packs"): ClientInputCallbacks.handleReloadResourcePacks(client)
  down("button.take_screenshot"):
    client.requestScreenshot(ScreenshotOptions(unk15: true))
  down("button.time_step_forward"): ClientInputCallbacks.handleTimeStepForwardButtonPress(client)
  down("button.drop_all_items"): ClientInputCallbacks.handleDropAllItemsButtonPress(client)
  down("button.render_debug"): ClientInputCallbacks.handleRenderDebugButtonPress(client)
  down("button.memory_stats"): ClientInputCallbacks.handleMemoryStatsButtonPress(client)
  down("button.destroy_or_attack"): ClientInputCallbacks.handleDestoryOrAttackButtonPress(client)
  down("button.build_or_interact"): ClientInputCallbacks.handleBuildOrInteractButtonPress(client)
  down("button.stick_cursor"): ClientInputCallbacks.handleStickCursorButtonPress(client)
  up("button.stick_cursor"): ClientInputCallbacks.handleStickCursorButtonRelease(client)
  down("button.turn_interact"): client.getGuiData().setShowProgress(true)
  down("button.destroy_or_interact"): ClientInputCallbacks.handleDestroyOrInteractButtonPress(client)
  down("button.build_or_attack"): ClientInputCallbacks.handleBuildOrAttackButtonPress(client)
  down("button.interact"): ClientInputCallbacks.handleInteractButtonPress(client)
  down("button.inventory_left"): ClientInputCallbacks.handleInventoryMoveButtonPress(client, -1)
  down("button.inventory_right"): ClientInputCallbacks.handleInventoryMoveButtonPress(client, 1)
  down("button.simulate_touch"): ClientInputCallbacks.handleToggleSimulateTouchButtonPress(client)
  down("button.paddle_left"): ClientInputCallbacks.handlePaddleButtonPress(client, Side(0))
  down("button.paddle_right"): ClientInputCallbacks.handlePaddleButtonPress(client, Side(1))
  down("button.dismount"): ClientInputCallbacks.handleDismountButtonPress(client)
  down("button.biome_display"): ClientInputCallbacks.handleBiomeDisplayButtonPress(client)
  down("button.decrease_render_distance"): ClientInputCallbacks.handleDecreaseRenderDistanceButtonPress(client)
  down("button.increase_render_distance"): ClientInputCallbacks.handleIncreaseRenderDistanceButtonPress(client)
  down("button.hotbar_drop_all"): ClientInputCallbacks.handleDropAllButtonPress(client)
  down("button.hide_jump_button"): self.jumpButtonVisible = false
  down("button.hide_sneak_button"): self.sneakButtonVisible = false
  down("button.chat"): ClientInputCallbacks.handleChatButtonRelease(client)
  up("button.toggle_livingroom"): ClientInputCallbacks.handleToggleLivingroomButtonRelease(client)
  up("button.interactwithtoast"): ClientInputCallbacks.handleToastInteractButtonRelease(client)
  down("button.console"): ClientInputCallbacks.handleConsoleButtonRelease(client)
  up("button.pointer_pressed"): ClientInputCallbacks.handlePointerPressedButtonRelease(client)
  up("button.next_avc_stat"): ClientInputCallbacks.handleNextAVCStatButtonRelease(client)
  up("button.destroy_or_attack"): ClientInputCallbacks.handleAttackActionButtonRelease(client)
  up("button.build_or_interact"): ClientInputCallbacks.handleBuildActionButtonRelease(client)
  up("button.turn_interact"): client.getGuiData().setShowProgress(false)
  up("button.destroy_or_interact"): ClientInputCallbacks.handleBuildActionButtonRelease(client)
  up("button.build_or_attack"): ClientInputCallbacks.handleBuildActionButtonRelease(client)
  up("button.interact"): ClientInputCallbacks.handleBuildActionButtonRelease(client)
  up("button.creative_select"): ClientInputCallbacks.handleCreativeBlockSelectButtonRelease(client)
  up("button.paddle_left"): ClientInputCallbacks.handlePaddleButtonRelease(client, Side(0))
  up("button.creative_select_with_data"): ClientInputCallbacks.handleCreativeBlockSelectButtonReleaseWithData(client)
  up("button.paddle_right"): ClientInputCallbacks.handlePaddleButtonRelease(client, Side(1))
  up("button.hide_jump_button"): self.jumpButtonVisible = true
  up("button.hide_sneak_button"): self.sneakButtonVisible = true
  up("button.switch_to_controller"): ClientInputCallbacks.handleSetGazeControllerMode(client)
  up("button.switch_to_vr_controller"): ClientInputCallbacks.handleSetGazeControllerMode(client)
  ih.registerTextCharHandler(proc (text: string, keyboardClosed: bool, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleTextChar(client, text, keyboardClosed, focusImpact))
  ih.registerCaretLocationHandler(proc (caretLocation: int32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleCaretLocation(client, caretLocation, focusImpact))
  ih.registerPointerLocationHandler(proc (data: PointerLocationEventData, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    if client.getHoloInput().isFeatureEnabled(0x80):
      ClientInputCallbacks.handlePointerLocationWithGazeOverride(client)
    else:
      discard ClientInputCallbacks.handlePointerLocation(client, data, focusImpact))
  for dir in 0'i32 .. 3'i32:

    closureScope:
      let d = dir
      ih.registerDirectionHandler(DirectionId(d), proc (x: float32, y: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
        ClientInputCallbacks.handleDirection(client, DirectionId(d), x, y, focusImpact))
  ih.registerInputModeHandler(proc (mode: InputMode, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleInputModeChanged(client, mode))
  self.registerMenuButton("button.menu_ok", true, false)
  self.registerMenuButton("button.menu_select", false, false)
  self.registerMenuButton("button.menu_secondary_select", false, false)
  self.registerMenuButton("button.menu_auto_place", false, false)
  self.registerMenuButton("button.menu_cancel", false, false)
  self.registerMenuButton("button.menu_inventory_cancel", true, false)
  self.registerMenuButton("button.menu_inventory_drop", true, false)
  self.registerMenuButton("button.menu_inventory_drop_all", true, false)
  self.registerMenuButton("button.menu_up", true, true)
  self.registerMenuButton("button.menu_down", true, true)
  self.registerMenuButton("button.menu_left", true, true)
  self.registerMenuButton("button.menu_right", true, true)
  self.registerMenuButton("button.menu_tab_left", true, false)
  self.registerMenuButton("button.menu_tab_right", true, false)
  self.registerMenuButton("button.menu_clear", false, false)
  self.registerMenuButton("button.controller_select", false, false)
  self.registerMenuButton("button.controller_secondary_select", false, false)
  self.registerMenuButton("button.chat", true, false)
  self.registerMenuButton("button.console", true, false)
  self.registerMenuButton("button.open_dev_console", true, false)
  for slot in [1, 2, 3, 4, 5, 6, 7, 8, 9, 0]:
    self.registerMenuButton("button.slot" & $slot, true, false)
  self.registerMenuButton("button.inventory_right", false, false)
  self.registerMenuButton("button.inventory_left", false, false)
  self.registerMenuButton("button.hide_gui", false, false)
  self.registerMenuButton("button.menu_vr_realign", true, false)
  self.registerMenuButton("button.menu_autocomplete", false, false)
  self.registerMenuButton("button.menu_autocomplete_back", false, false)
  self.registerMenuButton("button.menu_textedit_up", false, false)
  self.registerMenuButton("button.menu_textedit_down", false, false)
  self.registerMenuButton("button.mobeffects", true, false)
  ih.registerVectorHandler(proc (id: int16, x: float32, y: float32, z: float32, focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleVectorInput(client, id, x, y, z, focusImpact))
  down("button.dictationEvent"): ClientInputCallbacks.handleDictationEvent(client)
  const voiceButtons = [
    "button.holo_zoom_in", "button.holo_zoom_out", "button.holo_zoom_max", "button.holo_zoom_min",
    "button.holo_lightningbolt", "button.holo_raiseworld", "button.holo_lowerworld", "button.holo_follow",
    "button.holo_stopfollow", "button.holo_follownext", "button.advancetime_sunrise", "button.advancetime_morning",
    "button.advancetime_afternoon", "button.advancetime_evening", "button.advancetime_midnight", "button.holo_placescreen",
    "button.holo_placeviewer", "button.holo_goback", "button.holo_screenmode", "button.holo_realitymode",
    "button.holo_realitymode_VR", "button.holo_realitymode_reality", "button.holo_autoalign", "button.holo_pan",
    "button.holo_rotate", "button.holo_tilt", "button.holo_pivotleft", "button.holo_pivotright",
    "button.holo_zoom_mode", "button.holo_screen_2d", "button.holo_screen_3d", "button.holo_small_screen",
    "button.holo_medium_screen", "button.holo_large_screen", "button.holo_huge_screen", "button.holo_mark"]
  for i in 0 ..< voiceButtons.len:

    closureScope:
      let kind = int32(i)
      down(voiceButtons[i]): ClientInputCallbacks.handleCommandEvent(client, VoiceCommand(kind: kind))
  down("button.holo_debug_toggle_thirdperson"): ClientInputCallbacks.handleCommandEvent(client, VoiceCommand(kind: 0x26))
  down("button.holo_debug_toggle_lsr"): ClientInputCallbacks.handleDebugToggleLSRCommand(client)
  down("button.holo_debug_toggle_anchors"): ClientInputCallbacks.handleDebugToggleAnchorsCommand(client)

proc destruct(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_destruct".} =
  self.mappingFactory = nil
  self.bindingFactory = nil
  self.moveInputHandler = nil
  if self.inputHandler != nil:
    destruct(self.inputHandler)
  self.inputHandler = nil

proc onMobEffectsChanged(self: MinecraftInputHandler, layout: MobEffectsLayout) {.impl: "minecraftinputhandler_onMobEffectsChanged".} =
  self.bindingFactory.mobEffectsArea = layout.getTouchArea()

proc onToastChanged(self: MinecraftInputHandler, area: RectangleArea) {.impl: "minecraftinputhandler_onToastChanged".} =
  self.bindingFactory.toastArea = area

proc onConfigChanged(self: MinecraftInputHandler, config: Config) {.impl: "minecraftinputhandler_onConfigChanged".} =
  self.bindingFactory.onConfigChanged(config)
  self.mappingFactory.onConfigChanged(config)
  self.inputHandler.refreshInputMapping()
  self.inputHandler.setWindowSize(config.getWidth(), config.getHeight())

proc onControllerTypeChanged(self: MinecraftInputHandler, config: Config) {.impl: "minecraftinputhandler_onControllerTypeChanged".} =
  self.mappingFactory.onConfigChanged(config)
  self.inputHandler.refreshInputMapping()

proc tick(self: MinecraftInputHandler, client: ClientInstance) {.impl: "minecraftinputhandler_tick".} =
  self.inputHandler.tick(client)

proc render(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_render".} =
  let context = newMinecraftInputRenderContext(self.client)
  self.inputHandler.render(context)
  destruct(context)

proc clearInputDeviceQueues(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_clearInputDeviceQueues".} =
  self.inputHandler.clearInputDeviceQueues()

proc setSuspendInput(self: MinecraftInputHandler, suspend: bool) {.impl: "minecraftinputhandler_setSuspendInput".} =
  self.inputHandler.setSuspendInput(suspend)

proc setDisableInput(self: MinecraftInputHandler, disable: bool) {.impl: "minecraftinputhandler_setDisableInput".} =
  self.inputHandler.setDisableInput(disable)

proc getCurrentInputMode(self: MinecraftInputHandler): InputMode {.impl: "minecraftinputhandler_getCurrentInputMode".} =
  self.inputHandler.getCurrentInputMode()

proc setInputBindingMode(self: MinecraftInputHandler, mode: InputBindingMode) {.impl: "minecraftinputhandler_setInputBindingMode".} =
  self.inputHandler.setInputBindingMode(mode)

proc getCursorPos(self: MinecraftInputHandler, x: var float32, y: var float32) {.impl: "minecraftinputhandler_getCursorPos".} =
  x = 0
  y = 0
  if self.inputHandler.getCurrentInputMode() == InputMode.mouse:
    self.mouseMapper.getCursorPos(x, y)

proc getNameRegistry(self: MinecraftInputHandler): ref NameRegistry {.impl: "minecraftinputhandler_getNameRegistry".} =
  self.inputHandler.getButtonRegistry()

proc getNameId(self: MinecraftInputHandler, name: string): int32 {.impl: "minecraftinputhandler_getNameId".} =
  int32(int16(self.inputHandler.getButtonRegistry()[].getNameId(name)))

proc getBindingFactory(self: MinecraftInputHandler): MinecraftBindingFactory {.impl: "minecraftinputhandler_getBindingFactory".} =
  self.bindingFactory

proc getInputEventQueue(self: MinecraftInputHandler): ref InputEventQueue {.impl: "minecraftinputhandler_getInputEventQueue".} =
  self.inputHandler.getInputEventQueue()

proc pushInputMapping(self: MinecraftInputHandler, a0: bool) {.impl: "minecraftinputhandler_pushInputMapping".} =
  if a0:
    self.inputHandler.pushInputMapping(self.lastGameMode)
  elif (self.client.getHoloInput().holographicMode() and 0xff) == 0:
    if not self.client.isInBedScreen():
      self.inputHandler.pushInputMapping("screen")
    else:
      self.inputHandler.pushInputMapping("screenBed")
  else:
    self.inputHandler.pushInputMapping(self.lastHoloUIMode)

proc popInputMapping(self: MinecraftInputHandler, restoreGameMode: bool) {.impl: "minecraftinputhandler_popInputMapping".} =
  self.inputHandler.popInputMapping()
  if restoreGameMode:
    self.inputHandler.updateInputMapping(self.lastGameMode)

proc updateInputMode(self: MinecraftInputHandler, mode: GamePlayInputMode) {.impl: "minecraftinputhandler_updateInputMode".} =
  case int32(mode)
  of 1: self.lastGameMode = "gamePlayBoating"
  of 2: self.lastGameMode = "gamePlayFlying"
  of 3:
    self.lastGameMode = "screenBed"
    return
  of 4: self.lastGameMode = "gamePlayMinecart"
  of 5: self.lastGameMode = "gamePlayRiding"
  else: self.lastGameMode = "gamePlayNormal"
  if self.client.isInGame():
    self.inputHandler.updateInputMapping(self.lastGameMode)

proc updateHoloUIInputMode(self: MinecraftInputHandler, mode: HoloUIInputMode, a1: bool) {.impl: "minecraftinputhandler_updateHoloUIInputMode".} =
  if self.inputHandler != nil:
    let down = self.inputHandler.areButtonsDown()
    if not a1 and down:
      return
  if int32(mode) == 3: self.lastHoloUIMode = "screenVRMouse"
  elif int32(mode) == 2: self.lastHoloUIMode = "screenGazeController"
  else: self.lastHoloUIMode = "screen"
  if not self.client.isInGame():
    if self.inputHandler.getCurrentInputMapping() == "gamePadRemappingBinding":
      return
    self.inputHandler.updateInputMappingWithFlush(self.lastHoloUIMode)
  ClientInputCallbacks.handleHoloInputModeChanged(self.client, mode)

proc useFreeformPickDirection(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_useFreeformPickDirection".} =
  if self.inputHandler.getCurrentInputMode() == InputMode.touch:
    not self.client.getOptions().getSplitControls()
  else:
    false

proc canInteract(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_canInteract".} =
  if self.client.getLevel() != nil:
    let player = self.client.getLocalPlayer()
    var item = if player == nil: addr ItemInstance.EMPTY_ITEM else: player.getSelectedItem()
    if not item.valid or item.item == nil or item[].isNull() or not item.item.requiresInteract():
      item = addr ItemInstance.EMPTY_ITEM
    if item.valid and item.item != nil and not item[].isNull():
      return true
    let level = self.client.getLevel()
    if level != nil and level.getHitResult().kind == hrtEntity and level.getHitResult().entity != nil:
      return true
  false

proc interactWithItem(self: MinecraftInputHandler): ptr ItemInstance {.impl: "minecraftinputhandler_interactWithItem".} =
  let player = self.client.getLocalPlayer()
  var item = if player == nil: addr ItemInstance.EMPTY_ITEM else: player.getSelectedItem()
  if not item.valid or item.item == nil or item[].isNull() or not item.item.requiresInteract():
    return addr ItemInstance.EMPTY_ITEM
  item

proc interactWithEntity(self: MinecraftInputHandler): Entity {.impl: "minecraftinputhandler_interactWithEntity".} =
  let level = self.client.getLevel()
  if level != nil:
    if level.getHitResult().kind == hrtEntity:
      return level.getHitResult().entity
  nil

proc canPaddle(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_canPaddle".} =
  let player = self.client.getLocalPlayer()
  if player == nil or player.ride == nil or not player.ride.hasCategory(EntityCategory(0x20100)):
    return false
  player.getUniqueID() == player.ride.riderIDs[0]

proc isMovingForward(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_isMovingForward".} =
  self.moveInputHandler.isMovingForward()

proc showBoatExit(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_showBoatExit".} =
  if not self.canInteract():
    let player = self.client.getLocalPlayer()
    if player != nil and player.ride != nil and player.ride.hasCategory(EntityCategory(0x20100)):
      return true
  false

proc showJumpButton(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_showJumpButton".} =
  self.jumpButtonVisible

proc showSneakButton(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_showSneakButton".} =
  self.sneakButtonVisible

proc getInteractText(self: MinecraftInputHandler): string {.impl: "minecraftinputhandler_getInteractText".} =
  let player = self.client.getLocalPlayer()
  if player == nil: ""
  else: player.getInteractText()

proc getBoatExitText(self: MinecraftInputHandler): string {.impl: "minecraftinputhandler_getBoatExitText".} =
  let player = self.client.getLocalPlayer()
  if player == nil or player.ride == nil or not player.ride.hasCategory(EntityCategory(0x20100)):
    return ""
  Boat(player.ride).getExitText(self.inputHandler.getCurrentInputMode() != InputMode.mouse)

proc getLastGameMode(self: MinecraftInputHandler): string {.impl: "minecraftinputhandler_getLastGameMode".} =
  self.lastGameMode

proc getLastHoloUIMode(self: MinecraftInputHandler): string {.impl: "minecraftinputhandler_getLastHoloUIMode".} =
  self.lastHoloUIMode

proc getCurrentInputMapping(self: MinecraftInputHandler): string {.impl: "minecraftinputhandler_getCurrentInputMapping".} =
  self.inputHandler.getCurrentInputMapping()

proc isMoving(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_isMoving".} =
  self.moving

proc isSneaking(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_isSneaking".} =
  self.sneaking

proc isCreativeMode(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_isCreativeMode".} =
  self.creativeMode

proc hasMobEffects(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_hasMobEffects".} =
  self.mobEffects

proc hasToast(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_hasToast".} =
  self.client.getToastManager()[].getCurrentToast() != nil

proc allowPicking(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_allowPicking".} =
  if self.inputHandler.getCurrentInputMode() == InputMode.touch:
    self.interactActive
  else:
    true

proc allowInteract(self: MinecraftInputHandler): bool {.impl: "minecraftinputhandler_allowInteract".} =
  true

proc updatePlayerState(self: MinecraftInputHandler, player: Player) {.impl: "minecraftinputhandler_updatePlayerState".} =
  let flying = player.abilities.getBool("flying")
  if self.unk20 != flying:
    if not self.client.getLocalPlayer().isRiding():
      self.updateInputMode(GamePlayInputMode(int32(flying) * 2))
  self.unk20 = flying
  let dx = player.pos.x - player.posOld.x
  let dy = player.pos.y - player.posOld.y
  let dz = player.pos.z - player.posOld.z
  self.moving = dz * dz + dx * dx + dy * dy > 0.009999999776482582'f32
  self.sneaking = player.isSneaking()
  self.mobEffects = player.getActiveEffectCount() > 0
  self.creativeMode = player.abilities.getBool("instabuild")

proc resetPlayerState(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_resetPlayerState".} =
  self.mobEffects = false
  self.unk20 = false
  self.moving = false
  self.sneaking = false
  self.creativeMode = false
  self.lastGameMode = "gamePlayNormal"
  if self.client.isInGame():
    self.inputHandler.updateInputMapping(self.lastGameMode)

proc resetPlayerMovement(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_resetPlayerMovement".} =
  self.moveInputHandler.clearMovementState()

proc getMoveTurnInput(self: MinecraftInputHandler): MoveInputHandler {.impl: "minecraftinputhandler_getMoveTurnInput".} =
  self.moveInputHandler

proc updateInteractActiveState(self: MinecraftInputHandler, active: bool) {.impl: "minecraftinputhandler_updateInteractActiveState".} =
  self.interactActive = active

proc getHoloUIInputMode(self: MinecraftInputHandler): HoloUIInputMode {.impl: "minecraftinputhandler_getHoloUIInputMode".} =
  if self.lastHoloUIMode == "screenGazeController": HoloUIInputMode(2)
  elif self.lastHoloUIMode == "screen": HoloUIInputMode(1)
  elif self.lastHoloUIMode == "screenVRMouse": HoloUIInputMode(3)
  else: HoloUIInputMode(0)

proc registerGamepadSpecificMappings(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_registerGamepadSpecificMappings".} =
  self.inputHandler.getButtonRegistry()[].registerName("button.fly_down_slow")
  self.inputHandler.getButtonRegistry()[].registerName("button.fly_up_slow")
  self.inputHandler.getButtonRegistry()[].registerName("button.interactwithtoast")

proc registerVoiceMappings(self: MinecraftInputHandler) {.impl: "minecraftinputhandler_registerVoiceMappings".} =
  self.inputHandler.getButtonRegistry()[].registerName("button.dictationEvent")
  var commands: seq[VoiceCommandData]
  MinecraftInputHandler.loadVoiceMappings(commands)
  for cmd in commands:
    self.inputHandler.getButtonRegistry()[].registerName(cmd.name)
    let id = self.inputHandler.getButtonRegistry()[].getNameId(cmd.name)
    self.client.getVoiceSystem().addCommand(cmd.grammar, id, cmd.phrase, cmd.confidence)
  self.client.getVoiceSystem().finalizeCommands()

proc loadVoiceMappings(T: typedesc[MinecraftInputHandler], commands: var seq[VoiceCommandData]) {.impl: "minecraftinputhandler_loadVoiceMappings".} =
  const table: array[104, (string, string, int32, float32)] = [
    ("button.holo_zoom_in", "closer", 3'i32, 0.35'f32),
    ("button.holo_zoom_in", "closer", 2'i32, 0.35'f32),
    ("button.holo_zoom_out", "back", 3'i32, 0.35'f32),
    ("button.holo_zoom_out", "back", 2'i32, 0.35'f32),
    ("button.holo_zoom_max", "close up", 3'i32, 0.35'f32),
    ("button.holo_zoom_max", "close up", 2'i32, 0.35'f32),
    ("button.holo_zoom_min", "overview", 3'i32, 0.25'f32),
    ("button.holo_zoom_min", "overview", 2'i32, 0.25'f32),
    ("button.holo_lightningbolt", "lightningstrike", 3'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lightning strike", 3'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lightingstrike", 3'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lighting strike", 3'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lightningstrike", 2'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lightning strike", 2'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lightingstrike", 2'i32, 0.2'f32),
    ("button.holo_lightningbolt", "lighting strike", 2'i32, 0.2'f32),
    ("button.holo_raiseworld", "raise", 3'i32, 0.4'f32),
    ("button.holo_raiseworld", "raise", 2'i32, 0.4'f32),
    ("button.holo_lowerworld", "lower", 3'i32, 0.4'f32),
    ("button.holo_lowerworld", "lower", 2'i32, 0.4'f32),
    ("button.holo_follow", "follow", 2'i32, 0.25'f32),
    ("button.holo_follow", "follow player", 2'i32, 0.25'f32),
    ("button.holo_stopfollow", "stop following", 3'i32, 0.25'f32),
    ("button.holo_follownext", "next player", 3'i32, 0.25'f32),
    ("button.advancetime_sunrise", "time sunrise", 3'i32, 0.35'f32),
    ("button.advancetime_sunrise", "time sunrise", 2'i32, 0.35'f32),
    ("button.advancetime_morning", "time morning", 3'i32, 0.35'f32),
    ("button.advancetime_morning", "time morning", 2'i32, 0.35'f32),
    ("button.advancetime_afternoon", "time afternoon", 3'i32, 0.35'f32),
    ("button.advancetime_afternoon", "time afternoon", 2'i32, 0.35'f32),
    ("button.advancetime_evening", "time evening", 3'i32, 0.35'f32),
    ("button.advancetime_evening", "time evening", 2'i32, 0.35'f32),
    ("button.advancetime_midnight", "time midnight", 3'i32, 0.35'f32),
    ("button.advancetime_midnight", "time midnight", 2'i32, 0.35'f32),
    ("button.holo_playspace", "playspace", 3'i32, 0.3'f32),
    ("button.holo_playspace", "play space", 3'i32, 0.3'f32),
    ("button.holo_playspace", "playspace", 2'i32, 0.3'f32),
    ("button.holo_playspace", "play space", 2'i32, 0.3'f32),
    ("button.holo_playspace", "playspace", 1'i32, 0.3'f32),
    ("button.holo_playspace", "play space", 1'i32, 0.3'f32),
    ("button.holo_placescreen", "place screen", 0'i32, 0.2'f32),
    ("button.holo_placescreen", "playscreen", 0'i32, 0.2'f32),
    ("button.holo_placeviewer", "place world", 0'i32, 0.2'f32),
    ("button.holo_placeviewer", "playsworld", 0'i32, 0.2'f32),
    ("button.holo_goback", "go back", 0'i32, 0.25'f32),
    ("button.holo_goback", "goback", 0'i32, 0.25'f32),
    ("button.holo_viewermode", "create world", 0'i32, 0.25'f32),
    ("button.holo_viewermode", "create world", 1'i32, 0.25'f32),
    ("button.holo_viewermode", "create world", 4'i32, 0.25'f32),
    ("button.holo_realitymode", "reality mode", 1'i32, 0.2'f32),
    ("button.holo_realitymode", "reality mode", 3'i32, 0.2'f32),
    ("button.holo_realitymode", "reality mode", 2'i32, 0.2'f32),
    ("button.holo_realitymode", "wrap around mode", 1'i32, 0.2'f32),
    ("button.holo_realitymode", "wrap around mode", 3'i32, 0.2'f32),
    ("button.holo_realitymode", "wrap around mode", 2'i32, 0.2'f32),
    ("button.holo_realitymode_VR", "wrap around mode", 4'i32, 0.2'f32),
    ("button.holo_realitymode_reality", "reality mode", 4'i32, 0.2'f32),
    ("button.holo_screenmode", "create screen", 0'i32, 0.2'f32),
    ("button.holo_screenmode", "create screen", 3'i32, 0.2'f32),
    ("button.holo_screenmode", "create screen", 2'i32, 0.2'f32),
    ("button.holo_screenmode", "create screen", 4'i32, 0.2'f32),
    ("button.holo_autoalign", "auto align", 0'i32, 0.25'f32),
    ("button.holo_autoalign", "autoalign", 0'i32, 0.25'f32),
    ("button.holo_autoalign", "autoaline", 0'i32, 0.25'f32),
    ("button.holo_pan", "explore", 3'i32, 0.25'f32),
    ("button.holo_pan", "explore", 2'i32, 0.25'f32),
    ("button.holo_pan", "grab", 0'i32, 0.25'f32),
    ("button.holo_pan", "move", 0'i32, 0.25'f32),
    ("button.holo_rotate", "rotate", 0'i32, 0.25'f32),
    ("button.holo_rotate", "turn", 0'i32, 0.25'f32),
    ("button.holo_tilt", "tilt", 0'i32, 0.25'f32),
    ("button.holo_zoom_mode", "resize", 1'i32, 0.3'f32),
    ("button.holo_zoom_mode", "resize", 0'i32, 0.3'f32),
    ("button.holo_zoom_mode", "zoom", 3'i32, 0.3'f32),
    ("button.holo_zoom_mode", "zoom", 2'i32, 0.3'f32),
    ("button.holo_pivotleft", "pivot left", 3'i32, 0.3'f32),
    ("button.holo_pivotleft", "pivot left", 2'i32, 0.3'f32),
    ("button.holo_pivotright", "pivot right", 3'i32, 0.3'f32),
    ("button.holo_pivotright", "pivot right", 2'i32, 0.3'f32),
    ("button.holo_screen_2d", "two dee", 1'i32, 0.3'f32),
    ("button.holo_screen_3d", "three dee", 1'i32, 0.3'f32),
    ("button.holo_small_screen", "small tee vee", 0'i32, 0.25'f32),
    ("button.holo_small_screen", "small tee vee", 1'i32, 0.25'f32),
    ("button.holo_small_screen", "small tee vee", 4'i32, 0.25'f32),
    ("button.holo_medium_screen", "medium tee vee", 0'i32, 0.25'f32),
    ("button.holo_medium_screen", "medium tee vee", 1'i32, 0.25'f32),
    ("button.holo_medium_screen", "medium tee vee", 4'i32, 0.25'f32),
    ("button.holo_large_screen", "large tee vee", 0'i32, 0.25'f32),
    ("button.holo_large_screen", "large tee vee", 1'i32, 0.25'f32),
    ("button.holo_large_screen", "large tee vee", 4'i32, 0.25'f32),
    ("button.holo_huge_screen", "huge tee vee", 0'i32, 0.25'f32),
    ("button.holo_huge_screen", "huge tee vee", 1'i32, 0.25'f32),
    ("button.holo_huge_screen", "huge tee vee", 4'i32, 0.25'f32),
    ("button.holo_mark", "mark that", 3'i32, 0.25'f32),
    ("button.holo_mark", "mark that", 2'i32, 0.25'f32),
    ("button.holo_debug_toggle_lsr", "debug l s r", 2'i32, 0.25'f32),
    ("button.holo_debug_toggle_lsr", "debug l s r", 3'i32, 0.25'f32),
    ("button.holo_debug_toggle_lsr", "debug l s r", 1'i32, 0.25'f32),
    ("button.holo_debug_toggle_lsr", "debug l s r", 0'i32, 0.25'f32),
    ("button.holo_debug_toggle_anchors", "debug anchors", 2'i32, 0.25'f32),
    ("button.holo_debug_toggle_anchors", "debug anchors", 3'i32, 0.25'f32),
    ("button.holo_debug_toggle_anchors", "debug anchors", 1'i32, 0.25'f32),
    ("button.holo_debug_toggle_anchors", "debug anchors", 0'i32, 0.25'f32),
    ("button.holo_debug_toggle_thirdperson", "third person", 4'i32, 0.25'f32)]
  for row in table:
    commands.add VoiceCommandData(name: row[0], phrase: row[1], grammar: MCGrammar(row[2]), confidence: row[3])

proc registerMenuButton(self: MinecraftInputHandler, name: string, a1: bool, a2: bool) {.impl: "minecraftinputhandler_registerMenuButton".} =
  let self {.cursor.} = self
  let id = self.inputHandler.getButtonRegistry()[].getNameId(name)
  self.inputHandler.registerButtonDownHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleMenuButtonPress(client, id, focusImpact), a1)
  self.inputHandler.registerButtonUpHandler(name, proc (focusImpact: FocusImpact, client: ClientInstance) {.closure, raises: [].} =
    ClientInputCallbacks.handleMenuButtonRelease(client, id, focusImpact)
    if a2 and not self.inputHandler.areButtonsDown():
      ClientInputCallbacks.handleSetGazeControllerMode(client), a1)
