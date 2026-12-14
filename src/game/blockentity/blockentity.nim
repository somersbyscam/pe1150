import gamemath
import api

proc setId(T: typedesc[BlockEntity], `type`: BlockEntityType, id: string) {.impl: "blockentity_setId".} =
  if BlockEntity.idClassMap.contains(id):
    return
  BlockEntity.idClassMap[id] = `type`
  if not BlockEntity.classIdMap.contains(`type`):
    BlockEntity.classIdMap[`type`] = id

proc initBlockEntities(T: typedesc[BlockEntity]) {.impl: "blockentity_initBlockEntities".} =
  BlockEntity.setId(betFurnace, "Furnace")
  BlockEntity.setId(betChest, "Chest")
  BlockEntity.setId(betNetherReactor, "NetherReactor")
  BlockEntity.setId(betSign, "Sign")
  BlockEntity.setId(betMobSpawner, "MobSpawner")
  BlockEntity.setId(betEnchantTable, "EnchantTable")
  BlockEntity.setId(betSkull, "Skull")
  BlockEntity.setId(betFlowerPot, "FlowerPot")
  BlockEntity.setId(betBrewingStand, "BrewingStand")
  BlockEntity.setId(betDaylightDetector, "DaylightDetector")
  BlockEntity.setId(betMusic, "Music")
  BlockEntity.setId(betComparator, "Comparator")
  BlockEntity.setId(betDispenser, "Dispenser")
  BlockEntity.setId(betDropper, "Dropper")
  BlockEntity.setId(betHopper, "Hopper")
  BlockEntity.setId(betCauldron, "Cauldron")
  BlockEntity.setId(betItemFrame, "ItemFrame")
  BlockEntity.setId(betPistonArm, "PistonArm")
  BlockEntity.setId(betBeacon, "Beacon")
  BlockEntity.setId(betMovingBlock, "MovingBlock")
  BlockEntity.setId(betEndPortal, "EndPortal")
  BlockEntity.setId(betEnderChest, "EnderChest")
  BlockEntity.setId(betEndGateway, "EndGateway")
  BlockEntity.setId(betStructureBlock, "StructureBlock")
  BlockEntity.setId(betChalkboard, "ChalkboardBlock")
  BlockEntity.setId(betShulkerBox, "ShulkerBox")
  BlockEntity.setId(betCommandBlock, "CommandBlock")
  BlockEntity.setId(betBed, "Bed")

proc construct(self: BlockEntity, `type`: BlockEntityType, pos: BlockPos, id: string) {.impl: "blockentity_construct".} =
  self.tickCount = 0
  self.blk = nil
  self.destroyTimer = 0
  self.destroyDirX = 0
  self.destroyDirY = 0
  self.destroyDirZ = 0
  self.destroyProgress = 0
  self.position = pos
  self.data = -1
  self.`type` = `type`
  self.clientSideOnly = false
  self.movable = true
  self.saveCustomName = false
  self.rendererId = BlockEntityRendererId(0)
  self.customName = ""
  self.unk60 = false
  self.changed = true
  self.bb = initAABB(initVec3(pos), initVec3(BlockPos(x: pos.x +% 1, y: pos.y +% 1, z: pos.z +% 1)))
  BlockEntity.runningIdImpl = BlockEntity.runningIdImpl +% 1
  self.runningId = BlockEntity.runningIdImpl
  self.resetAABB()

proc resetAABB(self: BlockEntity) {.impl: "blockentity_resetAABB".} =
  let lo = initVec3(self.position)

  self.bb.set(lo, Vec3(x: 1.0'f32 + lo.x, y: 1.0'f32 + lo.y, z: 1.0'f32 + lo.z))

proc destruct(self: BlockEntity) {.impl: "blockentity_destruct".} =
  discard

proc load(self: BlockEntity, tag: CompoundTag) {.impl: "blockentity_load".} =
  if tag.contains("isMovable"):
    self.movable = tag.getBoolean("isMovable")
  if tag.contains("CustomName"):
    self.customName = tag.getString("CustomName")

proc save(self: BlockEntity, tag: CompoundTag): bool {.impl: "blockentity_save".} =
  if not BlockEntity.classIdMap.contains(self.`type`):
    return false
  tag.putString("id", BlockEntity.classIdMap.getOrDefault(self.`type`))
  tag.putInt("x", self.position.x)
  tag.putInt("y", self.position.y)
  tag.putInt("z", self.position.z)
  tag.putBoolean("isMovable", self.movable)
  if self.customName.len != 0:
    tag.putString("CustomName", self.customName)
  true

proc saveItemInstanceData(self: BlockEntity, tag: CompoundTag): bool {.impl: "blockentity_saveItemInstanceData".} =
  result = self.save(tag)
  discard tag.safeRemove("x")
  discard tag.safeRemove("y")
  discard tag.safeRemove("z")

proc saveBlockData(self: BlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "blockentity_saveBlockData".} =
  discard

proc loadBlockData(self: BlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "blockentity_loadBlockData".} =
  discard

proc tick(self: BlockEntity, region: BlockSource) {.impl: "blockentity_tick".} =
  self.tickCount = self.tickCount +% 1
  if self.blk == nil:
    self.blk = Block.mBlocks[region.getBlockID(self.position).value]
  if self.changed:
    region.fireBlockEntityChanged(self)
    self.onChanged(region)
    self.changed = false

proc isFinished(self: BlockEntity): bool {.impl: "blockentity_isFinished".} =
  false

proc loadStatic(T: typedesc[BlockEntity], tag: CompoundTag): BlockEntity {.impl: "blockentity_loadStatic".} =
  let id = tag.getString("id")
  if not BlockEntity.idClassMap.contains(id):
    return nil
  let pos = BlockPos(x: tag.getInt("x"), y: tag.getInt("y"), z: tag.getInt("z"))
  result = BlockEntityFactory.createBlockEntity(BlockEntity.idClassMap.getOrDefault(id), pos, BlockID(value: 0))
  if result != nil:
    result.load(tag)

proc setChanged(self: BlockEntity) {.impl: "blockentity_setChanged".} =
  self.changed = true

proc onChanged(self: BlockEntity, region: BlockSource) {.impl: "blockentity_onChanged".} =
  discard

proc setMovable(self: BlockEntity, movable: bool) {.impl: "blockentity_setMovable".} =
  self.movable = movable

proc isMovable(self: BlockEntity): bool {.impl: "blockentity_isMovable".} =
  self.movable

proc setCustomNameSaved(self: BlockEntity, saved: bool) {.impl: "blockentity_setCustomNameSaved".} =
  self.saveCustomName = saved

proc isCustomNameSaved(self: BlockEntity): bool {.impl: "blockentity_isCustomNameSaved".} =
  self.saveCustomName

proc distanceToSqr(self: BlockEntity, pos: Vec3): float32 {.impl: "blockentity_distanceToSqr".} =
  let half = initBlockPos(Vec3(x: 0.5'f32, y: 0.5'f32, z: 0.5'f32))
  let c = initVec3(BlockPos(x: half.x +% self.position.x, y: half.y +% self.position.y, z: half.z +% self.position.z))
  (c.z - pos.z) * (c.z - pos.z) + (c.x - pos.x) * (c.x - pos.x) + (c.y - pos.y) * (c.y - pos.y)

proc getUpdatePacket(self: BlockEntity, region: BlockSource): Packet {.impl: "blockentity_getUpdatePacket".} =
  nil

proc onPlace(self: BlockEntity, region: BlockSource) {.impl: "blockentity_onPlace".} =
  discard

proc onUpdatePacket(self: BlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "blockentity_onUpdatePacket".} =
  discard

proc onMove(self: BlockEntity) {.impl: "blockentity_onMove".} =
  discard

proc onRemoved(self: BlockEntity, region: BlockSource) {.impl: "blockentity_onRemoved".} =
  discard

proc triggerEvent(self: BlockEntity, b0: int32, b1: int32) {.impl: "blockentity_triggerEvent".} =
  discard

proc clearCache(self: BlockEntity) {.impl: "blockentity_clearCache".} =
  self.blk = nil
  self.data = -1

proc isType(self: BlockEntity, `type`: BlockEntityType): bool {.impl: "blockentity_isType".} =
  self.`type` == `type`

proc isType(T: typedesc[BlockEntity], entity: BlockEntity, `type`: BlockEntityType): bool {.impl: "blockentity_isTypeV2".} =
  entity.`type` == `type`

proc isInWorld(self: BlockEntity): bool {.impl: "blockentity_isInWorld".} =
  if self.position.x == BlockPos.MIN.x and self.position.y == BlockPos.MIN.y:
    return self.position.z != BlockPos.MIN.z
  true

proc onNeighborChanged(self: BlockEntity, region: BlockSource, pos: BlockPos) {.impl: "blockentity_onNeighborChanged".} =
  discard

proc getShadowRadius(self: BlockEntity, region: BlockSource): float32 {.impl: "blockentity_getShadowRadius".} =
  0

proc hasAlphaLayer(self: BlockEntity): bool {.impl: "blockentity_hasAlphaLayer".} =
  false

proc stopDestroy(self: BlockEntity) {.impl: "blockentity_stopDestroy".} =
  self.destroyProgress = 0
  self.destroyTimer = 0

proc getCrackEntity(self: BlockEntity, region: BlockSource, pos: BlockPos): BlockEntity {.impl: "blockentity_getCrackEntity".} =
  self

proc getAABB(self: BlockEntity): AABB {.impl: "blockentity_getAABB".} =
  self.bb

proc setBB(self: BlockEntity, bb: AABB) {.impl: "blockentity_setBB".} =
  self.bb = bb

proc getPosition(self: BlockEntity): BlockPos {.impl: "blockentity_getPosition".} =
  self.position

proc getData(self: BlockEntity): int32 {.impl: "blockentity_getData".} =
  self.data

proc setData(self: BlockEntity, data: int32) {.impl: "blockentity_setData".} =
  self.data = data

proc moveTo(self: BlockEntity, pos: BlockPos) {.impl: "blockentity_moveTo".} =
  self.position = pos

proc getType(self: BlockEntity): BlockEntityType {.impl: "blockentity_getType".} =
  self.`type`

proc getRunningId(self: BlockEntity): int32 {.impl: "blockentity_getRunningId".} =
  self.runningId

proc setRunningId(self: BlockEntity, id: int32) {.impl: "blockentity_setRunningId".} =
  self.runningId = id

proc isClientSideOnly(self: BlockEntity): bool {.impl: "blockentity_isClientSideOnly".} =
  self.clientSideOnly

proc setClientSideOnly(self: BlockEntity, clientSideOnly: bool) {.impl: "blockentity_setClientSideOnly".} =
  self.clientSideOnly = clientSideOnly

proc getRendererId(self: BlockEntity): BlockEntityRendererId {.impl: "blockentity_getRendererId".} =
  self.rendererId

proc setRendererId(self: BlockEntity, id: BlockEntityRendererId) {.impl: "blockentity_setRendererId".} =
  self.rendererId = id

proc canRenderCustomName(self: BlockEntity): bool {.impl: "blockentity_canRenderCustomName".} =
  self.unk60

proc getDebugText(self: BlockEntity, text: var seq[string]) {.impl: "blockentity_getDebugText".} =
  if self.blk == nil:
    text.add "No valid block"
  else:
    self.blk.getDebugText(text)
    text.add ""
  text.add "Type: " & BlockEntity.classIdMap.getOrDefault(self.`type`)
  text.add "Position: " & self.position.toString()
  text.add "Data: " & $self.data

proc getCustomName(self: BlockEntity): string {.impl: "blockentity_getCustomName".} =
  self.customName

proc getName(self: BlockEntity): string {.impl: "blockentity_getName".} =
  ""

proc getDisplayName(self: BlockEntity): string {.impl: "blockentity_getDisplayName".} =
  if self.getCustomName().len != 0:
    return self.getCustomName()
  self.getName()

proc setCustomName(self: BlockEntity, name: string) {.impl: "blockentity_setCustomName".} =
  self.customName = name

proc getBlock(self: BlockEntity): Block {.impl: "blockentity_getBlock".} =
  self.blk

proc destructionWobble(self: BlockEntity, x: var float32, y: var float32, z: var float32) {.impl: "blockentity_destructionWobble".} =
  if not (0.0'f32 >= self.destroyProgress):
    self.destroyTimer = self.destroyTimer + 0.016666668'f32
    if 0.2'f32 < self.destroyTimer:
      let s = self.destroyProgress * 0.05'f32 + 0.01'f32
      let dx = self.destroyDirX * s
      let dy = self.destroyDirY * s
      let dz = s * self.destroyDirZ
      let r1: float32 = Math.random()

      let k = 6.2831855'f32 * 0.15'f32
      let a = (r1 + -0.5'f32) * k
      let c1 = cos(a)
      let s1 = sin(a)
      let ny = s1 * dz + c1 * dy
      let t = dz * c1 - dy * s1
      let r2: float32 = Math.random()
      let b = (-0.5'f32 + r2) * k
      let c2 = cos(b)
      let s2 = sin(b)
      x = s2 * t + c2 * dx + x
      y = ny + y
      z = (t * c2 - dx * s2) + z
      self.destroyTimer = 0
