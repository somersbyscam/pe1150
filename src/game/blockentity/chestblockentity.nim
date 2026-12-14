import api

proc construct(self: ChestBlockEntity, `type`: BlockEntityType, id: string, rendererId: BlockEntityRendererId, pos: BlockPos, trapped: bool) {.impl: "chestblockentity_construct".} =
  construct(BlockEntity(self), `type`, pos, id)
  let owned = BlockEntityFillingContainer(owner: self)
  construct(FillingContainer(owned), nil, 27, 0, ctContainer)
  self.container = owned
  self.speed = 0.1
  self.isGlobalChest = false
  self.unkcd = true
  self.unkd0 = 0.5
  self.openness = 0
  self.oldOpenness = 0
  self.isOpen = false
  self.tickInterval = 0
  self.pairFlags = (self.pairFlags and 0xf0) or 1
  self.pairX = 0
  self.pairZ = 0
  self.largeChestPaired = nil
  self.pairedChestPosition = BlockPos.ZERO
  self.unk100 = trapped
  self.openedBy = initHashSetStd[EntityUniqueID](10)
  self.rendererId = rendererId
  self.setCustomNameSaved(true)

proc destruct(self: ChestBlockEntity) {.impl: "chestblockentity_destruct".} =
  self.openedBy.clear()
  FillingContainer_destruct(self.container)
  BlockEntity_destruct(self)

proc createChestBlockEntity(T: typedesc[ChestBlockEntity], pos: BlockPos): ChestBlockEntity {.impl: "chestblockentity_createChestBlockEntity".} =
  newChestBlockEntity(betChest, "Chest", BlockEntityRendererId(1), pos, false)

proc createTrappedChestBlockEntity(T: typedesc[ChestBlockEntity], pos: BlockPos): ChestBlockEntity {.impl: "chestblockentity_createTrappedChestBlockEntity".} =
  newChestBlockEntity(betChest, "Chest", BlockEntityRendererId(1), pos, true)

proc getContainerSize(self: ChestBlockEntity): int32 {.impl: "chestblockentity_getContainerSize".} =
  if self.largeChestPaired != nil: 54 else: 27

proc isLargeChest(self: ChestBlockEntity): bool {.impl: "chestblockentity_isLargeChest".} =
  self.largeChestPaired != nil

proc getMaxStackSize(self: ChestBlockEntity): int32 {.impl: "chestblockentity_getMaxStackSize".} =
  64

proc getName(self: ChestBlockEntity): string {.impl: "chestblockentity_getName".} =
  if self.largeChestPaired != nil: "container.chestDouble" else: "container.chest"

proc getItem(self: ChestBlockEntity, slot: int32): var ItemInstance {.impl: "chestblockentity_getItem".} =
  let lead = (self.pairFlags and 1) != 0
  if slot < 27:
    return (if lead: self else: self.largeChestPaired).container.items[slot]
  (if lead: self.largeChestPaired else: self).container.items[slot - 27]

proc setItem(self: ChestBlockEntity, slot: int32, item: ItemInstance) {.impl: "chestblockentity_setItem".} =
  if slot >= 0 and slot < self.getContainerSize():
    var owner = self.largeChestPaired
    var first = self
    if (self.pairFlags and 1) == 0:
      owner = self
      first = self.largeChestPaired
    var idx = slot - 27
    if slot < 27:
      idx = slot
      owner = first
    let present = item.valid and item.item != nil and not item.isNull()
    let wasNull = owner.container.items[idx].isNull()
    var changed = not (wasNull xor present)
    if not wasNull and not changed and present:
      changed = item != owner.container.items[idx]
    discard owner.container.items[idx].assign(item)
    if changed:
      self.pairFlags = self.pairFlags or 2
      self.setChanged()
      self.setContainerChanged(slot)

proc loadItems(self: ChestBlockEntity, tag: CompoundTag) {.impl: "chestblockentity_loadItems".} =
  if tag.contains("Items"):
    let list = tag.getList("Items")
    if list != nil:
      var i = 0'i32
      while i < list.size():
        let entry = list.get(i)
        if entry.getId() == tagCompound:
          let slot = CompoundTag(entry).getByte("Slot")
          if slot < 0x1b:
            self.container.items[slot].load(CompoundTag(entry))
        inc i

proc load(self: ChestBlockEntity, tag: CompoundTag) {.impl: "chestblockentity_load".} =
  BlockEntity_load(self, tag)
  let hasPair = tag.contains("pairx")
  self.pairFlags = (self.pairFlags and 0xf7) or (if hasPair: 8'u8 else: 0'u8)
  if hasPair:
    self.pairX = tag.getInt("pairx")
    self.pairZ = tag.getInt("pairz")
  self.loadItems(tag)

proc saveItems(self: ChestBlockEntity, tag: CompoundTag): bool {.impl: "chestblockentity_saveItems".} =
  let list = newListTag()
  for i in 0 ..< 27:
    if not self.container.items[i].isNull():
      let entry = self.container.items[i].save()
      entry.putByte("Slot", uint8(i))
      list.add(entry)
  tag.put("Items", list)
  true

proc save(self: ChestBlockEntity, tag: CompoundTag): bool {.impl: "chestblockentity_save".} =
  result = self.saveClientSideState(tag)
  if result:
    discard self.saveItems(tag)

proc saveClientSideState(self: ChestBlockEntity, tag: CompoundTag): bool {.impl: "chestblockentity_saveClientSideState".} =
  if not BlockEntity_save(self, tag):
    return false
  if self.largeChestPaired != nil and (self.pairFlags and 1) != 0:
    tag.putInt("pairx", self.pairedChestPosition.x)
    tag.putInt("pairz", self.pairedChestPosition.z)
  else:
    if (self.pairFlags and 8) == 0:
      return true
    tag.putInt("pairx", self.pairX)
    tag.putInt("pairz", self.pairZ)
  true

proc saveItemInstanceData(self: ChestBlockEntity, tag: CompoundTag): bool {.impl: "chestblockentity_saveItemInstanceData".} =
  if not BlockEntity_saveItemInstanceData(self, tag):
    return false
  discard tag.safeRemove("pairx")
  discard tag.safeRemove("pairz")
  true

proc clearCache(self: ChestBlockEntity) {.impl: "chestblockentity_clearCache".} =
  BlockEntity_clearCache(self)

proc tick(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_tick".} =
  if self.blk == nil:
    self.blk = Block.mBlocks[region.getBlockID(self.position).value]
  BlockEntity_tick(self, region)
  let level = region.getLevel2()
  if (self.pairFlags and 8) == 0:
    if self.largeChestPaired != nil:
      self.validatePairedChest(region)
  else:
    let other = region.getBlockEntity(self.pairX, self.position.y, self.pairZ)
    if other != nil:
      self.pairWith(ChestBlockEntity(other), true)
      ChestBlockEntity(other).pairWith(self, false)
      self.pairFlags = self.pairFlags and 0xf7
  var closing = false
  var current: float32
  if not self.isOpen:
    self.oldOpenness = self.openness
    current = self.openness
    closing = true
    if not (current > 0.0'f32):
      return
  else:
    let interval = self.tickInterval
    self.tickInterval = interval +% 1
    if interval > 0x4e and not level.isClientSide():
      region.blockEvent(self.position, 1, int32(self.isOpen))
      self.tickInterval = 0
    if not self.isOpen:
      current = self.openness
      self.oldOpenness = current
      closing = true
      if not (current > 0.0'f32):
        return
    elif zfNe(self.openness, 0.0'f32):
      current = self.openness
      self.oldOpenness = current
      if 1.0'f32 <= current:
        return
    else:
      self.playOpenSound(region)
      current = self.openness
      self.oldOpenness = current
      if self.isOpen:
        if 1.0'f32 <= current:
          return
      else:
        closing = true
        if not (current > 0.0'f32):
          return
  var step = self.speed
  if closing:
    step = -step
  var next = step + current
  next = minss(next, 1.0'f32)
  self.openness = next
  if 0.5'f32 <= current and not (next >= 0.5'f32):
    self.playCloseSound(region)
    next = self.openness
  if not (next >= 0.0'f32):
    self.openness = 0

proc pairWith(self: ChestBlockEntity, other: ChestBlockEntity, lead: bool) {.impl: "chestblockentity_pairWith".} =
  self.largeChestPaired = other
  self.pairedChestPosition = other.getPosition()
  self.pairFlags = (self.pairFlags and 0xfe) or (if lead: 1'u8 else: 0'u8)
  let flags = self.pairFlags
  self.pairFlags = (flags and 0xfb) or (if other.getPosition().x == self.position.x: 4'u8 else: 0'u8)
  if (flags and 1) != 0:
    self.bb = self.bb.merge(other.getAABB())
  self.pairFlags = self.pairFlags or 2
  self.setChanged()

proc validatePairedChest(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_validatePairedChest".} =
  if self.largeChestPaired == nil:
    return
  let be = region.getBlockEntity(self.pairedChestPosition.x, self.pairedChestPosition.y, self.pairedChestPosition.z)
  if be == nil or not be.isType(betChest):
    self.largeChestPaired = nil
    self.pairedChestPosition = BlockPos.ZERO
  else:
    let chest = ChestBlockEntity(be)
    if self.largeChestPaired == chest and chest.largeChestPaired != nil:
      return
    if self.canPairWith(be, region):
      self.pairWith(chest, (self.pairFlags and 1) != 0)
      chest.pairWith(self, (self.pairFlags and 1) == 0)
      return
    let old = self.largeChestPaired
    if old == nil:
      return
    old.largeChestPaired = nil
    old.pairedChestPosition = BlockPos.ZERO
    old.pairFlags = old.pairFlags or 1
    self.largeChestPaired = nil
    self.pairedChestPosition = BlockPos.ZERO
  self.pairFlags = self.pairFlags or 1
  self.resetAABB()
  self.pairFlags = self.pairFlags or 2
  self.setChanged()

proc tickOpenLid(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_tickOpenLid".} =
  let current = self.openness
  self.oldOpenness = current
  if not self.isOpen:
    if not (current > 0.0'f32):
      return
  elif 1.0'f32 <= current:
    return
  var step = self.speed
  if not self.isOpen:
    step = -step
  var next = step + current
  next = minss(next, 1.0'f32)
  self.openness = next
  if 0.5'f32 <= current and not (next >= 0.5'f32):
    self.playCloseSound(region)
    next = self.openness
  if not (next >= 0.0'f32):
    self.openness = 0

proc getCenter(self: ChestBlockEntity, x: var float32, y: var float32, z: var float32) {.impl: "chestblockentity_getCenter".} =
  y = float32(self.position.y)
  if self.largeChestPaired == nil:
    x = float32(self.position.x)
    z = float32(self.position.z)
  else:
    x = float32(self.position.x +% self.pairedChestPosition.x) * 0.5'f32
    z = float32(self.position.z +% self.pairedChestPosition.z) * 0.5'f32

proc triggerEvent(self: ChestBlockEntity, b0: int32, b1: int32) {.impl: "chestblockentity_triggerEvent".} =
  if b0 == 1:
    self.isOpen = b1 > 0

proc startOpen(self: ChestBlockEntity, player: Player) {.impl: "chestblockentity_startOpen".} =
  let uid = player.getUniqueID()
  if self.openedBy.contains(uid):
    return
  self.openedBy.incl(uid)
  self.isOpen = true
  if not self.clientSideOnly:
    let level = player.getLevel()
    if not level.isClientSide() and self.openedBy.len == 1:
      player.getRegion().blockEvent(self.position, 1, int32(self.isOpen))

proc getOpenCount(self: ChestBlockEntity): int32 {.impl: "chestblockentity_getOpenCount".} =
  self.openedBy.len.int32

proc forceCloseChest(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_forceCloseChest".} =
  var chest = self
  while true:
    chest.openedBy.clear()
    if (chest.pairFlags and 1) != 0:
      break
    chest = chest.largeChestPaired
  while chest.isOpen:
    chest.closeChest(region, nil)

proc closeChest(self: ChestBlockEntity, region: BlockSource, player: Player) {.impl: "chestblockentity_closeChest".} =
  var chest = self
  while (chest.pairFlags and 1) == 0:
    chest = chest.largeChestPaired
  if player != nil:
    chest.playerClosedContainer(player)
  if chest.blk != nil:
    if chest.blk.isType(Block.mTrappedChest):
      ChestBlock(chest.blk).updateSignalStrength(region, chest.position, int32(chest.openedBy.len))
  if not chest.clientSideOnly:
    let level = region.getLevel2()
    if not level.isClientSide():
      chest.isOpen = false
      region.blockEvent(chest.position, 1, 0)

proc playerClosedContainer(self: ChestBlockEntity, player: Player) {.impl: "chestblockentity_playerClosedContainer".} =
  discard self.openedBy.excl(player.getUniqueID())
  if self.openedBy.len == 0:
    self.isOpen = false

proc stopOpen(self: ChestBlockEntity, player: Player) {.impl: "chestblockentity_stopOpen".} =
  self.closeChest(player.getRegion(), player)

proc onRemoved(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_onRemoved".} =
  self.clearCache()
  BlockEntity_onRemoved(self, region)

proc onChanged(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_onChanged".} =
  if (self.pairFlags and 2) != 0:
    self.pairFlags = self.pairFlags and 0xfd
    if not region.getLevel2().isClientSide():
      discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)
      if self.largeChestPaired != nil:
        discard region.setBlockAndData(self.pairedChestPosition, region.getBlockAndData(self.pairedChestPosition), 0x13, nil)

proc getUpdatePacket(self: ChestBlockEntity, region: BlockSource): Packet {.impl: "chestblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.saveClientSideState(tag)
  BlockEntityDataPacket(unk4: 2, unk8: 1, pos: self.position, data: newCompoundTag(tag))

proc onUpdatePacket(self: ChestBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "chestblockentity_onUpdatePacket".} =
  self.load(tag)

proc tryToPairWith(self: ChestBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "chestblockentity_tryToPairWith".} =
  if self.largeChestPaired == nil:
    if not region.getLevel2().isClientSide():
      let be = region.getBlockEntity(pos)
      if self.canPairWith(be, region):
        self.pairWith(ChestBlockEntity(be), false)
        ChestBlockEntity(be).pairWith(self, true)

proc canPairWith(self: ChestBlockEntity, other: BlockEntity, region: BlockSource): bool {.impl: "chestblockentity_canPairWith".} =
  if other == nil:
    return false
  if not other.isType(betChest):
    return false
  if other.getPosition().y != self.position.y:
    return false
  if region.getBlockID(self.getPosition()).value != region.getBlockID(other.getPosition()).value:
    return false
  if ChestBlockEntity(other).largeChestPaired != nil:
    return false
  let selfData = region.getData(self.position)
  let otherData = region.getData(other.getPosition())
  if selfData != otherData:
    return false
  if other.getPosition().x == self.position.x:
    not ((selfData and 0xfe) == 2)
  else:
    not ((selfData and 0xfe) == 4)

proc getObstructionAABB(self: ChestBlockEntity): AABB {.impl: "chestblockentity_getObstructionAABB".} =
  let box = initAABB(Vec3(x: 0.0625'f32, y: 0.0'f32, z: 0.0625'f32), Vec3(x: 0.9375'f32, y: self.unkd0, z: 0.9375'f32))
  box.translated(initVec3(BlockPos(x: self.position.x, y: self.position.y +% 1, z: self.position.z)))

proc legacyDetectBlockObstruction(self: ChestBlockEntity, region: BlockSource): bool {.impl: "chestblockentity_legacyDetectBlockObstruction".} =
  let above = BlockPos(x: self.position.x, y: self.position.y +% 1, z: self.position.z)
  let blk = Block.mBlocks[region.getBlockID(above).value]
  if blk == nil:
    return false
  if not blk.getMaterial().isSolidBlocking():
    return false
  blk.isObstructingChests(region, above)

proc detectBlockObstruction(self: ChestBlockEntity, region: BlockSource): bool {.impl: "chestblockentity_detectBlockObstruction".} =
  region.fetchAABBs(self.getObstructionAABB(), true)[].len != 0

proc detectEntityObstruction(self: ChestBlockEntity, region: BlockSource): bool {.impl: "chestblockentity_detectEntityObstruction".} =
  region.getEntities(EntityType(0x100), self.getObstructionAABB(), nil)[].len != 0

proc onNeighborChanged(self: ChestBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "chestblockentity_onNeighborChanged".} =
  discard

proc getCrackEntity(self: ChestBlockEntity, region: BlockSource, pos: BlockPos): BlockEntity {.impl: "chestblockentity_getCrackEntity".} =
  if (self.pairFlags and 1) == 0:
    var second = BlockPos(x: 0, y: 0, z: 0)
    if Block.mChest.getSecondPart(region, pos, second):
      return region.getBlockEntity(second)
  self

proc isMainSubchest(self: ChestBlockEntity): bool {.impl: "chestblockentity_isMainSubchest".} =
  (self.pairFlags and 1) != 0

proc canOpen(self: ChestBlockEntity, region: BlockSource): bool {.impl: "chestblockentity_canOpen".} =
  let paired = self.largeChestPaired
  let ok = self.canOpenThis(region)
  result = paired == nil and ok
  if paired != nil and ok:
    result = self.largeChestPaired.canOpenThis(region)

proc unpair(self: ChestBlockEntity) {.impl: "chestblockentity_unpair".} =
  let other = self.largeChestPaired
  if other != nil:
    other.largeChestPaired = nil
    other.pairedChestPosition = BlockPos.ZERO
    other.pairFlags = other.pairFlags or 1
    self.largeChestPaired = nil
    self.pairedChestPosition = BlockPos.ZERO
    self.pairFlags = self.pairFlags or 1
    self.resetAABB()
    self.pairFlags = self.pairFlags or 2
    self.setChanged()

proc unpair2(self: ChestBlockEntity) {.impl: "chestblockentity_unpair2".} =
  self.largeChestPaired = nil
  self.pairedChestPosition = BlockPos.ZERO
  self.pairFlags = self.pairFlags or 1

proc isTrappedChest(self: ChestBlockEntity): bool {.impl: "chestblockentity_isTrappedChest".} =
  if self.blk == nil:
    self.unk100
  else:
    self.blk.isType(Block.mTrappedChest)

proc getPairedChestPosition(self: ChestBlockEntity): BlockPos {.impl: "chestblockentity_getPairedChestPosition".} =
  self.pairedChestPosition

proc getModelOffsetX(self: ChestBlockEntity): float32 {.impl: "chestblockentity_getModelOffsetX".} =
  if (self.pairFlags and 1) == 0:
    return 0.0'f32
  if (self.pairFlags and 4) == 0:
    if self.pairedChestPosition.x < self.position.x:
      return -0.5'f32
  elif self.pairedChestPosition.z < self.position.z:
    return -0.5'f32
  0.5'f32

proc openBy(self: ChestBlockEntity, player: Player) {.impl: "chestblockentity_openBy".} =
  let flags = self.pairFlags
  player.openContainer(self.position)
  let opened = player.hasOpenContainer()
  if (flags and 1) == 0:
    if opened:
      self.largeChestPaired.startOpen(player)
  elif opened:
    self.startOpen(player)

proc getOpenness(self: ChestBlockEntity): float32 {.impl: "chestblockentity_getOpenness".} =
  self.openness

proc setOpenness(self: ChestBlockEntity, openness: float32) {.impl: "chestblockentity_setOpenness".} =
  self.openness = openness

proc getOldOpenness(self: ChestBlockEntity): float32 {.impl: "chestblockentity_getOldOpenness".} =
  self.oldOpenness

proc setOldOpenness(self: ChestBlockEntity, openness: float32) {.impl: "chestblockentity_setOldOpenness".} =
  self.oldOpenness = openness

proc setContainerChanged(self: ChestBlockEntity, slot: int32) {.impl: "chestblockentity_setContainerChanged".} =
  if (self.pairFlags and 1) == 0:
    self.largeChestPaired.setContainerChanged(slot)
  else:
    Container_setContainerChanged(self.container, slot)
  self.setChanged()
  if self.largeChestPaired != nil:
    self.largeChestPaired.setChanged()

proc canPushInItem(self: ChestBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "chestblockentity_canPushInItem".} =
  true

proc canPullOutItem(self: ChestBlockEntity, region: BlockSource, slot: int32, face: int32, item: ItemInstance): bool {.impl: "chestblockentity_canPullOutItem".} =
  true

proc getDebugText(self: ChestBlockEntity, text: var seq[string]) {.impl: "chestblockentity_getDebugText".} =
  BlockEntity_getDebugText(self, text)
  text.add ""
  text.add "Pair lead: " & (if (self.pairFlags and 1) != 0: "true" else: "false")
  text.add "Large chest: " & (if self.largeChestPaired != nil: "true" else: "false")
  text.add "Container size: " & $self.getContainerSize()
  text.add "Actual size: " & $self.container.items.len
  text.add "Open count: " & $self.openedBy.len

proc onMove(self: ChestBlockEntity) {.impl: "chestblockentity_onMove".} =
  self.container.setContainerMoved()

proc addContentChangeListener(self: ChestBlockEntity, listener: ptr ContainerContentChangeListener) {.impl: "chestblockentity_addContentChangeListener".} =
  if (self.pairFlags and 1) == 0:
    self.largeChestPaired.addContentChangeListener(listener)
  Container_addContentChangeListener(self.container, listener)

proc removeContentChangeListener(self: ChestBlockEntity, listener: ptr ContainerContentChangeListener) {.impl: "chestblockentity_removeContentChangeListener".} =
  if (self.pairFlags and 1) == 0:
    self.largeChestPaired.removeContentChangeListener(listener)
  Container_removeContentChangeListener(self.container, listener)

proc canOpenThis(self: ChestBlockEntity, region: BlockSource): bool {.impl: "chestblockentity_canOpenThis".} =
  if not self.unkcd:
    if region.fetchAABBs(self.getObstructionAABB(), true)[].len != 0:
      return false
  else:
    let above = BlockPos(x: self.position.x, y: self.position.y +% 1, z: self.position.z)
    let blk = Block.mBlocks[region.getBlockID(above).value]
    if blk != nil:
      if blk.getMaterial().isSolidBlocking():
        if blk.isObstructingChests(region, above):
          return false
  region.getEntities(EntityType(0x100), self.getObstructionAABB(), nil)[].len == 0

proc onMove(self: ChestBlockEntity, region: BlockSource, fromPos: BlockPos, toPos: BlockPos) {.impl: "chestblockentity_onMoveV2".} =
  self.unpair()
  self.forceCloseChest(region)

proc onPlace(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_onPlace".} =
  BlockEntity_onPlace(self, region)
  let idx = uint32(region.getData(self.position)) - 2
  var face1 = 2'i8
  var face2 = 2'i8
  if idx < 4:
    let shift = idx * 8
    face1 = int8((0x2020505'u32 shr shift) and 0xff)
    face2 = int8((0x3030404'u32 shr shift) and 0xff)
  let first = self.position.neighbor(face1)
  if self.largeChestPaired == nil:
    if not region.getLevel2().isClientSide():
      let be = region.getBlockEntity(first)
      if self.canPairWith(be, region):
        self.pairWith(ChestBlockEntity(be), false)
        ChestBlockEntity(be).pairWith(self, true)
  let second = self.position.neighbor(face2)
  if self.largeChestPaired == nil:
    if not region.getLevel2().isClientSide():
      let be = region.getBlockEntity(second)
      if self.canPairWith(be, region):
        self.pairWith(ChestBlockEntity(be), false)
        ChestBlockEntity(be).pairWith(self, true)

proc getIsGlobalChest(self: ChestBlockEntity): bool {.impl: "chestblockentity_getIsGlobalChest".} =
  self.isGlobalChest

proc chestSoundPos(self: ChestBlockEntity): Vec3 =
  var x: float32
  var z: float32
  if self.largeChestPaired == nil:
    x = float32(self.position.x)
    z = float32(self.position.z)
  else:
    x = float32(self.position.x +% self.pairedChestPosition.x) * 0.5'f32
    z = float32(self.position.z +% self.pairedChestPosition.z) * 0.5'f32
  Vec3(x: x + 0.5'f32, y: float32(self.position.y) + 0.5'f32, z: z + 0.5'f32)

proc playOpenSound(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_playOpenSound".} =
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x3c), self.chestSoundPos(), -1, EntityType(1), false, false)

proc playCloseSound(self: ChestBlockEntity, region: BlockSource) {.impl: "chestblockentity_playCloseSound".} =
  region.getLevel2().broadcastSoundEvent(region, LevelSoundEvent(0x3d), self.chestSoundPos(), -1, EntityType(1), false, false)
