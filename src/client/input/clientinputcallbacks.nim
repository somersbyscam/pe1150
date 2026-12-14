import api

proc construct(self: ClientInputCallbacks) {.impl: "clientinputcallbacks_construct".} =
  discard

proc destruct(self: ClientInputCallbacks) {.impl: "clientinputcallbacks_destruct".} =
  discard

proc nextActionTime(client: ClientInstance): int64 =
  client.unk50

proc delayNextAction(client: ClientInstance) =
  client.unk50 = steadyClockNowNs() +% 200000000'i64

proc handleInventoryButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleInventoryButtonPress".} =
  if not client.isScreenReplaceable():
    return
  if client.getLocalPlayer() != nil:
    if client.getLocalPlayer().isRiding():
      if client.getLocalPlayer().canOpenContainerScreen():
        if client.getLevel().isClientSide():
          let id = client.getLocalPlayer().ride.getRuntimeID()
          client.getServerData().getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 6, targetId: id))
          return
        let component = client.getLocalPlayer().ride.getContainerComponent()
        if component != nil and component.container.getContainerType() != ctFixedInventory:
          discard component.openContainer(client.getLocalPlayer())
          return
  client.getScreenChooser().pushInventoryScreen(CraftingType(0))

proc handlePointerPressedButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handlePointerPressedButtonPress".} =
  if client.isPrimaryClient():
    let point = Vec2(x: client.lastPointerLocation.x, y: client.lastPointerLocation.y)
    if client.getToastManager()[].handleToastClicked(point):
      return
  client.getScreen().handlePointerPressed(true)
  if client.getLocalPlayer() != nil:
    if client.getGuiData().wasToolbarClicked():
      return
  client.getInput().updateInteractActiveState(true)

proc handlePauseButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handlePauseButtonPress".} =
  if client.isScreenReplaceable():
    client.getScreenChooser().pushPauseScreen()
  client.checkForPiracy()

proc handleChatButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleChatButtonRelease".} =
  if not client.isScreenReplaceable() and not client.isInBedScreen():
    return
  client.getScreenStack()[].setBufferTextCharEvents(true)
  client.getScreenChooser().pushChatScreen()

proc handleToggleLivingroomButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleLivingroomButtonRelease".} =
  if client.isScreenReplaceable():
    client.setRealityModeToggleTriggered(true)

proc handleToastInteractButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToastInteractButtonRelease".} =
  client.getToastManager()[].handleToastButton()

proc handleConsoleButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleConsoleButtonRelease".} =
  if not client.isScreenReplaceable() and not client.isInBedScreen():
    return
  client.getScreenStack()[].setBufferTextCharEvents(true)
  let text = "/"
  client.getScreen().handleTextChar(text, false, FocusImpact(0))
  client.getScreenStack()[].handleTextChar(text, false)
  client.getScreenChooser().pushConsoleScreen()

proc handleTextChar(T: typedesc[ClientInputCallbacks], client: ClientInstance, text: string, keyboardClosed: bool, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleTextChar".} =
  client.getScreen().handleTextChar(text, keyboardClosed, focusImpact)
  client.getScreenStack()[].handleTextChar(text, keyboardClosed)

proc handleCraftingButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleCraftingButtonPress".} =
  if client.isScreenReplaceable():
    if not client.getLocalPlayer().isCreative():
      client.getScreenChooser().pushInventoryScreen(CraftingType(1))

proc handleDropButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDropButtonPress".} =
  let supplies = client.getLocalPlayer().getSupplies()
  let selected = supplies.getSelectedSlot()
  if supplies.dropSlot(selected.slot, false, false, selected.containerId, false):
    let pos = client.getLocalPlayer().getAttachPos(EntityLocation(3))
    client.getLevel().playSound(LevelSoundEvent(0x47), pos, -1, EntityType(1), false, false)
  client.checkForPiracy()

proc handleSetSpawnPositionButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleSetSpawnPositionButtonPress".} =
  let pos = initBlockPos(client.getLocalPlayer().getPos())
  let packet = SetSpawnPositionPacket(unk4: 2, unk8: 1, pos: BlockPos(x: pos.x, y: pos.y -% 1, z: pos.z), spawnType: 0, forced: true)
  client.getServerData().getPacketSender().send(packet)

proc handleSlotSelectButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance, slot: int32) {.impl: "clientinputcallbacks_handleSlotSelectButtonPress".} =
  if client.getLocalPlayer() != nil:
    let modal = client.getScreen().isModal()
    if slot > 0 and modal:
      if slot <= client.getGuiData().getNumSlots():
        client.getLocalPlayer().getSupplies().selectSlot(slot - 1, ContainerID(0))

proc handleToggleNoClipButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleNoClipButtonPress".} =
  let ability = client.getLocalPlayer().abilities.getAbility("noclip")
  ability[].setBool(not ability[].getBool())

proc handleToggleShowChunkMapButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleShowChunkMapButtonPress".} =
  Options.mOptions[OptionID.devShowChunkMap].toggle()
  Options.save()

proc handleToggleChatTextToSpeechButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleChatTextToSpeechButtonPress".} =
  let enabled = not client.getOptions().getChatTextToSpeechEnabled()
  client.getOptions().setChatTextToSpeechEnabled(enabled)
  AppPlatform.singleton().setTextToSpeechEnabled(enabled)

  client.getGuiData().setTextToSpeechEnabled(enabled)

proc handleDebugWorkerThreadsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDebugWorkerThreadsButtonPress".} =
  let mode = uint32(int32(client.getOptions().getRenderDebug()))
  if mode < 5 and mode != 2:
    client.getOptions().setRenderDebug(DebugHudOptions(2))
  else:
    client.getOptions().setRenderDebug(DebugHudOptions(0))

proc handleDebugRenderChunksButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDebugRenderChunksButtonPress".} =
  let mode = uint32(int32(client.getOptions().getRenderDebug()))
  if mode < 5 and mode != 3:
    client.getOptions().setRenderDebug(DebugHudOptions(3))
  else:
    client.getOptions().setRenderDebug(DebugHudOptions(0))

proc handleDebugTexturesButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDebugTexturesButtonPress".} =
  let mode = uint32(int32(client.getOptions().getRenderDebug()))
  if mode < 4:
    client.getOptions().setRenderDebug(DebugHudOptions(4))
  else:
    client.getOptions().setRenderDebug(DebugHudOptions(0))

proc handleToggleTexelAAButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleTexelAAButtonPress".} =
  Options.mOptions[OptionID.texelAA].toggle()

proc handleDecrementMaxCullingStepsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDecrementMaxCullingStepsButtonPress".} =
  if client.getOptions().getDevShowChunkMap():
    if client.getLevelRenderer() != nil:
      let builder = client.getLevelRenderer().getLevelRendererPlayer().getLevelBuilder()
      builder.maxCullingSteps = builder.maxCullingSteps -% 1
      discard client.getLevelRenderer().getLevelRendererPlayer().getLevelBuilder()

proc handleIncrementMaxCullingStepsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleIncrementMaxCullingStepsButtonPress".} =
  if client.getOptions().getDevShowChunkMap():
    if client.getLevelRenderer() != nil:
      let builder = client.getLevelRenderer().getLevelRendererPlayer().getLevelBuilder()
      builder.maxCullingSteps = builder.maxCullingSteps +% 1
      discard client.getLevelRenderer().getLevelRendererPlayer().getLevelBuilder()

proc handleNextAVCStatButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleNextAVCStatButtonPress".} =
  discard

proc handleToggleFrameTimerDisplayButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleFrameTimerDisplayButtonPress".} =
  discard

proc handleToggleFlyFlastButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleFlyFlastButtonPress".} =
  discard

proc handleToggleThirdPersonViewButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleThirdPersonViewButtonPress".} =
  if client.getHoloInput().allowThirdPersonView():
    if not client.isHoloRealityMode():
      let current = client.getOptions().getPlayerViewPerspective()
      client.getOptions().setPlayerViewPerspective(if current > 1: 0'i32 else: current + 1)

proc handleTogglePlayerUpdateMobsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleTogglePlayerUpdateMobsButtonPress".} =
  client.getLocalPlayer().unk10d0 = not client.getLocalPlayer().unk10d0

proc handleLowMemoryWarningButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleLowMemoryWarningButtonPress".} =
  AppPlatform_fireLowMemory(AppPlatform.singleton())

proc handleToggleDayCycleActiveButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleDayCycleActiveButtonPress".} =
  let origin = InternalCommandOrigin(sourceId: NetworkIdentifier(guid: high(uint64), systemIndex: 0xffff, idType: 3))
  var error = ""
  let state = if client.getLevel().getGameRules().getBool("dodaylightcycle"): "off" else: "on"
  discard client.getServerData().getCommands()[].requestCommandExecution(origin, "/timelock " & state, error)

proc handleSuspendResumeButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleSuspendResumeButtonPress".} =
  AppPlatform_fireAppSuspended(AppPlatform.singleton())
  AppPlatform_fireAppResumed(AppPlatform.singleton())

proc handleToggleGameModeButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleGameModeButtonPress".} =
  if client.getLocalPlayer() != nil:
    let gameType = int32(client.getLocalPlayer().isCreative()) xor 1
    client.getServerData().getPacketSender().send(SetPlayerGameTypePacket(unk4: 2, unk8: 1, gameType: gameType))

proc handleToggleUIProfile(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleUIProfile".} =
  let profile = client.getOptions().getUIProfile()
  Options.mOptions[OptionID.uiProfile].set((not profile) and 1)

proc handleUIScalingRuleChange(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleUIScalingRuleChange".} =
  let rules = int32(AppPlatform.singleton().getUIScalingRules())
  AppPlatform.singleton().setUIScalingRules(UIScalingRules((rules + 1) mod 4))
  discard AppPlatform.StringizeUIScalingRules(AppPlatform.singleton().getUIScalingRules())

proc handleToggleEnableNewScreensDebugButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleEnableNewScreensDebugButtonPress".} =
  ScreenView.setDebugRendering(not ScreenView.isDebugRendering())

proc handlePickDebugObjectButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handlePickDebugObjectButtonPress".} =
  discard

proc handleReloadResourcePacks(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleReloadResourcePacks".} =
  let packs3 = client.getResourcePackManager().getStack(ResourcePackStackType(3)).getStack()
  let packs1 = client.getResourcePackManager().getStack(ResourcePackStackType(1)).getStack()
  client.getMinecraftGame().getTextures().clearLoadedResourcesRecord()
  client.getResourcePackManager().clearStack(ResourcePackStackType(3), false)
  client.getResourcePackManager().clearStack(ResourcePackStackType(1), false)
  block:
    let manager = client.getResourcePackManager()
    let repository = client.getResourcePackRepository()
    manager.setStack(newResourcePackStack(packs3, repository), ResourcePackStackType(3), false)
  block:
    let manager = client.getResourcePackManager()
    let repository = client.getResourcePackRepository()
    manager.setStack(newResourcePackStack(packs1, repository), ResourcePackStackType(1), true)
  client.getMinecraftGame().getResourceLoadManager()[].sync(ResourceLoadType(-1))

proc handleReloadUIDefinitions(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleReloadUIDefinitions".} =
  client.getMinecraftGame().handleReloadUIDefinitions()

proc handleTimeStepForwardButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleTimeStepForwardButtonPress".} =
  let origin = newPlayerCommandOrigin(client.getLocalPlayer())
  var error = ""
  discard client.getServerData().getCommands()[].requestCommandExecution(origin, "/time add 1000", error)

proc handleDropAllItemsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDropAllItemsButtonPress".} =
  let player = client.getLocalPlayer()
  let size = player.getSupplies().getContainerSize(ContainerID(0))
  if size != 9:
    var slot = 9'i32
    while true:
      let item = addr player.getSupplies().getItem(slot, ContainerID(0))
      if item[].valid and item[].item != nil:
        if not item[].isNull():
          discard player.getSupplies().dropSlot(slot, false, true, ContainerID(0), false)
      inc slot
      if slot == size:
        break

proc handleRenderDebugButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleRenderDebugButtonPress".} =
  Options.mOptions[OptionID.debugMenu].toggle()
  Options.save()

proc handleMemoryStatsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleMemoryStatsButtonPress".} =
  MemoryTracker.memoryStats()

proc handleDestoryOrAttackButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDestoryOrAttackButtonPress".} =
  if (client.getHoloInput().holographicMode() and 0xff) != 0 and client.getGameRenderer().unk274:
    return
  client.resetBai(0x44)
  if ClientInputCallbacks.handleBuildAction(client, client.getInProgressBAI()[]):
    client.resetBai(10)

proc noTarget(hit: HitResult): bool =
  (int32(ord(hit.kind)) and not 1'i32) == 2

proc handleBuildAction(T: typedesc[ClientInputCallbacks], client: ClientInstance, intention: var BuildActionIntention): bool {.impl: "clientinputcallbacks_handleBuildAction".} =
  let player = client.getLocalPlayer()
  let now = steadyClockNowNs()
  let ready = client.nextActionTime() < now
  let level = client.getLevel()
  let gameMode = client.getServerData().getGameMode()
  if player == nil or level == nil or gameMode == nil:
    return true
  if player.isUsingItem():
    return true
  if ready:
    if (intention.kind and 0x40) != 0 or (level.getHitResult().kind == hrtTile and (intention.kind and 6) != 0):
      if not client.useTouchscreen() or (client.useTouchscreen() and not noTarget(level.getHitResult())):
        player.swing()
  block target:
    if noTarget(level.getHitResult()) and not level.getHitResult().isHitLiquid:
      if (intention.kind and 6) != 0:
        if not player.isCreative():
          if client.getInput().getCurrentInputMode() == InputMode.touch:
            client.delayNextAction()
      break target
    if level.getHitResult().kind == hrtEntity:
      let flags = intention.kind
      if (flags and 0x48) != 0:
        if (flags and 0x40) != 0:
          player.swing()
          let id = level.getHitResult().entity.getRuntimeID()
          client.getServerData().getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 2, targetId: id))
          gameMode.attack(player, level.getHitResult().entity)
          client.delayNextAction()
          client.clearInProgressBAI()
        return false
      if (flags and 0x10) == 0 or not ready:
        break target
      let prevent = level.getHitResult().entity.interactPreventDefault()
      let id = level.getHitResult().entity.getRuntimeID()
      client.getServerData().getPacketSender().send(InteractPacket(unk4: 2, unk8: 1, action: 1, targetId: id))
      if gameMode.interact(player, level.getHitResult().entity):
        client.delayNextAction()
        client.resetBai(0x10)
        return false
      if prevent:
        return true
      break target
    if level.getHitResult().kind != hrtTile:
      if not level.getHitResult().isHitLiquid:
        break target
    let pos = if level.getHitResult().kind == hrtTile: level.getHitResult().blockPos else: level.getHitResult().liquid
    let blk = player.getRegion().getBlock(pos)
    var destroyStage = false
    if (intention.kind and 6) != 0 and ready and not player.destroying:
      let usingItem = player.isUsingItem()
      if (intention.kind and 0x10) == 0 and not usingItem:
        destroyStage = true
    if destroyStage:
      if blk.getMaterial().isLiquid():
        return true
      if player.destroying:
        return true
      var destroyed = false
      if gameMode.startDestroyBlock(player, pos, level.getHitResult().face, destroyed):
        player.startDestroying()
        if destroyed:
          ClientInputCallbacks.vibrate(client, 0x18)
    elif (intention.kind and 0x21) != 0:
      let neighbor = pos.neighbor(level.getHitResult().face)
      if not blk.getMaterial().isLiquid():
        if neighbor.y >= int32(player.getRegion().maxHeight):
          let gui = client.getGuiData()
          gui.displayLocalizableMessage("build.tooHigh", @[$player.getRegion().maxHeight], false)
          return true
      let usingBottle = player.getSelectedItem()[].item == Item.mGlass_bottle
      gameMode.startBuildBlock(player, pos, level.getHitResult().face)
      if usingBottle:
        return true
      if blk.isContainerBlock() or blk.isCraftingBlock() or blk.isInteractiveBlock():
        return true
  if (intention.kind and 0x10) == 0 or not ready:
    return true
  var item = initItemInstance(player.getSelectedItem()[])
  result = true
  if item.valid and item.item != nil and not item.isNull() and not player.isUsingItem():
    client.delayNextAction()
    if gameMode.useItem(player, item):
      EntityRenderDispatcher.getInstance().getItemInHandRenderer().itemUsed()
    if item.count == 0:
      let selected = player.getSupplies().getSelectedSlot()
      player.getSupplies().clearSlot(selected.slot, selected.containerId)
    player.setSelectedItem(item)
    var reset = player.isUsingItem()
    if not reset:
      if item.valid and item.item != nil and not item.isNull():
        let throwable = item.isThrowable()
        if item.count != 0 and throwable:
          reset = true
    if reset:
      client.resetBai(0x10)
      result = false

proc handleBuildOrInteractButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleBuildOrInteractButtonPress".} =
  if (client.getHoloInput().holographicMode() and 0xff) != 0 and client.getGameRenderer().unk274:
    return
  client.resetBai(0x30)
  if ClientInputCallbacks.handleBuildAction(client, client.getInProgressBAI()[]):
    client.resetBai(0x11)

proc handleStickCursorButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleStickCursorButtonPress".} =
  client.getHoloInput().stickCursorActive = true

proc handleStickCursorButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleStickCursorButtonRelease".} =
  client.getHoloInput().stickCursorActive = false

proc handleDestroyOrInteractButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDestroyOrInteractButtonPress".} =
  var whileMoving = false
  if client.getInput().isMoving():
    whileMoving = client.getLocalPlayer().canUseCarriedItemWhileMoving()
  client.resetBai(if whileMoving: 0'i32 else: 0x14'i32)
  if ClientInputCallbacks.handleBuildAction(client, client.getInProgressBAI()[]):
    client.resetBai(if whileMoving: 0'i32 else: 0x12'i32)

proc handleBuildOrAttackButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleBuildOrAttackButtonPress".} =
  client.resetBai(0x60)
  if ClientInputCallbacks.handleBuildAction(client, client.getInProgressBAI()[]):
    client.resetBai(9)

proc handleInteractButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleInteractButtonPress".} =
  var intention = BuildActionIntention(kind: 0x10)
  discard ClientInputCallbacks.handleBuildAction(client, intention)

proc handleInventoryMoveButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance, direction: int32) {.impl: "clientinputcallbacks_handleInventoryMoveButtonPress".} =
  if client.getLocalPlayer() != nil:
    if client.getScreen().isModal():
      let count = client.getGuiData().getNumSlots()
      let sum = direction + client.getLocalPlayer().getSupplies().getSelectedSlot().slot
      let slot = (((sum shr 31) and count) + sum) mod count
      client.getLocalPlayer().getSupplies().selectSlot(slot, ContainerID(0))

proc handleToggleSimulateTouchButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleToggleSimulateTouchButtonPress".} =
  AppPlatform.singleton().toggleSimulateTouchWithMouse()

proc handlePaddleButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance, side: Side) {.impl: "clientinputcallbacks_handlePaddleButtonPress".} =
  if client.getLocalPlayer() != nil:
    client.getLocalPlayer().startPaddling(side)

proc handleDismountButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDismountButtonPress".} =
  if client.getLocalPlayer() != nil:
    client.getLocalPlayer().stopRiding(true, false)

proc handleBiomeDisplayButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleBiomeDisplayButtonPress".} =
  discard

proc handleDecreaseRenderDistanceButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDecreaseRenderDistanceButtonPress".} =
  let option = Options.mOptions[OptionID.viewDistance]
  let values = option.getValues()
  let current = option.getInt()
  for i in countdown(values.high, 0):
    if values[i] < current:
      option.set(values[i])
      break

proc handleIncreaseRenderDistanceButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleIncreaseRenderDistanceButtonPress".} =
  let option = Options.mOptions[OptionID.viewDistance]
  let values = option.getValues()
  let current = option.getInt()
  for value in values:
    if current < value:
      option.set(value)
      break

proc handleMenuButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance, buttonId: int16, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleMenuButtonPress".} =
  client.getScreen().handleButtonPress(buttonId, focusImpact)

proc handleMobEffectsButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleMobEffectsButtonPress".} =
  if client.isScreenReplaceable():
    if client.getLocalPlayer().getActiveEffectCount() > 0:
      client.getScreenChooser().pushMobEffectsScreen()

proc handleDropAllButtonPress(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDropAllButtonPress".} =
  let supplies = client.getLocalPlayer().getSupplies()
  let selected = supplies.getSelectedSlot()
  if supplies.dropSlot(selected.slot, false, true, selected.containerId, false):
    let pos = client.getLocalPlayer().getAttachPos(EntityLocation(3))
    client.getLevel().playSound(LevelSoundEvent(0x47), pos, -1, EntityType(1), false, false)
  client.checkForPiracy()

proc handlePointerPressedButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handlePointerPressedButtonRelease".} =
  AppPlatform.singleton().setPointerFocus(true)
  client.getScreen().handlePointerPressed(false)
  if client.getLocalPlayer() != nil:
    if client.getGuiData().handleClick():
      return
  client.getInput().updateInteractActiveState(false)
  client.getHoloInput().unk2d1 = false

proc handleNextAVCStatButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleNextAVCStatButtonRelease".} =
  for i in 0 ..< 100:
    client.getLevel().tick()

proc handleBuildActionButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleBuildActionButtonRelease".} =
  let player = client.getLocalPlayer()
  if player != nil:
    if player.isUsingItem():
      client.getServerData().getGameMode().releaseUsingItem(player)
  client.clearInProgressBAI()

proc handleAttackActionButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleAttackActionButtonRelease".} =
  client.clearInProgressBAI()

proc handlePaddleButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance, side: Side) {.impl: "clientinputcallbacks_handlePaddleButtonRelease".} =
  if client.getLocalPlayer() != nil:
    client.getLocalPlayer().stopPaddling(side)

proc handleMenuButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance, buttonId: int16, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleMenuButtonRelease".} =
  client.getScreen().handleButtonRelease(buttonId, focusImpact)

proc handleCreativeBlockSelectButtonRelease(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleCreativeBlockSelectButtonRelease".} =
  if client.getLocalPlayer().isCreative():
    let player = client.getLocalPlayer()
    player.pickBlockCreative(client.getLevel().getHitResult(), false)

proc handleCreativeBlockSelectButtonReleaseWithData(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleCreativeBlockSelectButtonReleaseWithData".} =
  if client.getLocalPlayer().isCreative():
    let player = client.getLocalPlayer()
    player.pickBlockCreative(client.getLevel().getHitResult(), true)

proc handleCaretLocation(T: typedesc[ClientInputCallbacks], client: ClientInstance, caretLocation: int32, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleCaretLocation".} =
  client.getScreen().handleCaretLocation(caretLocation, focusImpact)

proc handlePointerLocation(T: typedesc[ClientInputCallbacks], client: ClientInstance, data: PointerLocationEventData, focusImpact: FocusImpact): bool {.impl: "clientinputcallbacks_handlePointerLocation".} =
  client.getGameRenderer().updatePointerLocation(data.x, data.y)
  client.getGuiData().updatePointerLocation(data.x, data.y)
  result = client.getScreen().handlePointerLocation(data, focusImpact)
  client.setLastPointerLocation(float32(int32(data.x)), float32(int32(data.y)), 0'f32)

proc handlePointerLocationWithGazeOverride(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handlePointerLocationWithGazeOverride".} =
  let gazeX = client.getHoloInput().gazeCursor.x
  let gazeY = client.getHoloInput().gazeCursor.y
  var x, y: int16
  client.computeScreenCoordsFromScreenNormCoords(gazeX, gazeY, x, y)
  let data = PointerLocationEventData(unk0: int32(ord(client.getCurrentInputMode())), x: x, y: y)
  client.getGameRenderer().updatePointerLocation(x, y)
  client.getGuiData().updatePointerLocation(x, y)
  discard client.getScreen().handlePointerLocation(data, FocusImpact(0))
  client.setLastPointerLocation(float32(int32(x)), float32(int32(y)), 0'f32)

proc handleDirection(T: typedesc[ClientInputCallbacks], client: ClientInstance, directionId: DirectionId, x: float32, y: float32, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleDirection".} =
  client.forEachScreen(proc (screen: AbstractScreen): bool {.closure, raises: [].} =
    screen.handleDirection(directionId, x, y, focusImpact)
    not screen.absorbsInput(), true)
  if int32(directionId) == 0 or client.getCurrentInputMode() == InputMode.mouse:
    client.getHoloInput().unk2d2 = true
  if int32(directionId) == 1:
    if client.getCurrentInputMode() == InputMode.mouse:
      if (client.getHoloInput().holographicMode() and 0xff) != 0:
        if client.isHoloCursorNeeded():
          client.adjustGazeCursorByMouse(x, y)

proc handleInputModeChanged(T: typedesc[ClientInputCallbacks], client: ClientInstance, mode: InputMode) {.impl: "clientinputcallbacks_handleInputModeChanged".} =
  client.getOptions().updateInputMode(mode)
  client.getScreen().handleInputModeChanged(mode)
  var pointerFocus = true
  if mode == InputMode.touch:
    client.releaseMouse()
  elif mode == InputMode.mouse:
    if not client.currentScreenShouldStealMouse():
      client.releaseMouse()
    elif client.currentScreenShouldStealMouse():
      client.grabMouse()
    pointerFocus = false
  if pointerFocus:
    if not AppPlatform.singleton().getPointerFocus():
      AppPlatform.singleton().setPointerFocus(true)
      AppPlatform.singleton().hideMousePointer()
  client.getGuiData().onConfigChanged(createConfig(client.getMinecraftGame()))
  if client.getInput() != nil:
    let input = client.getInput()
    input.onConfigChanged(createConfig(client.getMinecraftGame()))

proc handleHoloInputModeChanged(T: typedesc[ClientInputCallbacks], client: ClientInstance, mode: HoloUIInputMode) {.impl: "clientinputcallbacks_handleHoloInputModeChanged".} =
  client.getScreen().handleHoloInputModeChanged(mode)

proc handleSetGazeControllerMode(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleSetGazeControllerMode".} =
  client.getGameRenderer().unk274 = false
  client.getInput().updateHoloUIInputMode(HoloUIInputMode(1), false)

proc vibrate(T: typedesc[ClientInputCallbacks], client: ClientInstance, milliseconds: int32) {.impl: "clientinputcallbacks_vibrate".} =
  let mode = client.getCurrentInputMode()
  if client.getOptions().getDestroyVibration(mode):
    client.unk74.queue(proc (): bool {.closure, raises: [].} =
      AppPlatform.singleton().vibrate(milliseconds)
      true, nil, 1, -1)

proc handleVectorInput(T: typedesc[ClientInputCallbacks], client: ClientInstance, vectorId: int16, x: float32, y: float32, z: float32, focusImpact: FocusImpact) {.impl: "clientinputcallbacks_handleVectorInput".} =
  if (cast[uint16](vectorId) and 0xfffc'u16) == 8'u16:
    if client.getVoiceSystem().isActive():
      if int32(client.getVoiceSystem().getCurrentGrammar()) == 5:
        return
    client.forEachScreen(proc (screen: AbstractScreen): bool {.closure, raises: [].} =
      screen.handleGazeGestureInput(vectorId, x, y, z, focusImpact)
      true, true)

proc handleDictationEvent(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDictationEvent".} =
  if client.getVoiceSystem().isActive():
    let text = client.getVoiceSystem().getDictationStr()
    if text.len != 0:
      client.dictationText = text
      client.unk58 = true
      client.getScreen().handleDictationEvent(text)

proc handleCommandEvent(T: typedesc[ClientInputCallbacks], client: ClientInstance, command: VoiceCommand) {.impl: "clientinputcallbacks_handleCommandEvent".} =
  let cmd = command
  client.forEachScreen(proc (screen: AbstractScreen): bool {.closure, raises: [].} =
    screen.handleCommandEvent(cmd)
    true, true)

proc handleDebugToggleLSRCommand(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDebugToggleLSRCommand".} =
  discard

proc handleDebugToggleAnchorsCommand(T: typedesc[ClientInputCallbacks], client: ClientInstance) {.impl: "clientinputcallbacks_handleDebugToggleAnchorsCommand".} =
  discard

proc handleShowUpsellScreen(T: typedesc[ClientInputCallbacks], client: ClientInstance, a1: bool) {.impl: "clientinputcallbacks_handleShowUpsellScreen".} =
  discard
