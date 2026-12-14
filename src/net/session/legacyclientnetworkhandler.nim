import api
import core/resource/skinpixels

proc connectedServerAddress(self: LegacyClientNetworkHandler): string =
  let info = self.client.getServerData().getNetworkHandler().getConnector().getConnectedGameInfo()
  result = info[].thirdParty.unk0
  if result.len == 0:
    result = info[].hostIp
    if info[].connectionType == 2:
      result = "[" & result & "]"
  result.add ":"
  result.add $info[].port

proc construct(self: LegacyClientNetworkHandler, client: ClientInstance, serverId: NetworkIdentifier, network: NetworkHandler, sender: PacketSender, keyManager: PrivateKeyManager, soundPlayer: SoundPlayer, certificate: Certificate, commands: var MinecraftCommands) {.impl: "legacyclientnetworkhandler_construct".} =
  construct(ClientNetworkHandler(self), network, sender, keyManager, client.getMinecraftGame(), commands)
  self.levelListener = LevelListener()
  self.client = client
  self.soundPlayer = soundPlayer
  self.clientLevel = nil
  self.serverId = serverId
  self.legacySender = sender
  self.entityLinks = @[]
  self.unkd0 = 0
  self.unkd4 = NetworkIdentifier(guid: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16, idType: 3)
  let copy = Certificate()
  copy.construct2(certificate)
  self.certificate = copy

proc destruct(self: LegacyClientNetworkHandler) {.impl: "legacyclientnetworkhandler_destruct".} =
  if self.clientLevel != nil:
    self.clientLevel.removeListener(self.levelListener)
  self.certificate = nil
  self.entityLinks = @[]

proc getRegion(self: LegacyClientNetworkHandler, dimension: int32): BlockSource {.impl: "legacyclientnetworkhandler_getRegion".} =
  self.clientLevel.createDimension(DimensionId(dimension)).getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD()

proc onConnect(self: LegacyClientNetworkHandler, id: NetworkIdentifier) {.impl: "legacyclientnetworkhandler_onConnect".} =
  discard id.toString()
  discard id.toString()
  self.unkd4 = id
  let randomId = self.client.getClientRandomId()
  let skin = self.client.getSkinRepository().getSelectedSkin(true)
  let address = self.connectedServerAddress()
  let skinData = self.client.getTextures().skinPixels(skin[])
  let language = I18n.getCurrentLanguage().getFullLanguageCode()
  let keys = self.privateKeyManager
  let request = ConnectionRequest.create(keys, self.certificate, address, cast[uint64](randomId), skin[].getSerializable(),
    skinData, self.client.getCurrentInputMode(), self.client.getOptions().getUIProfile(),
    self.client.getOptions().getGuiScale(), language, "", ADRole(2))
  let login = LoginPacket()
  login.unk4 = 2
  login.unk8 = 1
  login.connectionType = uint8(ord(self.client.getMinecraftGame().isEduMode()))
  login.protocolVersion = SharedConstants.NetworkProtocolVersion
  login.connectionRequest = newConnectionRequest(request)
  self.legacySender.send(login)

proc onUnableToConnect(self: LegacyClientNetworkHandler) {.impl: "legacyclientnetworkhandler_onUnableToConnect".} =
  self.client.getScreenChooser().setDisconnectScreen("", "disconnectionScreen.cantConnect", "")

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: DisconnectPacket) {.impl: "legacyclientnetworkhandler_handle".} =
  self.onDisconnect(source, packet.message, packet.hideDisconnectionMessage)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: StartGamePacket) {.impl: "legacyclientnetworkhandler_handleV2".} =
  if self.clientLevel != nil:
    self.client.setClientGameMode(GameType(packet.gameType))
    self.client.getLocalPlayer().getSupplies().clearInventoryWithDefault(packet.gameType == 1)
    return
  self.client.getGuiData().clearMessages()
  let settings = packet.settings
  let level = newMultiPlayerLevel(self.soundPlayer, packet.worldName, settings, self.client.getEventing(),
    self.client.getServerData().getResourceLoader(), self.client.getServerData().getStructureManager()[])
  self.clientLevel = level
  level.setLevelId(packet.levelId)
  self.clientLevel.getLevelData().setPremiumTemplatePackId(packet.templateName)
  self.level = self.clientLevel
  let dimension = self.clientLevel.createDimension(packet.settings.getDimension())
  let identity = ExtendedCertificate.getIdentity(self.certificate)
  let username = self.client.getOptions().getUsername()
  let certificate = Certificate()
  certificate.construct2(self.certificate)
  let player = newLocalPlayer(self.client, level, username, GameType(packet.gameType), self.serverId, identity, certificate)
  let randomId = self.client.getClientRandomId()
  player.unk1068 = cast[int32](uint32(cast[uint64](randomId) and 0xffffffff'u64))
  player.unk106c = cast[int32](uint32(cast[uint64](randomId) shr 32))
  player.setUniqueID(packet.uniqueId)
  player.setRuntimeID(packet.runtimeId)
  player.moveTo(packet.spawn, packet.rotation)
  player.setTeleportDestination(packet.spawn)
  player.prepareRegion(dimension.getChunkSource())
  let skin = self.client.getSkinRepository().getSelectedSkin(true)
  player.setSkin(skin[].getSerializable(), self.client.getTextures().skinPixels(skin[]))
  self.client.onClientCreatedLevel(level, player)
  self.client.setClientGameMode(GameType(packet.gameType))
  Item.mCreativeList.setLen(0)
  InventoryScreen.clearPopulatedItems()
  Recipes.getInstance().clearRecipes()
  FurnaceRecipes.getInstance()[].clearFurnaceRecipes()
  if packet.isTrial:
    var tick = Tick(t: packet.time)
    self.clientLevel.getLevelData().setCurrentTick(tick)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetTimePacket) {.impl: "legacyclientnetworkhandler_handleV3".} =
  if self.clientLevel == nil:
    self.unkd0 = packet.time
  else:
    self.clientLevel.setTime(packet.time)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetCommandsEnabledPacket) {.impl: "legacyclientnetworkhandler_handleV4".} =
  if self.clientLevel != nil:
    self.clientLevel.setCommandsEnabled(packet.enabled)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetDifficultyPacket) {.impl: "legacyclientnetworkhandler_handleV5".} =
  if self.clientLevel != nil:
    self.clientLevel.setDifficulty(Difficulty(int32(packet.difficulty)))

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AddPaintingPacket) {.impl: "legacyclientnetworkhandler_handleV6".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let region = self.client.getLocalPlayer().getRegion()
  let existing = self.clientLevel.takeEntity(packet.uniqueId)
  if existing != nil:
    self.clientLevel.queueEntityRemoval(existing, false)
  let painting = newPainting(region, packet.pos, packet.direction, packet.motive)
  discard MultiPlayerLevel(self.clientLevel).putEntity(region, packet.uniqueId, packet.runtimeId, painting)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AddEntityPacket) {.impl: "legacyclientnetworkhandler_handleV7".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let existing = self.clientLevel.takeEntity(packet.uniqueId)
  if existing != nil:
    self.clientLevel.queueEntityRemoval(existing, false)
  if packet.entityType == 1:
    return
  let entityType = EntityType(cast[int32](packet.entityType))
  let entity = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(entityType), nil, packet.pos, packet.rot)
  if entity == nil:
    return
  if EntityClassTree.isMob(entityType) or EntityClassTree.isMobLegacy(entityType):
    let mob = Mob(entity)
    mob.yHeadRotOld = packet.rot.y
    mob.yHeadRot = packet.rot.y
    for attribute in packet.syncedAttributes:
      var instance = mob.getMutableAttribute(Attribute.getByName(attribute.name)[])
      if instance == nil:
        if AttributeCollection.hasAttribute(attribute.name):
          discard mob.getAttributes()[].registerAttribute(Attribute.getByName(attribute.name)[])
          instance = mob.getMutableAttribute(Attribute.getByName(attribute.name)[])
          if instance != nil:
            instance.setRange(attribute.unk4, attribute.unk8, attribute.unkc)
      else:
        instance.setRange(attribute.unk4, attribute.unk8, attribute.unkc)
  let region = self.client.getLocalPlayer().getRegion()
  entity.lerpMotion(packet.velocity)
  let added = MultiPlayerLevel(self.clientLevel).putEntity(region, packet.uniqueId, packet.runtimeId, entity)
  added.getEntityData().assignValues(packet.unpackedData, added)
  added.reload()
  for link in packet.links:
    let linkPacket = SetEntityLinkPacket()
    linkPacket.unk4 = 2
    linkPacket.unk8 = 1
    linkPacket.link = link
    self.handle(source, linkPacket)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AddPlayerPacket) {.impl: "legacyclientnetworkhandler_handleV8".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let sameId = self.clientLevel.getPlayer(packet.uniqueId)
  if sameId != nil and not sameId.isRemoved():
    sameId.remove()
  let sameUuid = self.clientLevel.getPlayer(packet.uuid)
  if sameUuid != nil and not sameUuid.isRemoved():
    sameUuid.remove()
  let local = self.client.getLocalPlayer()
  let gameType = self.client.getLevel().getLevelData().getGameType()
  let player = newRemotePlayer(local, self.legacySender, gameType,
    NetworkIdentifier(guid: 0xffffffffffffffff'u64, systemIndex: 0xffff'u16, idType: 3), packet.uuid)
  player.setUniqueID(packet.uniqueId)
  player.setRuntimeID(packet.runtimeId)
  player.moveTo(packet.pos, packet.rot)
  player.setYHeadRot(packet.yHeadRot)
  player.setName(packet.name)
  player.lerpMotion(packet.velocity)
  player.getEntityData().assignValues(packet.unpackedData, player)
  var known = false
  var entry: PlayerListEntry
  for uuid, listed in self.clientLevel.getPlayerList().pairs:
    if uuid == packet.uuid:
      known = true
      entry = listed
      break
  if known:
    player.setSkin(entry.skinId, entry.skinData)
  else:
    let skin = self.client.getLocalPlayer().getSkin()
    var data = newSeq[uint8](int(cast[uint32](skin.getDataLength())))
    let source = cast[ptr UncheckedArray[uint8]](skin.getData())
    data.setLen(int(cast[uint32](skin.getDataLength())))
    for i in 0 ..< data.len:
      data[i] = source[i]
    player.setSkin(skin.getSkinId(), data)
  if packet.carriedItem.getId() == 0:
    player.getSupplies().clearSlot(9, ContainerID(0))
  else:
    player.getSupplies().replaceSlot(9, packet.carriedItem)
  discard player.getSupplies().moveToSelectedSlot(9, ContainerID(0))
  self.clientLevel.addPlayer(player)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: RemoveEntityPacket) {.impl: "legacyclientnetworkhandler_handleV9".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.takeEntity(packet.entityId)
    if entity != nil:
      discard self.client.getLocalPlayer()
      self.clientLevel.queueEntityRemoval(entity, false)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AddItemEntityPacket) {.impl: "legacyclientnetworkhandler_handleV10".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let region = self.client.getLocalPlayer().getRegion()
  let entity = EntityFactory.createSpawnedEntity(initEntityDefinitionIdentifier(EntityType(0x40)), nil, packet.pos, Vec2.ZERO)
  if entity == nil:
    return
  if not entity.hasCategory(EntityCategory(0x400)):
    return
  let itemEntity = ItemEntity(entity)
  discard itemEntity.item.assign(packet.item)
  itemEntity.throwTime = 0
  entity.velocity = packet.velocity
  entity.getEntityData().assignValues(packet.unpackedData, entity)
  let added = MultiPlayerLevel(self.clientLevel).putEntity(region, packet.uniqueId, packet.runtimeId, entity)
  added.reload()

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: MovePlayerPacket) {.impl: "legacyclientnetworkhandler_handleV11".} =
  if self.clientLevel != nil:
    let p = self.clientLevel.getRuntimePlayer(packet.runtimeId)
    if p != nil:
      let ride = self.clientLevel.getRuntimeEntity(packet.ridingId, false)
      if ride == nil:
        p.onGround = packet.onGround
        p.setPreviousPosRot(p.pos, p.rot)
        let old = p.getPosOld()
        p.velocity = Vec3(x: packet.pos.x - old.x, y: packet.pos.y - old.y, z: packet.pos.z - old.z)
        p.handleMovePlayerPacket(PlayerPositionMode(int32(packet.mode)), packet.pos, packet.rot, packet.yHeadRot, packet.unk38, packet.unk3c)
      else:
        p.normalTick()
        p.ySlideOffset = 0
        p.yHeadRot = packet.yHeadRot
        discard Entity(p).tick(p.getRegion())
        p.setPreviousPosRot(p.pos, p.rot)
        ride.positionRider(p, 0.0'f32)
        p.setRot(packet.rot)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: MoveEntityPacket) {.impl: "legacyclientnetworkhandler_handleV12".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.data.runtimeId, false)
    if entity != nil and not entity.isControlledByLocalInstance():
      let cur = entity.getPos()
      let newPos = packet.data.pos
      let teleported = packet.data.teleported
      let region = entity.getRegion()
      if not region.hasBlock(initBlockPos(newPos)) or (teleported and
          0.25'f32 < (newPos.z - cur.z) * (newPos.z - cur.z) + (newPos.x - cur.x) * (newPos.x - cur.x) +
          (newPos.y - cur.y) * (newPos.y - cur.y)):
        entity.unk1db = false
        entity.setPreviousPosRot(newPos, packet.data.getRot())
        entity.setPos(newPos)
        entity.setRot(packet.data.getRot())
        if entity.isRide():
          for rider in entity.riders:
            entity.positionRider(rider, 0.0'f32)
      else:
        entity.lerpTo(newPos, packet.data.getRot(), 3)
      if entity.hasCategory(EntityCategory(2)):
        Mob(entity).setYHeadRot(packet.data.getYHeadRot())
      entity.onGround = packet.data.onGround

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: UpdateBlockPacket) {.impl: "legacyclientnetworkhandler_handleV13".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let region = self.client.getLocalPlayer().getRegion()
  if not region.hasBlock(packet.pos):
    return
  let blockData = packet.data
  let updateFlags = int32(packet.flags)
  let full = FullBlock(id: Block.transformToValidBlockId(BlockID(value: packet.blockId), packet.pos), data: blockData)
  discard region.setBlockAndData(packet.pos, full, updateFlags, nil)
  if (full.id.value != FullBlock.AIR.id.value or full.data != FullBlock.AIR.data) and Block.mBlocks[full.id.value] != nil:
    if Block.mBlocks[full.id.value].hasProperty(BlockProperty(0x400)):
      let upper = Block.mWoodenDoor.getBlockState(BlockStateBlockStates(0xb)).getBool(full.data)
      let other = BlockPos(x: packet.pos.x, y: packet.pos.y + (if upper: -1'i32 else: 1'i32), z: packet.pos.z)
      let otherBlock = region.getBlockAndData(other)
      region.fireBlockChanged(other, otherBlock, otherBlock, updateFlags, nil)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ExplodePacket) {.impl: "legacyclientnetworkhandler_handleV14".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    var explosion = initExplosion(self.client.getLocalPlayer().getRegion(), nil, packet.pos, packet.radius, false)
    let toBlow = explosion.getToBlow()
    for pos in packet.blocks:
      toBlow[].incl(pos)
    explosion.finalizeExplosion()

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: BlockEventPacket) {.impl: "legacyclientnetworkhandler_handleV15".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    self.client.getLocalPlayer().getRegion().blockEvent(packet.pos.x, packet.pos.y, packet.pos.z, packet.b0, packet.b1)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: BlockEntityDataPacket) {.impl: "legacyclientnetworkhandler_handleV16".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    let region = self.client.getLocalPlayer().getRegion()
    let blockEntity = region.getBlockEntity(packet.pos)
    if blockEntity != nil:
      blockEntity.onUpdatePacket(packet.data, region)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: MobEffectPacket) {.impl: "legacyclientnetworkhandler_handleV17".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil and entity.hasCategory(EntityCategory(2)):
      if packet.eventId - 1'u8 < 2'u8:
        Mob(entity).addEffect(initMobEffectInstance(packet.effectId, packet.duration, packet.amplifier, false, packet.showParticles))
      elif packet.eventId == 3:
        Mob(entity).removeEffect(packet.effectId)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: GameRulesChangedPacket) {.impl: "legacyclientnetworkhandler_handleV18".} =
  if self.clientLevel != nil:
    self.clientLevel.getGameRules().deserializeRules(packet.data)

proc onPlayerReady(self: LegacyClientNetworkHandler, player: Player) {.impl: "legacyclientnetworkhandler_onPlayerReady".} =
  if player.isLocalPlayer():
    if self.unkd0 != 0:
      self.clientLevel.setTime(self.unkd0)
    self.clientLevel.addListener(self.levelListener)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: MobEquipmentPacket) {.impl: "legacyclientnetworkhandler_handleV19".} =
  if self.clientLevel == nil:
    return
  let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
  if entity == nil:
    return
  if not entity.hasCategory(EntityCategory(2)):
    return
  if not entity.hasCategory(EntityCategory(1)):
    Mob(entity).setCarriedItem(packet.item)
    return
  let p = Player(entity)
  let supplies = p.getSupplies()
  var slot: int32
  if p.clientId.idType == self.serverId.idType and p.clientId.equalsTypeData(self.serverId):
    slot = packet.selectedSlot
  else:
    if packet.containerId == 0x77:
      p.setOffhandSlot(packet.item)
      return
    if packet.containerId == 0x7b:
      supplies.setItem(0, packet.item, ContainerID(0x7b))
      supplies.selectSlot(0, ContainerID(0x7b))
      return
    if packet.item.getId() == 0:
      supplies.clearSlot(9, ContainerID(0))
    else:
      supplies.replaceSlot(9, packet.item)
    discard supplies.moveToSelectedSlot(9, ContainerID(0))
    slot = supplies.getSelectedSlot().slot
  supplies.selectSlot(slot, ContainerID(0))

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: MobArmorEquipmentPacket) {.impl: "legacyclientnetworkhandler_handleV20".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil and entity.hasCategory(EntityCategory(2)):
      Mob(entity).setArmor(ArmorSlot(0), packet.head)
      Mob(entity).setArmor(ArmorSlot(1), packet.torso)
      Mob(entity).setArmor(ArmorSlot(2), packet.legs)
      Mob(entity).setArmor(ArmorSlot(3), packet.feet)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetEntityDataPacket) {.impl: "legacyclientnetworkhandler_handleV21".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil:
      entity.getEntityData().assignValues(packet.items, entity)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetEntityMotionPacket) {.impl: "legacyclientnetworkhandler_handleV22".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil:
      entity.lerpMotion(packet.motion)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AnimatePacket) {.impl: "legacyclientnetworkhandler_handleV23".} =
  if self.clientLevel != nil:
    let entity = self.clientLevel.getRuntimeEntity(packet.runtimeId, false)
    if entity != nil:
      if entity.hasCategory(EntityCategory(1)):
        let action = packet.action
        if action < 0x80:
          if action == 1:
            Mob(entity).swing()
          elif action == 3:
            Player(entity).stopSleepInBed(false, false)
        elif action == 0x80 or action == 0x81:
          let ride = entity.getRide()
          if ride == nil:
            return
          if not EntityClassTree.isInstanceOf(ride, EntityType(0x5a)):
            return
          if not ride.isRider(entity):
            return
          Boat(ride).setRowingTime(Side(if action == 0x80: 1 else: 0), packet.data)
          return
      if packet.action == 4:
        self.client.getLevelRenderer().particleEngine[].createTrackingEmitter(entity, cast[ParticleType](2))

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetHealthPacket) {.impl: "legacyclientnetworkhandler_handleV24".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    self.client.getLocalPlayer().hurtTo(packet.health)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetSpawnPositionPacket) {.impl: "legacyclientnetworkhandler_handleV25".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    if packet.spawnType == 1:
      self.clientLevel.getLevelData().setSpawn(packet.pos)
    elif packet.spawnType == 0:
      self.client.getLocalPlayer().setRespawnPosition(packet.pos, packet.forced)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: HurtArmorPacket) {.impl: "legacyclientnetworkhandler_handleV26".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    self.client.getLocalPlayer().hurtArmor(packet.health)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ContainerOpenPacket) {.impl: "legacyclientnetworkhandler_handleV27".} =
  let player = self.client.getLocalPlayer()
  if player == nil:
    return
  if self.clientLevel == nil:
    return
  let noEntity = packet.entityId.id == -1
  case packet.containerType
  of 0:
    if noEntity:
      let blockEntity = self.client.getLocalPlayer().getRegion().getBlockEntity(packet.pos)
      if blockEntity == nil:
        return
      if not blockEntity.isType(BlockEntityType.betChest) and not blockEntity.isType(BlockEntityType.betEnderChest) and
          not blockEntity.isType(BlockEntityType.betShulkerBox):
        return
      player.openContainer(blockEntity.getPosition())
    else:
      let entity = player.getLevel().fetchEntity(packet.entityId, false)
      if entity == nil:
        return
      if entity.getContainerComponent() != nil:
        player.openContainer(packet.entityId)
  of 2:
    player.openFurnace(packet.pos)
  of 3:
    player.openEnchanter(packet.pos)
  of 4:
    player.openBrewingStand(packet.pos)
  of 5:
    player.openAnvil(packet.pos)
  of 6, 7:
    let blockEntity = self.client.getLocalPlayer().getRegion().getBlockEntity(packet.pos)
    if blockEntity == nil:
      return
    if not blockEntity.isType(BlockEntityType.betDispenser) and not blockEntity.isType(BlockEntityType.betDropper):
      return
    let pos = blockEntity.getPosition()
    let isDropper = blockEntity.isType(BlockEntityType.betDropper)
    player.openDispenser(pos, not isDropper)
  of 8:
    if noEntity:
      let blockEntity = self.client.getLocalPlayer().getRegion().getBlockEntity(packet.pos)
      if blockEntity == nil:
        return
      if not blockEntity.isType(BlockEntityType.betHopper):
        return
      player.openHopper(blockEntity.getPosition())
    else:
      let entity = player.getLevel().fetchEntity(packet.entityId, false)
      if entity == nil:
        return
      if entity.getContainerComponent() != nil:
        player.openHopper(packet.entityId)
  of 0xc:
    if not noEntity:
      let entity = player.getLevel().fetchEntity(packet.entityId, false)
      if entity == nil:
        return
      if entity.getContainerComponent() != nil:
        player.openHorseInventory(packet.entityId)
  of 0xd:
    if noEntity:
      let blockEntity = self.client.getLocalPlayer().getRegion().getBlockEntity(packet.pos)
      if blockEntity == nil:
        return
      if not blockEntity.isType(BlockEntityType.betBeacon):
        return
      player.openBeacon(blockEntity.getPosition())
  of 0xe:
    player.openStructureEditor(packet.pos)
    return
  of 0xf:
    if not noEntity:
      let entity = player.getLevel().fetchEntity(packet.entityId, false)
      if entity == nil:
        return
      if not EntityClassTree.isTypeInstanceOf(EntityType(entity.getEntityTypeId()), EntityType(0x30f)):
        return
      player.openTrading(packet.entityId)
  of 0x10:
    if noEntity:
      let blockEntity = player.getRegion().getBlockEntity(packet.pos)
      if blockEntity == nil:
        return
      if not blockEntity.isType(BlockEntityType.betCommandBlock):
        return
      player.openCommandBlock(blockEntity.getPosition())
    else:
      let entity = player.getLevel().fetchEntity(packet.entityId, false)
      if entity == nil:
        return
      if entity.getEntityTypeId() != 0x80064:
        return
      if entity.getContainerComponent() != nil:
        player.openCommandBlockMinecart(packet.entityId)
  of 0xff:
    player.openInventory()
  else:
    discard

  let opened = packet.containerType in {0'u8, 2, 3, 4, 5, 6, 7, 8, 0xc, 0xd, 0xf, 0x10, 0xff}
  let manager = player.getContainerManager()
  if opened and manager != nil and uint8(ord(manager.getContainerType()) and 0xff) == packet.containerType:
    manager.setContainerId(ContainerID(int32(cast[int8](packet.containerId))))

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ContainerClosePacket) {.impl: "legacyclientnetworkhandler_handleV28".} =
  if self.client.getLocalPlayer() != nil:
    let manager = self.client.getLocalPlayer().getContainerManager()
    if manager != nil:
      self.client.getLocalPlayer().closeScreen()

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ContainerSetContentPacket) {.impl: "legacyclientnetworkhandler_handleV29".} =
  if self.client.getLocalPlayer() == nil:
    return
  let entity = self.client.getLocalPlayer().getLevel().fetchEntity(packet.targetId, false)
  var mob: Mob = nil
  if entity != nil and entity.hasCategory(EntityCategory(2)):
    mob = Mob(entity)
  let supplies = self.client.getLocalPlayer().getSupplies()
  let player = self.client.getLocalPlayer()
  let manager = player.getContainerManager()
  let count = int32(packet.items.len)
  let id = packet.containerId
  if id == 0x77:
    mob.setOffhandSlot(packet.items[0])
  elif id == 0x78:
    if count > 0:
      var i = 0'i32
      while true:
        mob.setArmor(ArmorSlot(i), packet.items[i])
        inc i
        if not (i < min(int32(packet.items.len), 4'i32)):
          break
  elif id == 0x79:
    if manager != nil:
      player.deleteContainerManager()
    Item.mCreativeList.setLen(0)
    InventoryScreen.clearPopulatedItems()
    for item in packet.items:
      Item.addCreativeItem(item)
  elif id == 0x7b:
    let proxy = player.getSupplies()
    proxy.setContainerSize(count, ContainerID(0x7b))
    for i in 0 ..< count:
      proxy.setItem(i, packet.items[i], ContainerID(0x7b))
  elif id == 0:
    discard supplies.clearInventory(-1)
    let size = supplies.getContainerSize(ContainerID(0))
    if size - 9 != count:
      supplies.setContainerSize(count + 9, ContainerID(0))
    var i = 0'i32
    while i < supplies.getContainerSize(ContainerID(0)) - 9:
      player.getInventoryMenu().setSlot(i, packet.items[i])
      inc i
    if packet.hotbar.len > 0:
      var slot = 0'i32
      while true:
        if supplies.getLinkedSlotsCount() <= slot:
          break
        supplies.getLinkedSlots()[slot] = packet.hotbar[slot]
        let item = supplies.getItem(packet.hotbar[slot], ContainerID(0))
        supplies.setItem(slot, item, ContainerID(0))
        inc slot
        if not (slot < int32(packet.hotbar.len)):
          break
  elif manager != nil and (int32(manager.getContainerId()) and 0xff) == int32(cast[uint8](id)) and packet.items.len != 0:
    for i in 0 ..< count:
      manager.setSlot(i, packet.items[i])
  self.client.getScreen().onInternetUpdate()

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ContainerSetSlotPacket) {.impl: "legacyclientnetworkhandler_handleV30".} =
  if self.client.getLocalPlayer() == nil:
    return
  if packet.selectSlot == 1:
    self.client.getLocalPlayer().getSupplies().selectSlot(packet.hotbarSlot, ContainerID(int32(cast[int8](packet.containerId))))
  elif packet.selectSlot == 0:
    let containerId = packet.containerId
    let manager = self.client.getLocalPlayer().getContainerManager()
    if containerId == 0:
      self.client.getLocalPlayer().getInventoryMenu().setSlot(packet.slot, packet.item)
      self.client.getLocalPlayer().getInventoryMenu().setLastSlot(packet.slot, packet.item)
    elif containerId == 0x77:
      self.client.getLocalPlayer().setOffhandSlot(packet.item)
    elif containerId == 0x7b:
      self.client.getLocalPlayer().getSupplies().setItem(packet.slot, packet.item, ContainerID(0x7b))
    elif containerId == 0x78:
      self.client.getLocalPlayer().setArmor(ArmorSlot(packet.slot), packet.item)
    elif manager != nil and (int32(manager.getContainerId()) and 0xff) == int32(containerId):
      manager.setSlot(packet.slot, packet.item)
  self.client.getScreen().onInternetUpdate()

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ContainerSetDataPacket) {.impl: "legacyclientnetworkhandler_handleV31".} =
  if self.client.getLocalPlayer() != nil:
    let manager = self.client.getLocalPlayer().getContainerManager()
    if manager != nil:
      if (int32(manager.getContainerId()) and 0xff) == int32(packet.containerId):
        manager.setData(packet.id, packet.value)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: AdventureSettingsPacket) {.impl: "legacyclientnetworkhandler_handleV32".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    packet.fillIn(self.clientLevel.getAdventureSettings(), self.client.getLocalPlayer().abilities)

proc handleEntityLink(self: LegacyClientNetworkHandler, link: EntityLink) {.impl: "legacyclientnetworkhandler_handleEntityLink".} =
  let ride = self.clientLevel.fetchEntity(link.a, false)
  let rider = self.clientLevel.fetchEntity(link.b, false)
  if ride == nil or rider == nil:
    return
  if link.kind - 1'u8 < 2'u8:
    discard rider.startRiding(ride)
  elif link.kind == 0:
    if ride.isRider(rider):
      rider.stopRiding(true, link.immediate)

proc getEntityLinksFor(self: LegacyClientNetworkHandler, entity: Entity): seq[EntityLink] {.impl: "legacyclientnetworkhandler_getEntityLinksFor".} =
  let id = entity.getUniqueID()
  var i = 0
  while i < self.entityLinks.len:
    if self.entityLinks[i].a.id == id.id or self.entityLinks[i].b.id == id.id:
      result.add(self.entityLinks[i])
      self.entityLinks.delete(i)
    else:
      inc i

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: SetEntityLinkPacket) {.impl: "legacyclientnetworkhandler_handleV33".} =
  if self.clientLevel == nil:
    return
  if self.clientLevel.fetchEntity(packet.link.a, false) == nil or self.clientLevel.fetchEntity(packet.link.b, false) == nil:
    self.entityLinks.add(packet.link)
    return
  let ride = self.clientLevel.fetchEntity(packet.link.a, false)
  let rider = self.clientLevel.fetchEntity(packet.link.b, false)
  if ride == nil or rider == nil:
    return
  if packet.link.kind - 1'u8 < 2'u8:
    discard rider.startRiding(ride)
  elif packet.link.kind == 0 and ride.isRider(rider):
    rider.stopRiding(true, packet.link.immediate)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: FullChunkDataPacket) {.impl: "legacyclientnetworkhandler_handleV34".} =
  if self.clientLevel == nil or self.client.getLocalPlayer() == nil:
    return
  let region = self.client.getLocalPlayer().getRegion()
  let chunk = NetworkChunkSource(region.getDimension2().getChunkSource()).getIncomingChunk(packet.pos)
  let stream = newReadOnlyBinaryStream(packet.data, true)
  let input = BinaryDataInput(stream: stream)
  let count = cast[int8](stream.getByte())
  var index: uint32 = 0
  if count != 0:
    while true:
      chunk.deserializeSubChunk(uint8(index and 0xff), input)
      chunk.deserializeSubChunkLighting(uint8(index and 0xff), input)
      index = index + 1
      if not (index < cast[uint32](int32(count))):
        break
  let dimension = region.getDimension2()
  let total = chunk.subChunkCount and 0x3fffffff'u32
  if index < total:
    let maxSky = dimension.defaultBrightness.sky.value == Brightness.MAX.value
    while index < total:
      chunk.subChunks[index][].reset(maxSky, false)
      index = index + 1
  chunk.deserialize2DMaps(input)
  chunk.deserializeBorderBlocks(input)
  chunk.deserializeBlockExtraData(input)
  chunk.deserializeBlockEntities(input)
  chunk.recomputeHeightMap(false)
  chunk.cachedDataState = 0
  if chunk.tryChangeState(ChunkState(0), ChunkState(8)):
    chunk.setFinalized(LevelChunkFinalization(2))
  else:
    region.fireAreaChanged(chunk.getMin(), chunk.getMax())

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: ChangeDimensionPacket) {.impl: "legacyclientnetworkhandler_handleV35".} =
  if self.clientLevel != nil and self.client.getLocalPlayer() != nil:
    self.client.getLocalPlayer().changeDimension(packet)

proc handle(self: LegacyClientNetworkHandler, source: NetworkIdentifier, packet: PlayerListPacket) {.impl: "legacyclientnetworkhandler_handleV36".} =
  if self.clientLevel != nil:
    if packet.action == 1:
      for entry in packet.entries:
        self.clientLevel.getPlayerList().del(entry.uuid)
    elif packet.action == 0:
      for entry in packet.entries:
        self.clientLevel.getPlayerList()[entry.uuid] = entry
        let p = self.clientLevel.getPlayer(entry.uuid)
        if p != nil:
          p.setSkin(entry.skinId, entry.skinData)

proc onBlockChanged(self: LegacyClientNetworkHandler, a0: BlockSource, a1: BlockPos, a2: FullBlock, a3: FullBlock, a4: int32, a5: Entity) {.impl: "legacyclientnetworkhandler_onBlockChanged".} =
  discard
