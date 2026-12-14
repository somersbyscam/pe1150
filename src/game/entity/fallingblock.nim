from gamemath import ceil
import api
import entitydatautil

proc variantOf(fullBlock: FullBlock): int32 =
  int32(fullBlock.id.value) or (int32(fullBlock.data) shl 8)

proc construct(self: FallingBlock, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "fallingblock_construct".} =
  construct(Entity(self), definitions, identifier)
  self.creative = true
  self.state = 0
  self.unkcf4 = false
  self.hurtEntities = false
  self.fallDamageMax = 40
  self.fallDamageAmount = 2.0
  self.unkf4 = 0x25
  self.enableAutoSendPosRot(true)
  self.time = 0
  self.unk1d8 = true
  self.setCollidableMob(true)

proc construct(self: FallingBlock, region: BlockSource, pos: Vec3, fullBlock: FullBlock, creative: bool) {.impl: "fallingblock_constructV2".} =
  construct(Entity(self), region, "fallingBlock")
  self.creative = creative
  self.state = 0
  self.unkcf4 = false
  self.hurtEntities = false
  self.fallDamageMax = 40
  self.fallDamageAmount = 2.0
  self.enableAutoSendPosRot(true)
  self.unkf4 = 0x25
  self.time = 0
  self.unk1d8 = true
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32
  self.velocity = Vec3()
  self.setPos(pos)
  self.posPrev = pos
  self.posOld = pos
  let blk = Block.mBlocks[fullBlock.id.value]
  if blk != nil and blk.hasProperty(BlockProperty(0x1000)):
    self.hurtEntities = HeavyBlock(blk).falling()
  self.setVariant(variantOf(fullBlock))

proc init(self: FallingBlock) {.impl: "fallingblock_init".} =
  self.unkf4 = 0x25
  self.time = 0
  self.unk1d8 = true
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32
  self.velocity = Vec3()

proc isHeavyBlock(self: FallingBlock, fullBlock: FullBlock): Block {.impl: "fallingblock_isHeavyBlock".} =
  let blk = Block.mBlocks[fullBlock.id.value]
  if blk.hasProperty(BlockProperty(0x1000)):
    return blk
  nil

proc construct(self: FallingBlock, region: BlockSource) {.impl: "fallingblock_constructV3".} =
  construct(self, region, Vec3(), FullBlock(), false)

proc reloadHardcoded(self: FallingBlock, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "fallingblock_reloadHardcoded".} =
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32
  self.velocity = Vec3()
  self.setPos(self.pos)

proc reloadHardcodedClient(self: FallingBlock, a0: EntityInitializationMethod, a1: VariantParameterList) {.impl: "fallingblock_reloadHardcodedClient".} =
  self.setSize(0.98'f32, 0.98'f32)
  self.heightOffset = self.height * 0.5'f32

proc isPickable(self: FallingBlock): bool {.impl: "fallingblock_isPickable".} =
  not self.isRemoved()

proc isPushableByPiston(self: FallingBlock): bool {.impl: "fallingblock_isPushableByPiston".} =
  false

proc waitRemoval(self: FallingBlock) {.impl: "fallingblock_waitRemoval".} =
  self.state = 1
  self.velocity = Vec3()
  self.unkcec = 0

proc normalTick(self: FallingBlock) {.impl: "fallingblock_normalTick".} =
  if self.state == 1:
    let waited = self.unkcec
    self.unkcec = waited +% 1
    if waited >= 2:
      self.remove()
    return
  if self.state != 0:
    return
  self.posOld = self.pos
  self.time = self.time +% 1
  self.velocity.y = self.velocity.y + -0.03999999910593033'f32
  self.move(self.velocity)
  let drag = 0.9800000190734863'f32
  self.velocity.x = self.velocity.x * drag
  self.velocity.y = self.velocity.y * drag
  self.velocity.z = drag * self.velocity.z
  if self.getLevel().isClientSide():
    return
  if self.isRemoved():
    return
  var blockPos = initBlockPos(self.pos)
  let region = self.getRegion()
  let blk = Block.mBlocks[self.entityData.getInt(2) and 0xff]
  if blk != nil and self.unkd4:
    var shape: AABB
    shape = blk.getVisualShape(uint8((self.entityData.getInt(2) shr 8) and 0xff), shape, false)
    shape.move(self.pos)
    let boxes = region.fetchAABBs(shape, true)[]
    var inside = false
    for box in boxes:
      if box.intersects(shape):
        inside = true
        break
    if not inside:
      self.unkd4 = false
  let grown = self.aabb.grow(Vec3(x: 0'f32, y: 1'f32, z: 0'f32))
  let others = self.getRegion().getEntities(EntityType(0xb36), grown, nil)
  if blk != nil and blk.shouldStopFalling(self) and others[].len == 0:
    let slow = 0.699999988079071'f32
    self.velocity.x = self.velocity.x * slow
    self.velocity.z = slow * self.velocity.z
    self.velocity.y = self.velocity.y * -0.5'f32
    blockPos = initBlockPos(self.getPos())
    if self.unkcf4:
      self.remove()
      return
    let v = self.entityData.getInt(2)
    let fullBlock = FullBlock(id: BlockID(value: uint8(v and 0xff)), data: uint8((v shr 8) and 0xff))
    let below = region.getBlockAndData(BlockPos(x: blockPos.x, y: blockPos.y - 1, z: blockPos.z))
    let at = region.getBlockAndData(blockPos)
    var mayLand = true
    if fullBlock.getBlock().unk61:
      mayLand = not below.getBlock().breaksFallingBlocks(int32(below.data))
    let landing = Block.mBlocks[fullBlock.id.value]
    let heavy = if landing.hasProperty(BlockProperty(0x1000)): landing else: nil
    if not mayLand:
      self.breakBlock()
      return
    if blk.tryToPlace(region, blockPos, fullBlock.data):
      if heavy != nil:
        cast[HeavyBlock](heavy).onLand(region, blockPos)
    else:
      if heavy == nil or not at.getBlock().hasProperty(BlockProperty(0x40000000)):
        self.breakBlock()
        return
      discard region.setBlockAndData(blockPos, fullBlock, 3, nil)
      cast[HeavyBlock](heavy).onLand(region, blockPos)
    self.state = 1
    self.velocity = Vec3.ZERO
    self.unkcec = 0
    return
  if self.time < 0x65:
    return
  if 0'f32 > self.pos.y:
    self.remove()

proc getBlock(self: FallingBlock): FullBlock {.impl: "fallingblock_getBlock".} =
  let v = self.entityData.getInt(2)
  FullBlock(id: BlockID(value: uint8(v and 0xff)), data: uint8((v shr 8) and 0xff))

proc breakBlock(self: FallingBlock) {.impl: "fallingblock_breakBlock".} =
  let v = self.entityData.getInt(2)
  let region = self.getRegion()
  if (v and 0xff) != 0:
    if region.getLevel2().getGameRules().getBool("doentitydrops"):
      discard self.spawnAtLocation(FullBlock(id: BlockID(value: uint8(v and 0xff)), data: uint8((v shr 8) and 0xff)), 1)
  region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), self.getPos(), v and 0xff, nil)
  self.remove()

proc setBlock(self: FallingBlock, fullBlock: FullBlock, a1: bool) {.impl: "fallingblock_setBlock".} =
  self.setVariant(variantOf(fullBlock))
  let blk = Block.mBlocks[fullBlock.id.value]
  if blk != nil and blk.hasProperty(BlockProperty(0x1000)):
    self.hurtEntities = HeavyBlock(blk).falling()
  self.creative = a1

proc addAdditionalSaveData(self: FallingBlock, a0: CompoundTag) {.impl: "fallingblock_addAdditionalSaveData".} =
  let v = self.entityData.getInt(2)
  a0.putByte("Tile", uint8(v and 0xff))
  a0.putByte("Data", uint8((v shr 8) and 0xff))
  a0.putByte("Time", uint8(self.time and 0xff))

proc readAdditionalSaveData(self: FallingBlock, a0: CompoundTag) {.impl: "fallingblock_readAdditionalSaveData".} =
  let tile = a0.getByte("Tile")
  let data = a0.getByte("Data")
  self.entityData.setInt(2, int32(tile) or (int32(data) shl 8))
  self.time = int32(a0.getByte("Time"))

proc causeFallDamage(self: FallingBlock, distance: float32) {.impl: "fallingblock_causeFallDamage".} =
  let region = self.getRegion()
  let hits = region.getEntities2(EntityType(0x100), self.aabb, false)
  let v = self.entityData.getInt(2)
  let dist = ftoi(ceil(distance + -1.0'f32))
  let hurt = self.hurtEntities
  let anvil = Block.mAnvil.blockId.value
  var dmg = ftoi(float32(dist) * self.fallDamageAmount)
  if float32(dist) * self.fallDamageAmount < float32(dmg):
    dmg = dmg -% 1
  if self.fallDamageMax < dmg:
    dmg = self.fallDamageMax
  let source = newEntityDamageSource(EntityDamageCause(if uint8(v and 0xff) != anvil: 0x13 else: 0x11))
  var damaging = 0 < dist and hurt
  if hits[].len != 0:
    if not damaging:
      for e in hits[]:
        if not self.level.isClientSide() and e.breaksFallingBlocks():
          self.breakBlock()
      return
    for e in hits[]:
      if not self.level.isClientSide() and e.breaksFallingBlocks():
        self.breakBlock()
      discard e.hurt(source, dmg, true, false)
    damaging = true
  if damaging and uint8(v and 0xff) == anvil:
    let u = self.getLevel().getRandom().genrand_int32()
    if not (float64(unitFloat(u)) >= float64(dist) * 0.05 + 0.05000000074505806):
      let wear = ((cast[uint32](v) shr 10) and 0x3f'u32) + 1
      if wear < 3:
        self.entityData.setInt(2, int32((cast[uint32](v) and 0x3ff'u32) or ((wear and 0x3f'u32) shl 10)))
      else:
        self.unkcf4 = true

proc hurtImpl(self: FallingBlock, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "fallingblock_hurtImpl".} =
  if self.state == 0:
    if int32(source.getCause()) == 0x14:
      if self.isAlive():
        let v = self.entityData.getInt(2)
        Block.mBlocks[v and 0xff].spawnResources(self.getRegion(), initBlockPos(self.pos), (v shr 8) and 0xff, 1.0'f32, 0)
        self.remove()
  true

proc destruct(self: FallingBlock) {.impl: "fallingblock_destruct".} =
  Entity_destruct(self)

proc getShadowHeightOffs(self: FallingBlock): float32 {.impl: "fallingblock_getShadowHeightOffs".} =
  0

proc getShadowRadius(self: FallingBlock): float32 {.impl: "fallingblock_getShadowRadius".} =
  0

proc getEntityTypeId(self: FallingBlock): int32 {.impl: "fallingblock_getEntityTypeId".} =
  0x42
