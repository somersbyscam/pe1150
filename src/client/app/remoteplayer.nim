import api

proc construct(self: RemotePlayer, localPlayer: LocalPlayer, packetSender: PacketSender, gameType: GameType, networkIdentifier: NetworkIdentifier, mceUUID: MceUUID) {.impl: "remoteplayer_construct".} =
  let self {.cursor.} = self
  construct(Player(self), localPlayer.getLevel(), packetSender, gameType, networkIdentifier, newClientSkinInfoData(), mceUUID, nil, nil)
  self.unk1214 = 0
  self.localPlayer = localPlayer
  self.wasUsingItem = false
  self.ticked = false
  let region = newBlockSource(localPlayer.getLevel(), localPlayer.getDimension(), localPlayer.chunkSource, true, false)
  let oldRegion = self.ownedRegion
  self.ownedRegion = region
  if oldRegion != nil:
    oldRegion.destruct()
  self.setRegion(self.ownedRegion)
  self.unk109c = true
  let source = localPlayer.getSupplies()
  let count = localPlayer.getSupplies().getFixedInventorySlotCount()
  self.getSupplies().setContainerSize(count, ContainerID(0x7b))
  var slot: int32 = 0
  while slot < count:
    self.getSupplies().setItem(slot, source.getItem(slot, ContainerID(0x7b)), ContainerID(0x7b))
    inc slot
  self.regionListener.onRegionDestroyed = proc () {.closure, raises: [].} =
    self.onRegionDestroyed()
  self.localPlayer.addRegionListener(addr self.regionListener)
  self.getSupplies().setContainerSize(1, ContainerID(0x7b))

proc destruct(self: RemotePlayer) {.impl: "remoteplayer_destruct".} =
  if self.localPlayer != nil:
    self.localPlayer.removeRegionListener(addr self.regionListener)
  self.unk1214 = 0
  Player_destruct(self)

proc prepareRegion(self: RemotePlayer, chunkSource: ChunkSource) {.impl: "remoteplayer_prepareRegion".} =
  discard

proc destroyRegion(self: RemotePlayer) {.impl: "remoteplayer_destroyRegion".} =
  let oldRegion = self.ownedRegion
  self.ownedRegion = nil
  if oldRegion != nil:
    oldRegion.destruct()
  self.resetRegion()

proc suspendRegion(self: RemotePlayer) {.impl: "remoteplayer_suspendRegion".} =
  discard

proc normalTick(self: RemotePlayer) {.impl: "remoteplayer_normalTick".} =
  if self.unkf98 != 0:
    return
  Player_normalTick(self)
  if self.getHealth() > 0:
    self.deathTime = 0
  if not self.wasUsingItem:
    if self.getStatusFlag(EntityFlags(4)):
      self.wasUsingItem = true
      let selected = self.getSupplies().getSelectedItem()[]
      if selected.valid and selected.item != nil and not selected.isNull():
        self.startUsingItem(selected, selected.getMaxUseDuration())
  elif not self.getStatusFlag(EntityFlags(4)):
    self.stopUsingItem()
    self.wasUsingItem = false
  if not self.itemInUse.isNull():
    dec self.itemUseDuration

proc aiStep(self: RemotePlayer) {.impl: "remoteplayer_aiStep".} =
  self.updateAttackAnim()
  self.playMovementSound(self.onGround)
  Player_aiStep(self)

proc tickWorld(self: RemotePlayer, tick: Tick): int32 {.impl: "remoteplayer_tickWorld".} =
  if self.ownedRegion != nil:
    self.ticked = Entity(self).tick(self.ownedRegion)
  0

proc onMovePlayerPacketNormal(self: RemotePlayer, vec3: Vec3, vec2: Vec2) {.impl: "remoteplayer_onMovePlayerPacketNormal".} =
  if self.ticked:
    if self.getRegion().hasBlock(initBlockPos(vec3)):
      self.lerpTo(vec3, vec2, 3)
      return
  self.setPos(vec3)
  self.setRot(vec2)

proc onRegionDestroyed(self: RemotePlayer) {.impl: "remoteplayer_onRegionDestroyed".} =
  self.localPlayer = nil
  self.unk1214 = 0

  self.destroyRegion()
  self.remove()

proc setContainerData(self: RemotePlayer, iContainerManager: IContainerManager, a1: int32, a2: int32) {.impl: "remoteplayer_setContainerData".} =
  discard

proc slotChanged(self: RemotePlayer, iContainerManager: IContainerManager, a1: int32, itemInstance: ItemInstance, itemInstance2: ItemInstance, a4: bool) {.impl: "remoteplayer_slotChanged".} =
  discard

proc refreshContainer(self: RemotePlayer, iContainerManager: IContainerManager, a1: seq[ItemInstance]) {.impl: "remoteplayer_refreshContainer".} =
  discard

proc isTeacher(self: RemotePlayer): bool {.impl: "remoteplayer_isTeacher".} =
  false
