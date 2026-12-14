import api
import game/components/componentstypes
import game/commands/commandstypes
import game/achievements/progress

proc construct(self: ClientNetworkHandler, network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, game: MinecraftGame, level: Level, commands: var MinecraftCommands) {.impl: "clientnetworkhandler_construct".} =
  self.network = network
  self.packetSender = sender
  self.privateKeyManager = keyManager
  self.commands = addr commands
  self.game = game
  self.level = level
  self.unk1c = false
  self.loggedIn = true

proc construct(self: ClientNetworkHandler, network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, game: MinecraftGame, commands: var MinecraftCommands) {.impl: "clientnetworkhandler_constructV2".} =
  self.network = network
  self.packetSender = sender
  self.privateKeyManager = keyManager
  self.commands = addr commands
  self.game = game
  self.level = nil
  self.unk1c = false
  self.loggedIn = false

proc destruct(self: ClientNetworkHandler) {.impl: "clientnetworkhandler_destruct".} =
  discard

proc onDisconnect(self: ClientNetworkHandler, id: NetworkIdentifier, message: string, skipMessage: bool) {.impl: "clientnetworkhandler_onDisconnect".} =
  if not self.game.getPrimaryClientInstance().getServerData().isOnlineClient():
    if self.level != nil:
      return
  elif self.level != nil:
    for p in self.level.getUsers():
      if p != self.game.getPrimaryLocalPlayer():
        p.remove()
  if self.unk1c:
    return
  self.unk1c = true
  self.game.getGuiData().clearMessages()
  if skipMessage:
    self.game.getScreenChooser().setStartMenuScreen()
  elif self.level == nil:

    if message.len == 0:
      self.game.getScreenChooser().setDisconnectScreen("", "disconnectionScreen.disconnected", "")
    else:
      self.game.getScreenChooser().setDisconnectScreen("", message, "")
  elif message.len == 0:
    self.game.getScreenChooser().setDisconnectScreen("", "disconnectionScreen.noReason", "")
  else:
    self.game.getScreenChooser().setDisconnectScreen("", message, "")

proc allowIncomingPacketId(self: ClientNetworkHandler, id: NetworkIdentifier, packetId: int32): bool {.impl: "clientnetworkhandler_allowIncomingPacketId".} =
  self.loggedIn or packetId < 6

proc onSuccessfulLogin(self: ClientNetworkHandler) {.impl: "clientnetworkhandler_onSuccessfulLogin".} =
  discard

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ServerToClientHandshakePacket) {.impl: "clientnetworkhandler_handle".} =
  let peer = self.network.getEncryptedPeerForUser(source)
  if peer == nil:
    return
  let serverKey = newKeyManager(packet.serverPublicKey, CryptoAsymmetricSystem(5))
  let secret = self.privateKeyManager.computeSecret(serverKey)
  peer.enableEncryption(CryptoHash.hash(CryptoHashHashType(2), packet.serverToken & secret))
  let reply = ClientToServerHandshakePacket()
  reply.unk4 = 2
  reply.unk8 = 1
  self.packetSender.send(reply)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ResourcePacksInfoPacket) {.impl: "clientnetworkhandler_handleV2".} =
  self.game.setResourcePacksInfoData(ResourcePacksInfoData(mustAccept: packet.mustAccept,
    unk4: packet.behaviorPacks, unk10: packet.resourcePacks))
  self.game.onGameEventNotification(UiGameEventNotification(6))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ResourcePackStackPacket) {.impl: "clientnetworkhandler_handleV3".} =
  self.network.cleanupResourcePackManager(source)
  let repository = self.game.getResourcePackRepository()
  repository.addCachedResourcePacks(nil)
  var behaviorPacks: seq[ResourcePack]
  var resourcePacks: seq[ResourcePack]
  repository.getResourcePacksByPackId(packet.behaviorPacks, behaviorPacks)
  repository.getResourcePacksByPackId(packet.resourcePacks, resourcePacks)
  if behaviorPacks.len != packet.behaviorPacks.len or
      (packet.mustAccept and resourcePacks.len != packet.resourcePacks.len):
    self.onDisconnect(source, "disconnectionScreen.resourcePack", false)
    return
  let serverBehavior = ResourcePackStack()
  let clientBehavior = ResourcePackStack()
  let behaviorStack = newResourcePackStack(behaviorPacks, self.game.getResourcePackRepository())
  behaviorStack.getSplitStacks(serverBehavior, clientBehavior)
  let resourceStack = newResourcePackStack(resourcePacks, self.game.getResourcePackRepository())
  self.game.getResourcePackManager().setStack(resourceStack, ResourcePackStackType(1), false)
  self.game.getResourcePackManager().setStack(serverBehavior, ResourcePackStackType(2), true)
  self.game.getPrimaryClientInstance().getServerData().getResourceLoader().setStack(clientBehavior,
    ResourcePackStackType(2), true)
  let response = ResourcePackClientResponsePacket()
  response.unk4 = 2
  response.unk8 = 1
  response.response = 4
  self.packetSender.send(response)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: PlayStatusPacket) {.impl: "clientnetworkhandler_handleV4".} =
  case packet.status
  of 0:
    self.loggedIn = true
    return
  of 1:
    self.onDisconnect(source, "disconnectionScreen.outdatedClient", false)
  of 2:
    self.onDisconnect(source, "disconnectionScreen.outdatedServer", false)
  of 3:
    if self.game.getPrimaryLocalPlayer() != nil:
      self.game.onPlayerLoaded(self.game.getPrimaryLocalPlayer())
      self.game.getPrimaryLocalPlayer().respawn()
      self.game.getPrimaryLocalPlayer().stopLoading()
      self.onSuccessfulLogin()
    return
  of 4:
    self.onDisconnect(source, "disconnectionScreen.invalidTenant", false)
  of 5:
    self.onDisconnect(source, "disconnectionScreen.editionMismatchEduToVanilla", false)
  of 6:
    self.onDisconnect(source, "disconnectionScreen.editionMismatchVanillaToEdu", false)
  else:
    return

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: AvailableCommandsPacket) {.impl: "clientnetworkhandler_handleV5".} =
  self.game.getPrimaryClientInstance().getServerData().setupServerCommands(packet.commands, packet.unk10)
  self.game.setupCommandParser()

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: CommandStepPacket) {.impl: "clientnetworkhandler_handleV6".} =
  if self.level == nil:
    return
  let context = packet.createCommandContext(CommandContextType(0), self.level)
  if context == nil:
    self.onDisconnect(source, "%disconnectionScreen.badPacket (" & $packet.getId() & ")", false)
    return
  context.setSourceId(source)
  if not context.isDone and not context.asyncCommandStarted():
    var code = mcExecutionFail.getFullCode()
    let json = addr context.output.bag.json
    if not json[].isNull() and json[].isObject():
      let status = json[].cget("statusCode")
      if status.isInt() or status.isUInt():
        code = status.asInt(0)
    if not MCRESULT.isSuccess(code):
      self.commands[].sendOutput(context)
    else:
      discard self.commands[].executeCommand(context)
  else:
    self.commands[].sendOutput(context)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: TextPacket) {.impl: "clientnetworkhandler_handleV7".} =
  let p = self.game.getPrimaryLocalPlayer()
  if p != nil and p.clientId.idType == source.idType and p.clientId.equalsTypeData(source):
    if self.game.api.network().handleChatEvent(p, TextPacketType(int32(packet.textType)), packet.message):
      return
  let gui = self.game.getGuiData()
  case packet.textType
  of 0:
    gui.displayClientMessage(packet.message)
  of 1:
    let allowed = true
    if not allowed and p != nil:
      if packet.source.len != 0 and packet.source != p.unkfb0:
        return
    gui.displayChatMessage(packet.source, packet.message)
  of 2:
    gui.displayLocalizableMessage(packet.message, packet.parameters, false)
  of 3:
    gui.showPopupNotice(packet.source, packet.message)
  of 4:
    gui.showTipMessage(packet.message)
  of 5:
    gui.displaySystemMessage(packet.message)
  of 6:
    gui.displayWhisperMessage(packet.source, packet.message)
  of 7:
    gui.displayAnnouncementMessage(packet.source, packet.message)
  else:
    discard

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: EntityEventPacket) {.impl: "clientnetworkhandler_handleV8".} =
  if self.level != nil:
    let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil:
      entity.handleEntityEvent(EntityEvent(int32(packet.eventId)), packet.data)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: RespawnPacket) {.impl: "clientnetworkhandler_handleV9".} =
  if self.level != nil:
    let p = self.game.getPrimaryLocalPlayer()
    if p != nil:
      p.setTeleportDestination(packet.pos)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: LevelSoundEventPacket) {.impl: "clientnetworkhandler_handleV10".} =
  if self.level != nil:
    self.level.handleSoundEvent(LevelSoundEvent(int32(packet.sound)), packet.pos, packet.extraData, EntityType(packet.pitch), packet.unk24, packet.unk25)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: LevelEventPacket) {.impl: "clientnetworkhandler_handleV11".} =
  if self.level != nil:
    let ev = packet.eventId
    if (ev and 0x4000) == 0:
      let kind = ev and 0xffff
      if kind == 0xbbd:
        let data = packet.data
        if not self.game.getPrimaryClientInstance().getServerData().getSimPaused() and data != 0:
          self.game.getScreenChooser().pushGlobalPauseScreen()
        self.game.getPrimaryClientInstance().getServerData().setSimTimePause(data != 0)
      elif kind == 4000:
        if self.game.getPrimaryLocalPlayer() != nil:
          let region = self.game.getPrimaryLocalPlayer().getRegion()
          let pos = initBlockPos(packet.pos)
          if region.hasBlock(pos):
            discard region.setExtraData(pos, uint16(packet.data and 0xffff))
      elif kind == 0x2648:
        if self.game.getPrimaryLocalPlayer() != nil:
          self.game.getPrimaryLocalPlayer().setAllPlayersSleeping()
      self.level.handleLevelEvent(LevelEvent(int32(cast[int16](uint16(kind)))), packet.pos, packet.data)
    else:
      discard self.level.addParticle(cast[ParticleType](ev and 0xfff), packet.pos, Vec3.ZERO, packet.data)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: SetPlayerGameTypePacket) {.impl: "clientnetworkhandler_handleV12".} =
  if self.game.getPrimaryLocalPlayer() != nil and self.level != nil:
    self.game.getPrimaryLocalPlayer().setPlayerGameType(GameType(packet.gameType))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: TakeItemEntityPacket) {.impl: "clientnetworkhandler_handleV13".} =
  if self.level == nil:
    return
  let entity = self.level.getRuntimeEntity(packet.itemId, false)
  if entity == nil:
    return
  var item = initItemInstance()
  var original = initItemInstance()
  var itemEntity: ItemEntity = nil
  if entity.hasCategory(EntityCategory(0x400)):
    discard item.assign(ItemEntity(entity).item)
    discard original.assign(item)
    itemEntity = ItemEntity(entity)
  elif entity.getEntityTypeId() == 0x400050:
    discard item.assign(initItemInstance(Item.mArrow, 1, Arrow(entity).getAuxValue()))
  if item.isNull():
    return
  let count = uint32(item.count)
  let player = self.level.getRuntimePlayer(packet.playerId)
  if player != nil:
    var animate = false
    let offhand = player.getOffhandSlot()
    if not offhand[].isNull() and offhand.valid and offhand.item.id == item.item.id and
        (offhand[].getAuxValue() and 0xffff) == (item.getAuxValue() and 0xffff) and not offhand[].isFullStack():
      player.getOffhandSlot()[].add(1)

      MinecraftEventing.fireEventItemAcquired(player, item, count - uint32(item.count), MinecraftEventingAcquisitionMethod(1))
      animate = itemEntity != nil
    elif player.getSupplies().add(item, true):
      MinecraftEventing.fireEventItemAcquired(player, original, count - uint32(item.count), MinecraftEventingAcquisitionMethod(1))
      if itemEntity != nil:
        animate = true
        let thrower = self.level.getPlayer(itemEntity.getSourceUniqueID())
        if thrower != nil and thrower.getUniqueID() != player.getUniqueID() and item.item != nil and
            item.getId() == int32(Item.mDiamond.id):
          MinecraftEventing.fireEventAwardAchievement(thrower, MinecraftEventingAchievementIds(0xa))
          achievementsGrant(thrower, achDiamondsToYou)
    else:
      if not player.isCreative():
        player.drop(item, false)
      animate = itemEntity != nil
    if animate and self.game.getLevelRenderer() != nil:
      let engine = self.game.getLevelRenderer().particleEngine
      let particle = newTakeAnimationParticle(self.level, itemEntity, player, Vec3(x: 0, y: cast[float32](0xbf19999a'u32), z: 0))
      engine[].addCustomParticle(particle)
  self.level.playSound(LevelSoundEvent(0x46), entity.getAttachPos(EntityLocation(3)), -1, EntityType(1), false, false)
  self.game.getScreen().onInternetUpdate()

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: EventPacket) {.impl: "clientnetworkhandler_handleV14".} =
  var player: Player
  if packet.usePlayerID():
    player = self.level.getPlayer(packet.getPlayerUniqueId())
  else:
    player = self.level.getPrimaryLocalPlayer()
  if player == nil:
    return
  discard self.level.getPrimaryLocalPlayer().getUniqueID()
  discard player.getUniqueID()
  let data = packet.getEventData()
  case data.eventType
  of 0:
    MinecraftEventing.fireEventAwardAchievement(player, MinecraftEventingAchievementIds(data.unk8))
    achievementsOnEventPacket(player, data.unk8)
  of 1:
    MinecraftEventing.fireEventEntityInteracted(player, data.unk8, MinecraftEventingInteractionType(data.unkc))
  of 2:
    MinecraftEventing.fireEventPortalBuilt(player, DimensionId(data.unk8))
  of 3:
    MinecraftEventing.fireEventPortalUsed(player, DimensionId(data.unkc), DimensionId(data.unk8))
    achievementsOnPortalUsed(player, DimensionId(data.unkc))
  of 4:
    let victim = self.level.fetchEntity(EntityUniqueID(id: (int64(data.unkc) shl 32) or int64(cast[uint32](data.unk8))), false)
    if victim != nil:
      let killer = self.level.fetchEntity(EntityUniqueID(id: (int64(data.unk14) shl 32) or int64(cast[uint32](data.unk10))), false)
      if killer != nil:
        MinecraftEventing.fireEventMobKilled(player, victim, Mob(killer), cast[uint32](data.unk18))
  of 5:
    MinecraftEventing.fireEventCauldronUsed(player, cast[int16](uint16(cast[uint32](data.unk8) and 0xffff'u32)),
      cast[uint32](data.unkc), cast[int16](uint16(cast[uint32](data.unk10) and 0xffff'u32)))
  of 6:
    MinecraftEventing.fireEventPlayerDied(player, data.unk8, data.unkc)
  of 7:
    MinecraftEventing.fireEventBossKilled(player, data.unk8, (int64(data.unk10) shl 32) or int64(cast[uint32](data.unkc)), data.unk14)
  of 8:
    let details = packet.getEventDetails()
    MinecraftEventing.fireEventAgentCommand(player, data.unk8, data.unkc, details.unk8, details.unk4, details.unk0)
  of 9:
    MinecraftEventing.fireEventAgentCreated(player)
  else:
    discard

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ClientboundMapItemDataPacket) {.impl: "clientnetworkhandler_handleV15".} =
  if self.game.getPrimaryClientInstance().getServerData().getLevel().isClientSide():
    if packet.isOfType(ClientboundMapItemDataPacketType(8)):
      var scale = uint8(cast[uint32](packet.getScale()) and 0xff'u32)
      var previous: MapItemSavedData = nil
      for id in packet.getMapIds():
        var data: MapItemSavedData
        if self.level.doesMapExist(id):
          data = self.level.getMapSavedData(id)
        else:
          data = self.level.createMapSavedData(id)
        data.scale = cast[int8](scale)
        if previous != nil:
          previous.setParentMapId(id)
        scale = scale + 1
        previous = data
    if not self.level.doesMapExist(packet.getMapId()):
      self.level.requestMapInfo(packet.getMapId())
      discard self.level.createMapSavedData(packet.getMapId())
  let mapData = MapItem.getSavedData(packet.getMapId(), self.level)
  if self.game.getPrimaryClientInstance().getServerData().getLevel().isClientSide() and
      (packet.isOfType(ClientboundMapItemDataPacketType(2)) or packet.isOfType(ClientboundMapItemDataPacketType(4))):
    packet.applyToMap(mapData)
  if packet.isTextureUpdate():
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(0x3b))
    if renderer != nil:
      MapRenderer(renderer).update(mapData)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: UpdateAttributesPacket) {.impl: "clientnetworkhandler_handleV16".} =
  if self.level.isClientSide():
    let entity = self.level.getRuntimeEntity(packet.getRuntimeId(), false)
    if entity != nil and entity.hasCategory(EntityCategory(2)):
      let data = packet.getAttributeData()
      let attributes = Mob(entity).getAttributes()
      for d in data:
        var instance = attributes[].getMutableInstance(d.name)
        if instance == nil:
          instance = attributes[].registerAttribute(Attribute.getByName(d.name)[])
        instance.serializationSetRange(d.min, d.default, d.max)
        instance.addBuff(newInstantaneousAttributeBuff(d.current - instance.getCurrentValue(), AttributeBuffType(8)))
        instance.removeBuffs()

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: CraftingDataPacket) {.impl: "clientnetworkhandler_handleV17".} =
  let recipes = Recipes.getInstance()
  let furnace = FurnaceRecipes.getInstance()
  if packet.clearRecipes:
    recipes.clearRecipes()
    furnace[].clearFurnaceRecipes()
  let manager = self.game.getPrimaryLocalPlayer().getContainerManager()
  for entry in packet.entries:
    case entry.entryType
    of 0: entry.addShapelessRecipe(recipes)
    of 1: entry.addShapedRecipe(recipes)
    of 2: entry.addFurnaceRecipe(furnace[])
    of 3: entry.addFurnaceAuxRecipe(furnace[])
    of 4: entry.addMultiRecipe(recipes)
    of 5: entry.addShulkerBoxRecipe(recipes)
    else: discard
  self.game.getScreen().onInternetUpdate()
  discard manager

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ChunkRadiusUpdatedPacket) {.impl: "clientnetworkhandler_handleV18".} =
  self.level.getPrimaryLocalPlayer().setChunkRadius(uint32(packet.radius +% 1))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: UseItemPacket) {.impl: "clientnetworkhandler_handleV19".} =
  if self.level.isClientSide():
    var item = initItemInstance(packet.item)
    if item.item == Item.mFilledMap:
      let p = self.game.getPrimaryLocalPlayer()
      if not p.getSupplies().add(item, true):
        p.drop(item, false)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ReplaceItemInSlotPacket) {.impl: "clientnetworkhandler_handleV20".} =
  if self.level.isClientSide():
    let supplies = self.game.getPrimaryLocalPlayer().getSupplies()
    if int32(supplies.getSelectedContainerId()) != 0x7b:
      let containerId = supplies.getSelectedContainerId()
      var current = supplies.getItem(packet.slot, containerId)
      let item = initItemInstance(packet.item)
      if item.valid and item.item != nil and not item.isNull():
        if current.valid and current.item != nil and not current.isNull():
          let linked = supplies.getLinkedSlot(packet.slot)
          let linkedCount = supplies.getLinkedSlotsCount()
          if linked < 0 or linkedCount <= packet.slot:
            supplies.setItem(packet.slot, item, containerId)
          else:
            supplies.setItem(linked, item, containerId)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: AddItemPacket) {.impl: "clientnetworkhandler_handleV21".} =
  if self.level.isClientSide():
    var item = initItemInstance(packet.item)
    if item.valid:
      let p = self.game.getPrimaryLocalPlayer()
      if not p.getSupplies().add(item, true):
        p.drop(item, false)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: InventoryActionPacket) {.impl: "clientnetworkhandler_handleV22".} =
  let p = self.game.getPrimaryLocalPlayer()
  if packet.action == 2:
    var item = initItemInstance(packet.item)
    let selected = p.getSelectedItem()
    if selected.valid and selected.item != nil and not selected[].isNull() and selected[] == item:
      discard EnchantUtils.applyEnchant(item, packet.unk3c, packet.unk40)
      p.setSelectedItem(item)
    return
  if packet.action != 0:
    return
  var item = initItemInstance(packet.item)
  if p.getSupplies().add(item, true):
    self.level.playSound(LevelSoundEvent(0x46), p.getAttachPos(EntityLocation(3)), -1, EntityType(1), false, false)
    if item.count == 0:
      return
  p.drop(item, false)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: CameraPacket) {.impl: "clientnetworkhandler_handleV23".} =
  if self.level.isClientSide():
    if packet.cameraId.id != -1 and packet.targetPlayerId.id != -1:
      let camera = TripodCamera(self.level.fetchEntity(packet.cameraId, false))
      let player = Player(self.level.fetchEntity(packet.targetPlayerId, false))
      if camera != nil and player != nil:
        camera.startTakingPicture(player)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ResourcePackDataInfoPacket) {.impl: "clientnetworkhandler_handleV24".} =
  let self {.cursor.} = self
  let manager = self.network.getResourcePackDownloadManager(self.packetSender, source, packet.packId)
  let packId = packet.packId
  let sourceCopy = source
  manager.addProgressCallback(proc (progress: float32) {.closure, raises: [].} =
    self.game.updateDownloadingPack(packId, uint64(manager.getDownloadedBytes()), false))
  manager.addCompletionCallback(proc (success: bool, reason: string) {.closure, raises: [].} =
    if reason == Util.EMPTY_STRING:
      return
    if success:
      self.game.updateDownloadingPack(packId, uint64(manager.getDownloadedBytes()), true)
    else:
      self.network.cleanupResourcePackManager(sourceCopy)
      self.onDisconnect(sourceCopy, "disconnect.downloadPack", false))
  self.game.addDownloadingPack(packet.packId, packet.compressedPackSize)
  manager.downloadFile(packet.packId, packet.maxChunkSize, int32(packet.chunkCount), packet.compressedPackSize, packet.hash)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ResourcePackChunkDataPacket) {.impl: "clientnetworkhandler_handleV25".} =
  let manager = self.network.getResourcePackDownloadManager(self.packetSender, source, packet.packId)
  let info = initUploadChunkInfo(int32(packet.chunkIndex), packet.progress, packet.progress + uint64(packet.data.len) - 1'u64)
  manager.chunkReceived(info, packet.data)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: BossEventPacket) {.impl: "clientnetworkhandler_handleV26".} =
  if self.level == nil:
    return
  let boss = self.level.fetchEntity(packet.bossId, false)
  if boss == nil:
    return
  let player = self.game.getPrimaryLocalPlayer()
  let kind = packet.eventType
  if player != nil:
    if kind == 2:
      if player.hasBossRegistered(boss.getUniqueID()):
        player.unRegisterTrackedBoss(boss.getUniqueID())

        let reply = BossEventPacket(unk4: 2, unk8: 1, unkc: 0x200000001'i64, bossId: boss.getUniqueID(),
          playerId: player.getUniqueID(), eventType: 3)
        self.level.getPacketSender().send(reply)
    elif kind == 0:
      if not player.hasBossRegistered(boss.getUniqueID()):
        player.registerTrackedBoss(boss.getUniqueID())
        let reply = BossEventPacket(unk4: 2, unk8: 1, unkc: 0x200000001'i64, bossId: boss.getUniqueID(),
          playerId: player.getUniqueID(), eventType: 1)
        self.level.getPacketSender().send(reply)
  self.level.broadcastBossEvent(BossEventUpdateType(int32(kind)), Mob(boss))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ShowCreditsPacket) {.impl: "clientnetworkhandler_handleV27".} =
  let self {.cursor.} = self
  let p = self.game.getPrimaryLocalPlayer()
  let entity = self.level.getRuntimeEntity(packet.runtimeId, false)
  if Entity(p) == entity and packet.state == 0:
    self.game.getScreenChooser().pushCreditsScreen(proc () {.closure, raises: [].} =
      let done = ShowCreditsPacket()
      done.unk4 = 2
      done.unk8 = 1
      done.runtimeId = self.game.getPrimaryLocalPlayer().getRuntimeID()
      done.state = 1
      self.packetSender.send(done))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: TransferPacket) {.impl: "clientnetworkhandler_handleV28".} =
  self.game.setServerToTransfer(packet.address, int16(packet.port))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: AddBehaviorTreePacket) {.impl: "clientnetworkhandler_handleV29".} =
  discard

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: PlaySoundPacket) {.impl: "clientnetworkhandler_handleV30".} =
  let pos = Vec3(x: float32(packet.pos.x) * 0.125'f32, y: float32(packet.pos.y) * 0.125'f32, z: float32(packet.pos.z) * 0.125'f32)
  self.level.handleSoundEvent(packet.name, pos, packet.volume, packet.pitch)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: StopSoundPacket) {.impl: "clientnetworkhandler_handleV31".} =
  if not packet.stopAll:
    self.level.handleStopSoundEvent(packet.name)
  else:
    self.level.handleStopAllSounds()

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: ShowStoreOfferPacket) {.impl: "clientnetworkhandler_handleV32".} =
  discard

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: UpdateTradePacket) {.impl: "clientnetworkhandler_handleV33".} =
  if self.level != nil:
    let entity = self.level.fetchEntity(packet.entityId, false)
    if entity != nil:
      if EntityClassTree.isTypeInstanceOf(EntityType(entity.getEntityTypeId()), EntityType(0x30f)):
        entity.setOffersFromPacket(packet)
        self.game.getPrimaryLocalPlayer().openTrading(packet.entityId)

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: UpdateEquipPacket) {.impl: "clientnetworkhandler_handleV34".} =
  if self.level != nil:
    let entity = self.level.fetchEntity(packet.entityId, false)
    if entity != nil:
      entity.setEquipFromPacket(packet)
      let player = self.game.getPrimaryLocalPlayer()
      player.openHorseInventory(packet.entityId)
      let manager = player.getContainerManager()
      if manager != nil:
        manager.setContainerId(ContainerID(int32(cast[int8](packet.containerId))))

proc handle(self: ClientNetworkHandler, source: NetworkIdentifier, packet: SetTitlePacket) {.impl: "clientnetworkhandler_handleV35".} =
  let gui = self.game.getGuiData()
  case packet.titleType
  of 0:
    gui.clearTitle()
  of 1:
    gui.resetTitle()
  of 2:
    gui.setTitle(packet.text)
  of 3:
    gui.setSubtitle(packet.text)
  of 4:
    gui.setActionBarMessage(packet.text)
  of 5:
    gui.setTitleAnimationTimes(packet.fadeInTime, packet.stayTime, packet.fadeOutTime)
  else:
    discard
