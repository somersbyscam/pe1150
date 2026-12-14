import gamemath
import api
import game/blockentity/blockentitycontainer

proc isPistonBlock(blk: Block): bool =
  blk.blockId.value == Block.mPiston.blockId.value or blk.blockId.value == Block.mStickyPiston.blockId.value

proc hasPistonPos(self: MovingBlockEntity): bool =
  self.pistonPos.x != 0 or self.pistonPos.y != -1 or self.pistonPos.z != 0

proc construct(self: MovingBlockEntity, pos: BlockPos) {.impl: "movingblockentity_construct".} =
  construct(BlockEntity(self), betMovingBlock, pos, "MovingBlock")
  self.movingBlock = FullBlock(id: BlockID(value: 0), data: 0)
  self.pistonPos = BlockPos(x: 0, y: -1, z: 0)
  self.blockEntity = nil
  self.rendererId = BlockEntityRendererId(8)

proc destruct(self: MovingBlockEntity) {.impl: "movingblockentity_destruct".} =
  self.blockEntity = nil
  BlockEntity_destruct(self)

proc load(self: MovingBlockEntity, tag: CompoundTag) {.impl: "movingblockentity_load".} =
  BlockEntity_load(self, tag)
  self.movingBlock.id = BlockID(value: tag.getByte("movingBlockId"))
  self.movingBlock.data = tag.getByte("movingBlockData")
  self.pistonPos.x = tag.getInt("pistonPosX")
  self.pistonPos.y = tag.getInt("pistonPosY")
  self.pistonPos.z = tag.getInt("pistonPosZ")
  if tag.contains("movingEntity", tagCompound):
    self.blockEntity = BlockEntity.loadStatic(tag.getCompound("movingEntity"))

proc save(self: MovingBlockEntity, tag: CompoundTag): bool {.impl: "movingblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putByte("movingBlockId", self.movingBlock.id.value)
  tag.putByte("movingBlockData", self.movingBlock.data)
  tag.putInt("pistonPosX", self.pistonPos.x)
  tag.putInt("pistonPosY", self.pistonPos.y)
  tag.putInt("pistonPosZ", self.pistonPos.z)
  if self.blockEntity != nil:
    let moved = newCompoundTag()
    discard self.blockEntity.save(moved)
    tag.putCompound("movingEntity", moved)
  true

proc getUpdatePacket(self: MovingBlockEntity, region: BlockSource): Packet {.impl: "movingblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: MovingBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "movingblockentity_onUpdatePacket".} =
  self.load(tag)

proc getDrawPos(self: MovingBlockEntity, region: BlockSource, alpha: float32): Vec3 {.impl: "movingblockentity_getDrawPos".} =
  if self.hasPistonPos():
    if isPistonBlock(region.getBlock(self.pistonPos)):
      let piston = PistonBlockEntity(region.getBlockEntity(self.pistonPos))
      let dir = initVec3(piston.getFacingDir(region))
      var base: Vec3
      if not piston.isRetracting():
        base = Vec3(x: -dir.x, y: -dir.y, z: -dir.z)
      else:
        base = Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32)
      let progress = piston.getProgress(alpha)
      return Vec3(x: dir.x * progress + base.x, y: dir.y * progress + base.y, z: progress * dir.z + base.z)
  Vec3(x: 0.0'f32, y: 0.0'f32, z: 0.0'f32)

proc validPistonPos(self: MovingBlockEntity, region: BlockSource): bool {.impl: "movingblockentity_validPistonPos".} =
  if not self.hasPistonPos():
    return false
  isPistonBlock(region.getBlock(self.pistonPos))

proc setBlock(self: MovingBlockEntity, fullBlock: var FullBlock) {.impl: "movingblockentity_setBlock".} =
  self.movingBlock = fullBlock

proc getBlock(self: MovingBlockEntity): var FullBlock {.impl: "movingblockentity_getBlock".} =
  self.movingBlock

proc setBlockEntity(self: MovingBlockEntity, entity: BlockEntity) {.impl: "movingblockentity_setBlockEntity".} =
  self.blockEntity = entity

proc aquireBlockEntity(self: MovingBlockEntity): BlockEntity {.impl: "movingblockentity_aquireBlockEntity".} =
  result = self.blockEntity
  self.blockEntity = nil

proc getBlockEntity(self: MovingBlockEntity): BlockEntity {.impl: "movingblockentity_getBlockEntity".} =
  self.blockEntity

proc registerPiston(self: MovingBlockEntity, region: BlockSource, pos: BlockPos) {.impl: "movingblockentity_registerPiston".} =
  if isPistonBlock(region.getBlock(pos)):
    self.pistonPos = pos

proc moveCollidedEntities(self: MovingBlockEntity, piston: PistonBlockEntity, region: BlockSource) {.impl: "movingblockentity_moveCollidedEntities".} =
  if piston.isRetracted() or piston.isExpanded():
    return
  var dir: Vec3
  construct(dir, piston.getFacingDir(region))
  if piston.isRetracting():
    dir = Vec3(x: -dir.x, y: -dir.y, z: -dir.z)
  var buffer: AABB
  let shape = Block.mBlocks[self.movingBlock.id.value].getVisualShape(self.movingBlock.data, buffer, false)
  var startBox = shape
  var endBox = shape
  var base: Vec3
  construct(base, self.position)
  let drawStart = self.getDrawPos(region, 0'f32)
  startBox.move(Vec3(x: drawStart.x + base.x, y: drawStart.y + base.y, z: drawStart.z + base.z))
  construct(base, self.position)
  let drawEnd = self.getDrawPos(region, 1'f32)
  endBox.move(Vec3(x: drawEnd.x + base.x, y: drawEnd.y + base.y, z: drawEnd.z + base.z))
  var carried: seq[EntityUniqueID]
  if zfEq(dir.y, 0'f32):
    var top = startBox
    top.min.y = top.max.y
    top.max.y = top.max.y + 0.05'f32
    let riders = region.getEntities(nil, top)[]
    let half = Vec3(x: dir.x * 0.5'f32, y: dir.y * 0.5'f32, z: 0.5'f32 * dir.z)
    for entity in riders:
      let x = entity.getPos().x
      let y = top.getCenter().y
      let z = entity.getPos().z
      if top.contains(Vec3(x: x, y: y, z: z)) and entity.isControlledByLocalInstance():
        piston.moveEntityLastProgress(entity, half)
        carried.add(entity.getUniqueID())
  let entities = region.getEntities(nil, endBox)[]
  for entity in entities:
    let push = endBox.axisInside(entity.aabb, dir)
    if Block.mBlocks[self.movingBlock.id.value].hasProperty(BlockProperty(0x40000)):
      let len = sqrt((push.z * push.z + push.x * push.x) + push.y * push.y)
      if len >= 9.999999747378752e-05'f32:
        let inv = 1'f32 / len
        entity.velocity = Vec3(x: push.x * inv, y: push.y * inv, z: push.z * inv)
      else:
        entity.velocity = Vec3.ZERO
    if entity.isControlledByLocalInstance():
      let id = entity.getUniqueID()
      var found = false
      for c in carried:
        if c.id == id.id:
          found = true
          break
      if not found:
        piston.moveEntityLastProgress(entity, push)

proc tick(self: MovingBlockEntity, region: BlockSource) {.impl: "movingblockentity_tick".} =
  BlockEntity_tick(self, region)
  if self.hasPistonPos():
    if isPistonBlock(region.getBlock(self.pistonPos)):
      return
  let at = self.getPosition()
  let moved = self.aquireBlockEntity()
  discard region.setBlockAndData(at, self.movingBlock, 3, nil, moved)
