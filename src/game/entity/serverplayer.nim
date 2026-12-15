import gamemath
import api
import nearby, chunkorder
from workbuffers import chunkOrderBuffer, nearbyBuffer

proc construct(self: ServerPlayer, level: Level, packetSender: PacketSender, networkHandler: NetworkHandler, gameType: GameType, clientId: NetworkIdentifier, onPlayerLoaded: proc (a0: ServerPlayer) {.closure, raises: [].}, skin: SkinInfoData, uuid: MceUUID, certificate: Certificate, a9: int32, api: MinecraftApiApi) {.impl: "serverplayer_construct".} =
  construct(Player(self), level, packetSender, gameType, clientId, skin, uuid, certificate, api)
  self.networkHandler = networkHandler
  self.onPlayerLoadedCallback = onPlayerLoaded
  self.containerCounter = 1
  self.loading = true
  self.unk1228 = a9
  self.inventoryMenu = newInventoryMenu(self, self.getSupplies().getInventoryContainer())
  self.teacher = false
  self.unk1250 = 4
  self.clientViewSource = nil
  self.unk1258 = 0
  self.structureFeature = 0
  self.queuedChunks = @[]
  self.trackedEntities = initHashMap[EntityUniqueID, Unowned[Entity]](10)
  self.knownEntities = initHashSetStd[EntityUniqueID](10)
  self.unk109c = true
  self.footSize = 0

proc sendTo(self: ServerPlayer, packet: Packet) =
  self.packetSender.send(self.clientId, packet)

proc sendRemoveKnownEntities(self: ServerPlayer) =
  var node = self.knownEntities.firstNode()
  while node != 0:
    self.sendTo(RemoveEntityPacket(unk4: 2, unk8: 1, entityId: self.knownEntities.nodeKey(node)))
    node = self.knownEntities.nextNode(node)
  self.knownEntities.clear()

proc destruct(self: ServerPlayer) {.impl: "serverplayer_destruct".} =
  let view = self.clientViewSource
  self.clientViewSource = nil
  if view != nil:
    view.destruct()
  self.knownEntities.clear()
  self.trackedEntities.clear()
  self.queuedChunks = @[]
  self.inventoryMenu.destruct()
  self.onPlayerLoadedCallback = nil
  Player_destruct(self)

proc stopSleepInBed(self: ServerPlayer, a0: bool, a1: bool) {.impl: "serverplayer_stopSleepInBed".} =
  if self.isSleeping():
    self.sendTo(AnimatePacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), action: 3, data: 0))
  Player_stopSleepInBed(self, a0, a1)

proc push(self: ServerPlayer, a0: Vec3) {.impl: "serverplayer_push".} =
  Entity_push(self, a0)
  self.move(self.velocity)
  let packet = SetEntityMotionPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), motion: self.getVelocity())
  self.getDimension().sendPacketForEntity(self, packet, nil)

proc partialPush(self: ServerPlayer, a0: Vec3) {.impl: "serverplayer_partialPush".} =
  Entity_push(self, a0)
  let packet = SetEntityMotionPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), motion: self.getVelocity())
  self.getDimension().sendPacketForEntity(self, packet, nil)

proc knockback(self: ServerPlayer, a0: Entity, a1: int32, a2: float32, a3: float32, a4: float32) {.impl: "serverplayer_knockback".} =
  Mob_knockback(self, a0, a1, a2, a3, a4)
  let packet = SetEntityMotionPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), motion: self.getVelocity())
  self.getDimension().sendPacketForEntity(self, packet, nil)

proc aiStep(self: ServerPlayer) {.impl: "serverplayer_aiStep".} =
  self.updateAttackAnim()
  self.playMovementSound(self.onGround)
  Player_aiStep(self)

proc tickWorld(self: ServerPlayer, tick: Tick): int32 {.impl: "serverplayer_tickWorld".} =
  let ticks = Player_tickWorld(self, tick)
  self.sendQueuedChunks()
  self.updateNearbyEntities()
  if self.loading:
    if 0x68 < ticks and 0x68 < self.unk1088 and self.hasTeleportDestination:
      if self.onPlayerLoadedCallback != nil:
        self.onPlayerLoadedCallback(self)
      self.loading = false
      self.unk1131 = true
      self.respawn()
      self.sendTo(PlayStatusPacket(unk4: 2, unk8: 1, status: 3))
  ticks

proc sendQueuedChunks(self: ServerPlayer) {.impl: "serverplayer_sendQueuedChunks".} =
  let self {.cursor.} = self
  orderChunks(self.queuedChunks, chunkOrderBuffer, self.pos.x, self.pos.z)
  let peer = self.networkHandler.getPeerForUser(self.clientId)
  if peer != nil:
    discard peer.getNetworkStatus()
  var sent = 0'i32
  var i = 0
  while i < self.queuedChunks.len:
    let ok = self.sendQueuedChunk(self.queuedChunks[i])
    self.queuedChunks[i].sent = ok
    if ok:
      inc sent
      if sent == self.unk1228:
        break
    inc i
  var kept = 0
  for index in 0 ..< self.queuedChunks.len:
    if not self.queuedChunks[index].sent:
      if index != kept: swap(self.queuedChunks[index], self.queuedChunks[kept])
      inc kept
  self.queuedChunks.setLen(kept)

proc updateNearbyEntities(self: ServerPlayer) {.impl: "serverplayer_updateNearbyEntities".} =
  self.trackedEntities.clear()
  self.scanForNewEntities()
  var node = self.trackedEntities.firstNode()
  while node != 0:
    let entity = self.trackedEntities.nodeVal(node)
    node = self.trackedEntities.nextNode(node)
    if entity.getUniqueID() in self.knownEntities:
      continue
    self.knownEntities.incl(entity.getUniqueID())
    if not entity.canSynchronizeNewEntity():
      continue
    self.sendTo(entity.getAddPacket())
    if entity.hasCategory(EntityCategory(2)):

      let mob = cast[Mob](entity)
      if mob.getArmorTypeHash() != 0:
        self.sendTo(newMobArmorEquipmentPacket(mob))
      let carried = mob.getCarriedItem()
      if carried.valid and carried.item != nil and not carried[].isNull():
        self.sendTo(MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(),
                                       item: initItemInstance(mob.getCarriedItem()[])))
      let slot = self.getSelectedItemSlot()
      let own = MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
                                   item: initItemInstance(self.hand[1]), slot: 0, selectedSlot: slot,
                                   unk48: false, containerId: 0x77, slotByte: 0,
                                   selectedSlotByte: uint8(slot and 0xff), containerIdByte: 0x77)
      self.level.getPacketSender().send(own)
      if not entity.isAlive():
        self.sendTo(EntityEventPacket(unk4: 2, unk8: 1, runtimeId: entity.getRuntimeID(), eventId: 3, data: 0))
    if entity.isRiding():
      let rideId = entity.ride.getUniqueID()
      let link = EntityLink(kind: 1, a: rideId, b: entity.getUniqueID(), immediate: false)
      self.sendTo(SetEntityLinkPacket(unk4: 2, unk8: 1, link: link))
  node = self.knownEntities.firstNode()
  # lookup may assign missing player ids
  var idsReady = false
  while node != 0:
    let id = self.knownEntities.nodeKey(node)
    let next = self.knownEntities.nextNode(node)
    let tracked = id in self.trackedEntities
    if tracked and not idsReady:
      idsReady = true
      for player in self.level.activePlayers:
        if player.get().uniqueID.id == -1:
          idsReady = false
          break
    if not tracked or not idsReady:
      let entity = self.level.fetchEntity(id, false)
      if not tracked and (entity == nil or not entity.isAutonomous()):
        self.knownEntities.delNode(node)
        self.sendTo(RemoveEntityPacket(unk4: 2, unk8: 1, entityId: id))
        idsReady = false
    node = next
  self.trackedEntities.clear()

proc normalTick(self: ServerPlayer) {.impl: "serverplayer_normalTick".} =
  if self.unkf98 != 0:
    return
  if int32(self.positionMode) == 2:
    self.posPrev = self.pos
    self.posOld = self.pos
    self.fallDistance = 0
    self.velocity = Vec3(x: 0, y: 0, z: 0)
    self.interpolator.stop()
  Player_normalTick(self)
  let countdown = self.unk1258
  self.unk1258 = countdown -% 1
  if countdown < 2:
    let source = self.getRegion().getChunkSource()
    self.structureFeature = cast[int8](uint8(int32(source.getFeatureTypeAt(initBlockPos(self.getPos()))) and 0xff))
    self.unk1258 = 0x50
    self.getLevel().broadcastEntityEvent(self, EntityEvent(0x42), int32(self.structureFeature))
  if not self.itemInUse.isNull():
    dec self.itemUseDuration
  let manager = self.getContainerManager()
  if manager != nil:
    manager.broadcastChanges()
  self.inventoryMenu.broadcastChanges()
  self.pushEntities()
  if self.isGliding() and not (-0.5'f32 >= self.velocity.y):
    self.fallDistance = 1.0'f32
  if not self.abilities.isFlying():
    if not self.unkd7 and self.onGround:
      if not (0.0'f32 >= self.fallDistance):
        let reduced = self.fallDistance + -0.2'f32
        var remaining = 0.0'f32
        remaining = maxss(0.0'f32, reduced)
        self.fallDistance = remaining
        self.checkFallDamage(0.0'f32, true)
  else:
    self.fallDistance = 0
  self.unkd7 = self.onGround

proc hurtArmor(self: ServerPlayer, a0: int32) {.impl: "serverplayer_hurtArmor".} =
  Mob_hurtArmor(self, a0)
  self.sendTo(HurtArmorPacket(unk4: 2, unk8: 1, health: a0))

proc checkFallDamage(self: ServerPlayer, a0: float32, a1: bool) {.impl: "serverplayer_checkFallDamage".} =
  if a1 and not (0.0'f32 >= self.fallDistance):
    let pos = self.getBlockOnPos()
    self.region.getBlock(pos).transformOnFall(self.region, pos, self, self.fallDistance)
    self.fallDistance = 0

proc handleFallDistanceOnServer(self: ServerPlayer, a0: float32, a1: bool) {.impl: "serverplayer_handleFallDistanceOnServer".} =
  if a1:
    let source = newEntityDamageSource(EntityDamageCause(0xc))
    discard self.hurt(source, 0x14, true, false)
  else:
    Mob_causeFallDamage(self, a0)

proc sendOpen(self: ServerPlayer, kind: uint8, pos: BlockPos, id: EntityUniqueID) =
  self.sendTo(ContainerOpenPacket(unk4: 2, unk8: 1, containerId: cast[uint8](self.containerCounter),
                                  containerType: kind, pos: pos, entityId: id))

proc counterId(self: ServerPlayer): ContainerID =
  ContainerID(int32(self.containerCounter))

const
  noEntity = EntityUniqueID(id: -1)
  noPos = BlockPos(x: 0, y: 0, z: 0)

proc openContainer(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openContainer".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0, pos, noEntity)
    let blockEntity = self.getRegion().getBlockEntity(pos)
    if blockEntity.isType(betChest):
      self.setContainerManager(newChestContainerManagerModel(self.counterId(), self, pos, betChest))
    elif blockEntity.isType(betEnderChest):
      self.setContainerManager(newChestContainerManagerModel(self.counterId(), self, pos, betEnderChest))
    elif blockEntity.isType(betShulkerBox):
      self.setContainerManager(newChestContainerManagerModel(self.counterId(), self, pos, betShulkerBox))

proc nextContainerCounter(self: ServerPlayer) {.impl: "serverplayer_nextContainerCounter".} =
  self.containerCounter = if self.containerCounter + 1 < 100: self.containerCounter + 1 else: 1

proc setContainerManager(self: ServerPlayer, manager: IContainerManager) {.impl: "serverplayer_setContainerManager".} =
  Player(self).setContainerManager(manager)
  let current = self.getContainerManager()
  if current != nil:
    current.setContainerId(self.counterId())

proc openContainer(self: ServerPlayer, id: EntityUniqueID) {.impl: "serverplayer_openContainerV2".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0, noPos, id)
    self.setContainerManager(newChestContainerManagerModel(self.counterId(), self, id))

proc openFurnace(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openFurnace".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(2, pos, noEntity)
    self.setContainerManager(newFurnaceContainerManagerModel(self.counterId(), self, pos))

proc openBrewingStand(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openBrewingStand".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(4, pos, noEntity)
    self.setContainerManager(newBrewingStandContainerManagerModel(self.counterId(), self, pos))

proc openHopper(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openHopper".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(8, pos, noEntity)
    self.setContainerManager(newHopperContainerManagerModel(self.counterId(), self, pos))

proc openHopper(self: ServerPlayer, id: EntityUniqueID) {.impl: "serverplayer_openHopperV2".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(8, noPos, id)
    self.setContainerManager(newHopperContainerManagerModel(self.counterId(), self, id))

proc openDispenser(self: ServerPlayer, pos: BlockPos, a1: bool) {.impl: "serverplayer_openDispenser".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(if a1: 6 else: 7, pos, noEntity)
    if a1:
      self.setContainerManager(newDispenserContainerManagerModel(self.counterId(), self, pos))
    else:
      self.setContainerManager(newDropperContainerManagerModel(self.counterId(), self, pos))

proc openCommandBlock(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openCommandBlock".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0x10, pos, noEntity)
    self.setContainerManager(newCommandBlockContainerManagerModel(self.counterId(), self, pos))

proc openCommandBlockMinecart(self: ServerPlayer, id: EntityUniqueID) {.impl: "serverplayer_openCommandBlockMinecart".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0x10, noPos, id)
    self.setContainerManager(newCommandBlockContainerManagerModel(self.counterId(), self, id))

proc openBeacon(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openBeacon".} =
  if self.getContainerManager() != nil:
    return
  self.nextContainerCounter()
  self.sendOpen(0xd, pos, noEntity)
  self.setContainerManager(newBeaconContainerManagerModel(self.counterId(), self, pos))

proc openHorseInventory(self: ServerPlayer, id: EntityUniqueID) {.impl: "serverplayer_openHorseInventory".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    let entity = self.getLevel().fetchEntity(id, false)
    self.sendTo(entity.createUpdateEquipPacket(int32(self.containerCounter)))
    self.setContainerManager(newHorseContainerManagerModel(self.counterId(), self, id))

proc openTrading(self: ServerPlayer, id: EntityUniqueID) {.impl: "serverplayer_openTrading".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    let entity = self.getLevel().fetchEntity(id, false)
    self.sendTo(entity.createUpdateTradePacket(int32(self.containerCounter)))
    self.setContainerManager(newTradeContainerManagerModel(self.counterId(), self, id))

proc openPortfolio(self: ServerPlayer) {.impl: "serverplayer_openPortfolio".} =
  discard

proc openNpcInteractScreen(self: ServerPlayer, entity: Entity) {.impl: "serverplayer_openNpcInteractScreen".} =
  discard

proc openInventory(self: ServerPlayer) {.impl: "serverplayer_openInventory".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0xff, noPos, noEntity)

proc openAnvil(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openAnvil".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(5, pos, noEntity)
    self.setContainerManager(newAnvilContainerManagerModel(self.counterId(), self, pos))

proc openEnchanter(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openEnchanter".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(3, pos, noEntity)
    self.setContainerManager(newEnchantingContainerManagerModel(self.counterId(), self, pos))

proc openStructureEditor(self: ServerPlayer, pos: BlockPos) {.impl: "serverplayer_openStructureEditor".} =
  if self.canOpenContainerScreen():
    self.nextContainerCounter()
    self.sendOpen(0xe, pos, noEntity)
    self.setContainerManager(nil)

proc deleteContainerManager(self: ServerPlayer) {.impl: "serverplayer_deleteContainerManager".} =
  let manager = self.getContainerManager()
  if manager != nil:
    self.sendTo(ContainerClosePacket(unk4: 2, unk8: 1, containerId: cast[uint8](int8(int32(manager.getContainerId())))))
  Player_deleteContainerManager(self)

proc doDeleteContainerManager(self: ServerPlayer) {.impl: "serverplayer_doDeleteContainerManager".} =
  Player_deleteContainerManager(self)

proc checkMovementStats(self: ServerPlayer, delta: Vec3) {.impl: "serverplayer_checkMovementStats".} =
  let distance = sqrt(delta.z * delta.z + delta.x * delta.x + delta.y * delta.y) + self.transformDistance
  self.transformDistance = distance
  if distance > Player.DISTANCE_TO_TRANSFORM_EVENT:
    MinecraftEventing.fireEventPlayerTransform(self)
    self.transformDistance = 0
  Player_checkMovementStats(self, delta)

proc setPermissions(self: ServerPlayer, level: CommandPermissionLevel) {.impl: "serverplayer_setPermissions".} =
  Player_setPermissions(self, level)
  let settings = self.getLevel().getAdventureSettings()
  var flags = uint32(settings.immutableWorld)
  if settings.noPvM:
    flags = flags or 2
  if settings.noMvP:
    flags = flags or 4
  if settings.showNameTags:
    flags = flags or 0x10
  else:
    flags = flags and 0xef
  if settings.autoJump:
    flags = flags or 0x20
  else:
    flags = flags and 0xdf
  if self.abilities.getBool(Abilities.MAYFLY):
    flags = flags or 0x40
  else:
    flags = flags and 0xbf
  if self.abilities.getBool(Abilities.NOCLIP):
    flags = flags or 0x80
  else:
    flags = flags and 0x7f
  if self.abilities.getBool(Abilities.WORLDBUILDER):
    flags = flags or 0x100
  if self.abilities.getBool(Abilities.FLYING):
    flags = flags or 0x200
  if self.abilities.getBool(Abilities.MUTED):
    flags = flags or 0x400
  let permissions = self.abilities.getCommandPermissions()
  self.sendTo(AdventureSettingsPacket(unk4: 2, unk8: 1, flags: flags,
                                      userPermissions: uint8(int32(permissions) and 0xff)))

proc prepareRegion(self: ServerPlayer, mainChunkSource: ChunkSource) {.impl: "serverplayer_prepareRegion".} =
  let self {.cursor.} = self
  Player_prepareRegion(self, mainChunkSource)
  if self.clientViewSource == nil:
    let created = newPlayerChunkSource(self, mainChunkSource, self.unk1250 shl 4,
      proc (chunk: LevelChunk) {.closure, raises: [].} =
        self.queuedChunks.add(ServerPlayerQueuedChunk(dimension: chunk.getDimensionId(),
                                                      pos: chunk.getPosition(), sent: false)))
    let old = self.clientViewSource
    self.clientViewSource = created
    if old != nil:
      old.destruct()

proc moveView(self: ServerPlayer) {.impl: "serverplayer_moveView".} =
  Player_moveView(self)
  if self.clientViewSource != nil and self.unk1131:
    self.clientViewSource.center(16.0'f32)

proc setContainerData(self: ServerPlayer, manager: IContainerManager, id: int32, value: int32) {.impl: "serverplayer_setContainerData".} =
  let containerId = cast[uint8](int8(int32(manager.getContainerId())))
  self.sendTo(ContainerSetDataPacket(unk4: 2, unk8: 1, id: id, value: value, containerId: containerId))

proc slotChanged(self: ServerPlayer, manager: IContainerManager, slot: int32, oldItem: ItemInstance, newItem: ItemInstance, a4: bool) {.impl: "serverplayer_slotChanged".} =
  if not a4:
    var containerId = 0'u8
    if manager != self.inventoryMenu.containerManager:
      containerId = cast[uint8](int8(int32(manager.getContainerId())))
    self.sendTo(ContainerSetSlotPacket(unk4: 2, unk8: 1, containerId: containerId, slot: slot, hotbarSlot: 0,
                                       item: initItemInstance(newItem), selectSlot: 0))

proc refreshContainer(self: ServerPlayer, manager: IContainerManager, items: seq[ItemInstance]) {.impl: "serverplayer_refreshContainer".} =
  if self.hasUniqueID():
    let id = self.getUniqueID()
    let containerId = int8(int32(manager.getContainerId()))
    var copies = newSeqOfCap[ItemInstance](items.len)
    for item in items:
      copies.add(initItemInstance(item))
    self.sendTo(ContainerSetContentPacket(unk4: 2, unk8: 1, containerId: containerId, targetId: id,
                                          items: copies, hotbar: @[]))

proc displayLocalizableMessage(self: ServerPlayer, message: string, params: seq[string], a2: bool) {.impl: "serverplayer_displayLocalizableMessage".} =
  self.sendTo(TextPacket.createTranslated(message, params))

proc displayWhisperMessage(self: ServerPlayer, author: string, message: string) {.impl: "serverplayer_displayWhisperMessage".} =
  self.sendTo(newTextPacket(TextPacketType(6), author, message, @[]))

proc disconnect(self: ServerPlayer) {.impl: "serverplayer_disconnect".} =
  self.removeAllRiders(false, false)
  Player_deleteContainerManager(self)
  if self.isSleeping():
    self.stopSleepInBed(true, false)

proc setPlayerInput(self: ServerPlayer, moveX: float32, moveZ: float32, jumping: bool, sneaking: bool) {.impl: "serverplayer_setPlayerInput".} =
  if self.ride != nil:
    if -1.0'f32 <= moveX and not (moveX > 1.0'f32):
      self.xxa = moveX
    if -1.0'f32 <= moveZ and not (moveZ > 1.0'f32):
      self.yya = moveZ
    self.jumping = jumping
    self.setSneaking(sneaking)

proc changeDimension(self: ServerPlayer, dimension: DimensionId) {.impl: "serverplayer_changeDimension".} =
  let current = self.getDimensionId()
  var request: ref ChangeDimensionRequest
  new(request)
  request.state = 0
  request.serverData = nil
  request.fromDimension = current
  request.toDimension = dimension
  request.position = Vec3.ZERO
  request.usePortal = true
  request.respawn = false
  if int32(dimension) == 1 or int32(current) == 1:
    self.portalCooldown = 300
    let portal = self.getRegion().getBlockAndData(self.portalBlockPos)
    self.portalEntranceAxis = cast[int32](PortalBlock.getAxis(int32(portal.data)))
    self.portalBlockPos = BlockPos.MAX
  self.getLevel().requestPlayerChangeDimension(self, request)

proc changeDimensionWithCredits(self: ServerPlayer, dimension: DimensionId) {.impl: "serverplayer_changeDimensionWithCredits".} =
  if not self.getLevel().isPlayerSuspended(self):
    self.sendTo(ShowCreditsPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), state: 0))
    self.getLevel().suspendPlayer(self)

proc setPlayerGameType(self: ServerPlayer, gameType: GameType) {.impl: "serverplayer_setPlayerGameType".} =
  if int32(self.gameType) != int32(gameType):
    self.sendTo(SetPlayerGameTypePacket(unk4: 2, unk8: 1, gameType: int32(gameType)))
  Player_setPlayerGameType(self, gameType)

proc sendMobEffectPackets(self: ServerPlayer) {.impl: "serverplayer_sendMobEffectPackets".} =
  let count = self.effects.len
  var i = 0
  while i < count:
    if self.effects[i] != MobEffectInstance.NO_EFFECT:
      self.addEffect(self.effects[i])
    inc i

proc getViewDistanceDeterminismBufferRadius(self: ServerPlayer): int32 {.impl: "serverplayer_getViewDistanceDeterminismBufferRadius".} =
  5

proc setClientChunkRadius(self: ServerPlayer, radius: uint32) {.impl: "serverplayer_setClientChunkRadius".} =
  var clamped = 5'u32
  if 5'u32 < radius:
    clamped = radius
  if uint32(self.unk1228) < radius:
    clamped = uint32(self.unk1228)
  self.unk1250 = int32(clamped)
  self.setChunkRadius(clamped + 5)
  self.clientViewSource.setRadius(self.unk1250 shl 4)
  self.sendTo(ChunkRadiusUpdatedPacket(unk4: 2, unk8: 1, radius: self.unk1250))

proc sendQueuedChunk(self: ServerPlayer, chunk: ServerPlayerQueuedChunk): bool {.impl: "serverplayer_sendQueuedChunk".} =
  if int32(chunk.dimension) != int32(self.getDimensionId()):
    return false
  let dimension = self.getLevel().getDimension(chunk.dimension)
  if dimension == nil:
    return false
  let levelChunk = dimension.getChunkSource().getExistingChunk(chunk.pos)
  if levelChunk == nil:
    return false
  if int32(levelChunk.getState()) != 8:
    return false
  let packet = FullChunkDataPacket(unk4: 2, unk8: 1, pos: levelChunk.getPosition(), data: "")
  let stream = newBinaryStream(packet.data, false)
  let output = BinaryDataOutput(stream: stream)
  stream.writeByte(uint8(levelChunk.subChunkCount and 0xff))
  var i = 0'u32
  let count = levelChunk.subChunkCount and 0x3fffffff'u32
  while i < count:
    levelChunk.subChunks[i][].serialize(output)
    levelChunk.subChunks[i][].legacySerializeLighting(output)
    inc i
  levelChunk.serialize2DMaps(output)
  levelChunk.serializeBorderBlocks(output)
  levelChunk.serializeBlockExtraData(output)
  levelChunk.serializeBlockEntities(output)
  self.sendTo(packet)
  inc self.unk1088
  true

proc scanForNewEntities(self: ServerPlayer) {.impl: "serverplayer_scanForNewEntities".} =
  let center = initChunkPos(self.getPos())
  let dimension = self.getDimensionId()
  let level = self.getLevel()
  let source = self.getRegion().getChunkSource()
  var nearby = move(nearbyBuffer)
  defer: nearbyBuffer = move(nearby)
  nearby.prepare(level.activePlayers.len)
  for i in countdown(level.activePlayers.high, 0):
    let player {.cursor.} = level.activePlayers[i].get()
    if player != self and player.getDimensionId() == dimension:
      let pos = initChunkPos(player.getPos())
      nearby.prepend(i, pos.x -% center.x, pos.z -% center.z)

  for offset in Level.tickingChunksOffset:
    let pos = ChunkPos(x: offset.x +% center.x, z: offset.z +% center.z)
    let chunk = source.getAvailableChunk(pos)
    if chunk != nil:
      let entities = addr chunk.getEntities()
      for entity in entities[]:
        self.trackedEntities[entity.getUniqueID()] = unowned(entity)
    for i in nearby.indices(offset.x, offset.z):
      let player {.cursor.} = level.activePlayers[i].get()
      self.trackedEntities[player.getUniqueID()] = unowned(Entity(player))

proc removeNearbyEntities(self: ServerPlayer) {.impl: "serverplayer_removeNearbyEntities".} =
  self.sendRemoveKnownEntities()

proc sendEffect(self: ServerPlayer, event: uint8, effectId: int32, duration: int32, amplifier: int32, visible: bool) =
  self.packetSender.send(MobEffectPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(), duration: duration,
                                         eventId: event, effectId: effectId, amplifier: amplifier,
                                         showParticles: visible))

proc onEffectAdded(self: ServerPlayer, effect: var MobEffectInstance) {.impl: "serverplayer_onEffectAdded".} =
  Mob_onEffectAdded(self, effect)
  let id = effect.getId()
  let duration = effect.getDuration()
  let amplifier = effect.getAmplifier()
  self.sendEffect(1, int32(id), duration, amplifier, effect.isEffectVisible())

proc onEffectUpdated(self: ServerPlayer, effect: MobEffectInstance) {.impl: "serverplayer_onEffectUpdated".} =
  Mob_onEffectUpdated(self, effect)
  let id = effect.getId()
  let duration = effect.getDuration()
  let amplifier = effect.getAmplifier()
  self.sendEffect(2, int32(id), duration, amplifier, effect.isEffectVisible())

proc onEffectRemoved(self: ServerPlayer, effect: var MobEffectInstance) {.impl: "serverplayer_onEffectRemoved".} =
  Mob_onEffectRemoved(self, effect)
  self.sendEffect(3, int32(effect.getId()), 0, 0, false)

proc isPositionRelevant(self: ServerPlayer, dimension: DimensionId, pos: BlockPos): bool {.impl: "serverplayer_isPositionRelevant".} =
  if self.getDimensionId() == dimension:
    self.getRegion().getChunkAt(pos) != nil
  else:
    false

proc isEntityRelevant(self: ServerPlayer, entity: Entity): bool {.impl: "serverplayer_isEntityRelevant".} =
  if entity.getUniqueID().id == self.getUniqueID().id:
    return true
  entity.getUniqueID() in self.knownEntities

proc getControllingPlayer(self: ServerPlayer): EntityUniqueID {.impl: "serverplayer_getControllingPlayer".} =
  self.getUniqueID()

proc destroyRegion(self: ServerPlayer) {.impl: "serverplayer_destroyRegion".} =
  self.sendRemoveKnownEntities()
  let view = self.clientViewSource
  self.clientViewSource = nil
  if view != nil:
    view.destruct()
  Player_destroyRegion(self)

proc onSuspension(self: ServerPlayer) {.impl: "serverplayer_onSuspension".} =
  self.sendRemoveKnownEntities()

proc isTeacher(self: ServerPlayer): bool {.impl: "serverplayer_isTeacher".} =
  self.teacher

proc setTeacher(self: ServerPlayer) {.impl: "serverplayer_setTeacher".} =
  self.teacher = true

proc getInventoryMenu(self: ServerPlayer): InventoryMenu {.impl: "serverplayer_getInventoryMenu".} =
  self.inventoryMenu
