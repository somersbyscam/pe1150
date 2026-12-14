import api
import game/blockentity/blockentitycontainer

proc construct(self: PistonBlockEntity, pos: BlockPos, sticky: bool) {.impl: "pistonblockentity_construct".} =
  construct(BlockEntity(self), betPistonArm, pos, "Piston")
  self.unk71 = false
  self.lastProgress = 0
  self.progress = 0
  self.unk6c = false
  self.unk6d = false
  self.attachedBlocks = @[]
  self.breakBlocks = @[]
  self.rendererId = BlockEntityRendererId(6)
  self.lastState = 0
  self.state = 0
  self.newState = 0
  self.sticky = sticky

proc load(self: PistonBlockEntity, tag: CompoundTag) {.impl: "pistonblockentity_load".} =
  BlockEntity_load(self, tag)
  self.progress = tag.getFloat("Progress")
  self.lastProgress = tag.getFloat("LastProgress")
  self.state = cast[int8](tag.getByte("State"))
  self.newState = cast[int8](tag.getByte("NewState"))
  self.sticky = tag.getBoolean("Sticky")
  self.attachedBlocks.setLen(0)
  let attached = tag.getList("AttachedBlocks")
  if attached != nil:
    var i = 2'i32
    if 2 < attached.size():
      while true:
        self.attachedBlocks.add(BlockPos(x: attached.getInt(i - 2), y: attached.getInt(i - 1), z: attached.getInt(i)))
        i += 3
        if not (i < attached.size()):
          break
  self.breakBlocks.setLen(0)
  let broken = tag.getList("BreakBlocks")
  if broken != nil:
    var i = 2'i32
    if 2 < broken.size():
      while true:
        self.breakBlocks.add(BlockPos(x: broken.getInt(i - 2), y: broken.getInt(i - 1), z: broken.getInt(i)))
        i += 3
        if not (i < broken.size()):
          break
  if self.newState == 0:
    self.unk71 = true

proc save(self: PistonBlockEntity, tag: CompoundTag): bool {.impl: "pistonblockentity_save".} =
  if not BlockEntity_save(self, tag):
    return false
  tag.putFloat("Progress", self.progress)
  tag.putFloat("LastProgress", self.lastProgress)
  tag.putByte("State", cast[uint8](self.state))
  tag.putByte("NewState", cast[uint8](self.newState))
  tag.putBoolean("Sticky", self.sticky)
  let attached = newListTag()
  for pos in self.attachedBlocks:
    attached.add(newIntTag("", pos.x))
    attached.add(newIntTag("", pos.y))
    attached.add(newIntTag("", pos.z))
  tag.put("AttachedBlocks", attached)
  let broken = newListTag()
  for pos in self.breakBlocks:
    broken.add(newIntTag("", pos.x))
    broken.add(newIntTag("", pos.y))
    broken.add(newIntTag("", pos.z))
  tag.put("BreakBlocks", broken)
  true

proc getUpdatePacket(self: PistonBlockEntity, region: BlockSource): Packet {.impl: "pistonblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc onUpdatePacket(self: PistonBlockEntity, tag: CompoundTag, region: BlockSource) {.impl: "pistonblockentity_onUpdatePacket".} =
  let before = self.progress
  self.load(tag)
  if zfNe(self.progress, before):
    self.moveCollidedEntities(region)

proc moveCollidedEntities(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_moveCollidedEntities".} =
  let off = armOffset(pistonFacing(region, self.getPosition()))
  let count = self.attachedBlocks.len
  var i = 0
  while i < count:
    var pos = self.attachedBlocks[i]
    let ns = self.newState
    if (cast[uint8](ns) - 1'u8) < 2'u8:
      pos = BlockPos(x: pos.x +% off.x, y: pos.y +% off.y, z: pos.z +% off.z)
    elif ns == 0 or ns == 3:
      pos = BlockPos(x: pos.x -% off.x, y: pos.y -% off.y, z: pos.z -% off.z)
    let be = region.getBlockEntity(pos)
    if be != nil and be.getType() == betMovingBlock:
      MovingBlockEntity(be).moveCollidedEntities(self, region)
    inc i
  var box = initAABB(Vec3.ZERO, Vec3.ONE)
  var base: Vec3
  construct(base, self.getPosition())
  var dir: Vec3
  construct(dir, off)
  let p = self.progress
  box.move(Vec3(x: dir.x * p + base.x, y: dir.y * p + base.y, z: p * dir.z + base.z))
  let entities = region.getEntities(nil, box)[]
  for entity in entities:
    if entity.isPushableByPiston():
      var axis: Vec3
      construct(axis, off)
      let push = box.axisInside(entity.aabb, axis)
      if entity.isControlledByLocalInstance():
        let saved = self.progress
        self.progress = self.lastProgress
        entity.move(push)
        self.progress = saved
    else:
      let source = newEntityDamageSource(EntityDamageCause(0x14))
      discard entity.hurt(source, 0, true, false)

proc broadcastUpdate(self: PistonBlockEntity, region: BlockSource) =
  let dimension = region.getDimension()
  let packet = self.getUpdatePacket(region)
  packet.unk8 = 1
  dimension.sendBroadcast(packet, nil)

proc tick(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_tick".} =
  if self.unk71:
    let own = self.getPosition()
    let off = armOffset(pistonFacing(region, self.getPosition()))
    let armPos = BlockPos(x: off.x +% own.x, y: off.y +% own.y, z: off.z +% own.z)
    if region.hasBlock(armPos):
      let blk = region.getBlock(armPos)
      if blk.blockId.value == Block.mPistonArm.blockId.value:
        var second = BlockPos(x: 0, y: 0, z: 0)
        discard blk.getSecondPart(region, armPos, second)
        let pos = self.getPosition()
        if second.x == pos.x and second.y == pos.y and second.z == pos.z and self.state == 0:
          discard region.setBlock(armPos, Block.mAir.blockId, 3)
      self.unk71 = false
    return
  self.lastProgress = self.progress
  var cur = self.state
  if self.newState == 1 and cur != 1:
    if region.getDimension2().getCircuitSystem()[].getStrength(self.getPosition()) == 0:
      self.newState = self.state
      self.setMovable(true)
    cur = self.state
  if self.lastState != cur:
    if cur == 3:
      var at: Vec3
      let level = region.getLevel2()
      construct(at, self.getPosition())
      level.broadcastSoundEvent(region, LevelSoundEvent(0x4a), at, -1, EntityType(1), false, false)
    elif cur == 1:
      var at: Vec3
      let level = region.getLevel2()
      construct(at, self.getPosition())
      level.broadcastSoundEvent(region, LevelSoundEvent(0x4b), at, -1, EntityType(1), false, false)
  self.lastState = self.state
  if region.getLevel2().isClientSide():
    return
  if region.getDimension2().isRedstoneTick():
    let strength = region.getDimension2().getCircuitSystem()[].getStrength(self.getPosition())
    cur = self.state
    if strength < 1:
      if cur == 2 and self.newState == 2:
        self.newState = 3
    elif cur == 0 and self.newState == 0:
      self.newState = 1
  else:
    cur = self.state
  if self.newState != cur:
    if not region.getDimension2().isRedstoneTick():
      cur = self.state
    else:
      case self.newState
      of 0:
        self.setMovable(true)
        if self.sticky and self.attachedBlocks.len != 0:
          self.spawnBlocks(region)
        let own = self.getPosition()
        let off = armOffset(pistonFacing(region, self.getPosition()))
        region.updateNeighborsAt(BlockPos(x: off.x +% own.x, y: off.y +% own.y, z: off.z +% own.z))
        self.state = self.newState
        self.broadcastUpdate(region)
      of 1:
        let fb = region.getBlockAndData(self.getPosition())
        if fb.getBlock().blockId.value == Block.mPiston.blockId.value or
            fb.getBlock().blockId.value == Block.mStickyPiston.blockId.value:
          self.setMovable(false)
          if not self.checkAttachedBlocks(region):
            self.setMovable(true)
            self.attachedBlocks.setLen(0)
            return
          self.spawnMovingBlocks(region)
          let own = self.getPosition()
          let off = armOffset(int32(int8(blockStateValue(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), fb.data))))
          discard region.setBlockAndData(BlockPos(x: off.x +% own.x, y: off.y +% own.y, z: off.z +% own.z),
            FullBlock(id: Block.mPistonArm.blockId, data: fb.data), 0x10003, nil)
      of 2:
        self.spawnBlocks(region)
        self.state = self.newState
        self.broadcastUpdate(region)
      of 3:
        let fb = region.getBlockAndData(self.getPosition())
        if fb.getBlock().blockId.value == Block.mPiston.blockId.value or
            fb.getBlock().blockId.value == Block.mStickyPiston.blockId.value:
          self.state = self.newState
          let own = self.getPosition()
          let off = armOffset(int32(int8(blockStateValue(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), fb.data))))
          discard region.setBlock(BlockPos(x: off.x +% own.x, y: off.y +% own.y, z: off.z +% own.z), Block.mAir.blockId, 0x10003)
          if self.sticky:
            if self.checkAttachedBlocks(region):
              self.spawnMovingBlocks(region)
            else:
              self.attachedBlocks.setLen(0)
      else:
        discard
      cur = self.newState
      self.state = cur
  if cur == 3:
    if 0'f32 >= self.progress:
      self.progress = 0
      self.newState = 0
    else:
      self.progress = self.progress + -0.5'f32
      if self.sticky:
        self.moveCollidedEntities(region)
    self.broadcastUpdate(region)
  elif cur == 1:
    if 1'f32 > self.progress:
      self.progress = self.progress + 0.5'f32
      self.moveCollidedEntities(region)
    else:
      self.progress = 1
      self.newState = 2
    self.broadcastUpdate(region)
  else:
    return
  if not (1'f32 >= self.progress):
    self.progress = 1
  elif not (self.progress >= 0'f32):
    self.progress = 0

proc getFacingDir(self: PistonBlockEntity, region: BlockSource): BlockPos {.impl: "pistonblockentity_getFacingDir".} =
  armOffset(pistonFacing(region, self.getPosition()))

proc handleRedstoneSignal(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_handleRedstoneSignal".} =
  if region.getDimension2().getCircuitSystem()[].getStrength(self.getPosition()) < 1:
    if self.state == 2 and self.newState == 2:
      self.newState = 3
  elif self.state == 0 and self.newState == 0:
    self.newState = 1

proc checkAttachedBlocks(self: PistonBlockEntity, region: BlockSource): bool {.impl: "pistonblockentity_checkAttachedBlocks".} =
  let base = self.getPosition()
  var face = pistonFacing(region, base)
  let off = armOffset(face)
  var pos = BlockPos(x: base.x +% off.x, y: base.y +% off.y, z: base.z +% off.z)
  var dir = face
  if self.newState == 3:
    if not self.sticky:
      return true
    pos = BlockPos(x: pos.x +% off.x, y: pos.y +% off.y, z: pos.z +% off.z)
    dir = int32(Facing.OPPOSITE_FACING[face])
  self.attachedBlocks.setLen(0)
  self.breakBlocks.setLen(0)
  if not self.attachedBlockWalker(region, pos, int8(face), int8(dir)):
    return false
  self.attachedBlocks.len < 13

proc spawnMovingBlocks(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_spawnMovingBlocks".} =
  let off = armOffset(pistonFacing(region, self.getPosition()))
  self.sortAttachedBlocks(region)
  let breakCount = self.breakBlocks.len
  var b = 0
  while b < breakCount:
    let pos = self.breakBlocks[b]
    let fb = region.getBlockAndData(pos)
    let blk = Block.mBlocks[fb.id.value]
    var second = BlockPos(x: 0, y: 0, z: 0)
    let hasSecond = blk.getSecondPart(region, pos, second)
    blk.spawnResources(region, pos, int32(fb.data), 1'f32, 0)
    discard region.removeBlock(pos)
    if hasSecond:
      discard region.removeBlock(second)
    inc b
  let count = self.attachedBlocks.len
  var i = 0
  while i < count:
    let pos = self.attachedBlocks[i]
    let be = region.getBlockEntity(pos)
    if be != nil:
      be.onMove()
      self.checkInceptionAchievement(be, region, off)
    var fb = region.getBlockAndData(pos)
    let blk = region.getBlock(pos)
    if self.newState == 1:
      blk.onMove(region, pos, BlockPos(x: off.x +% pos.x, y: off.y +% pos.y, z: off.z +% pos.z))
    else:
      blk.onMove(region, pos, BlockPos(x: pos.x -% off.x, y: pos.y -% off.y, z: pos.z -% off.z))
    var removed = region.removeBlockEntity(pos)
    var target = BlockPos(x: 0, y: 0, z: 0)
    var behind = BlockPos(x: 0, y: 0, z: 0)
    if self.newState == 1:
      target = BlockPos(x: pos.x +% off.x, y: pos.y +% off.y, z: pos.z +% off.z)
      behind = BlockPos(x: pos.x -% off.x, y: pos.y -% off.y, z: pos.z -% off.z)
    elif self.newState == 3:
      target = BlockPos(x: pos.x -% off.x, y: pos.y -% off.y, z: pos.z -% off.z)
      behind = BlockPos(x: pos.x +% off.x, y: pos.y +% off.y, z: pos.z +% off.z)
    else:
      return
    discard region.setBlock(target, Block.mMovingBlock.blockId, 0x10003)
    let placed = region.getBlockEntity(target)
    if placed != nil:
      let moving = MovingBlockEntity(placed)
      moving.registerPiston(region, self.getPosition())
      moving.setBlock(fb)
      if removed != nil:
        moving.setBlockEntity(removed)
        removed = nil
      Entity.checkEntityOnewayCollision(region, target)
      let dimension = region.getDimension2()
      let packet = placed.getUpdatePacket(region)
      packet.unk8 = 1
      dimension.sendBroadcast(packet, nil)
      if self.newState == 1:
        self.clearBlockInfront(region, pos, behind)
    discard region.setBlock(pos, Block.mAir.blockId, 0x10003)
    inc i

proc isSticky(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isSticky".} =
  self.sticky

proc spawnBlocks(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_spawnBlocks".} =
  let off = armOffset(pistonFacing(region, self.getPosition()))
  self.sortAttachedBlocks(region)
  var i = 0
  while i < self.attachedBlocks.len:
    var target = self.attachedBlocks[i]
    if self.newState == 2:
      target = BlockPos(x: target.x +% off.x, y: target.y +% off.y, z: target.z +% off.z)
    elif self.newState == 0:
      target = BlockPos(x: target.x -% off.x, y: target.y -% off.y, z: target.z -% off.z)
    let found = region.getBlockEntity(target)
    if found == nil:
      if (cast[uint8](self.lastState) or 2'u8) != 3:
        return
    else:
      let moving = MovingBlockEntity(found)
      let fullBlock = moving.getBlock()
      let moved = moving.aquireBlockEntity()
      discard region.setBlockAndData(target, fullBlock, 3, nil, moved)
    inc i
  self.attachedBlocks.setLen(0)

proc tryExpand(self: PistonBlockEntity) {.impl: "pistonblockentity_tryExpand".} =
  if self.state == 0 and self.newState == 0:
    self.newState = 1

proc tryRetract(self: PistonBlockEntity) {.impl: "pistonblockentity_tryRetract".} =
  if self.state == 2 and self.newState == 2:
    self.newState = 3

proc isMoving(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isMoving".} =
  self.state == 1 or self.state == 3

proc isExpanded(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isExpanded".} =
  self.state == 2 and self.newState == 2

proc isExpanding(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isExpanding".} =
  self.state == 1

proc isRetracted(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isRetracted".} =
  self.state == 0 and self.newState == 0

proc isRetracting(self: PistonBlockEntity): bool {.impl: "pistonblockentity_isRetracting".} =
  self.state == 3

proc getProgress(self: PistonBlockEntity, alpha: float32): float32 {.impl: "pistonblockentity_getProgress".} =
  (self.progress - self.lastProgress) * minss(1'f32, alpha) + self.lastProgress

proc moveEntityLastProgress(self: PistonBlockEntity, entity: Entity, delta: Vec3) {.impl: "pistonblockentity_moveEntityLastProgress".} =
  let saved = self.progress
  self.progress = self.lastProgress
  entity.move(delta)
  self.progress = saved

proc attachedBlockWalker(self: PistonBlockEntity, region: BlockSource, pos: BlockPos, face: int8, dir: int8): bool {.impl: "pistonblockentity_attachedBlockWalker".} =
  if self.hasBlockAttached(pos):
    return true
  let own = self.getPosition()
  let data = region.getData(own)
  if not region.hasBlock(pos):
    return false
  let blk = region.getBlock(pos)
  if self.newState == 3 and self.sticky:
    if blk.hasProperty(BlockProperty(0x1000000)):
      let off = armOffset(int32(int8(blockStateValue(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data))))
      let isArm = pos.x == off.x +% own.x and pos.y == own.y +% off.y and pos.z == off.z +% own.z
      return face != dir or isArm
    if not blk.hasBlockEntity():
      if blk.hasProperty(BlockProperty(0x2000000)):
        return true
    else:
      if not region.getBlockEntity(pos).isMovable():
        return face != dir
  if blk.isType(Block.mAir):
    return true
  if blk.hasProperty(BlockProperty(0x40000)):
    return self.handleSlimeConnections(region, pos, face, dir)
  if blk.hasProperty(BlockProperty(0x2000000)):
    if blockStateValue(Block.mPiston.getBlockState(BlockStateBlockStates(0xf)), data) == int32(cast[uint8](face)):
      self.breakBlocks.add(pos)
      return true
    let other = region.getBlock(pos)
    var support = pos
    if not other.isAttachedTo(region, pos, support):
      return true
    let off = armOffset(int32(Facing.OPPOSITE_FACING[face]))
    if support.x != off.x +% pos.x or support.y != off.y +% pos.y or support.z != off.z +% pos.z:
      return true
    self.breakBlocks.add(pos)
    return true
  if blk.hasProperty(BlockProperty(0x1000000)):
    return face != dir
  if blk.hasProperty(BlockProperty(0x4000000)):
    let be = region.getBlockEntity(pos)
    if be != nil:
      if not be.isMovable():
        return face != dir
  if not self.hasBlockAttached(pos):
    self.attachedBlocks.add(pos)
    var second = BlockPos(x: 0, y: 0, z: 0)
    if not blk.detachesOnPistonMove(region, pos):
      if blk.getSecondPart(region, pos, second):
        if not self.attachedBlockWalker(region, second, face, dir):
          return false
    let off = armOffset(int32(dir))
    let next = BlockPos(x: off.x +% pos.x, y: off.y +% pos.y, z: off.z +% pos.z)
    if next.y < 0 or int32(region.maxHeight) <= next.y:
      return false
    if not self.attachedBlockWalker(region, next, dir, dir):
      return false
  self.attachedBlocks.len < 13

proc hasBlockAttached(self: PistonBlockEntity, pos: BlockPos): bool {.impl: "pistonblockentity_hasBlockAttached".} =
  for attached in self.attachedBlocks:
    if attached.x == pos.x and attached.y == pos.y and attached.z == pos.z:
      return true
  false

proc handleSlimeConnections(self: PistonBlockEntity, region: BlockSource, pos: BlockPos, face: int8, dir: int8): bool {.impl: "pistonblockentity_handleSlimeConnections".} =
  if not self.hasBlockAttached(pos):
    self.attachedBlocks.add(pos)
  for side in Facing.ALL_EXCEPT[Facing.OPPOSITE_FACING[face]]:
    let off = armOffset(int32(side))
    let next = BlockPos(x: off.x +% pos.x, y: off.y +% pos.y, z: off.z +% pos.z)
    if not self.attachedBlockWalker(region, next, side, dir):
      return false
  true

proc sortAttachedBlocks(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_sortAttachedBlocks".} =
  let offset = armOffset(pistonFacing(region, self.getPosition()))
  if self.attachedBlocks.len != 0:
    sortAttachedBlocksBy(self.attachedBlocks, offset, self.newState)
proc clearBlockInfront(self: PistonBlockEntity, region: BlockSource, pos: BlockPos, dir: BlockPos) {.impl: "pistonblockentity_clearBlockInfront".} =
  let blk = region.getBlock(dir)
  var airId = Block.mAir.blockId
  if blk.blockId.value != airId.value:
    for attached in self.attachedBlocks:
      if attached.x == dir.x and attached.y == dir.y and attached.z == dir.z:
        return
      let own = self.getPosition()
      if own.x == dir.x and own.y == dir.y and own.z == dir.z:
        return
    airId = Block.mAir.blockId
  else:
    airId = blk.blockId
  discard region.setBlock(pos, airId, 3)

proc checkInceptionAchievement(self: PistonBlockEntity, entity: BlockEntity, region: BlockSource, pos: BlockPos) {.impl: "pistonblockentity_checkInceptionAchievement".} =
  if entity.isType(betPistonArm):
    let other = PistonBlockEntity(entity)
    let zero = BlockPos.ZERO
    if other.sticky:
      other.unk6c = false
      if not self.sticky:
        let off = armOffset(pistonFacing(region, other.getPosition()))
        if pos.x +% off.x == zero.x and pos.y +% off.y == zero.y and pos.z +% off.z == zero.z and self.state == 0:
          other.unk6c = true
    elif self.sticky:
      let off = armOffset(pistonFacing(region, other.getPosition()))
      if pos.x +% off.x == zero.x and pos.y +% off.y == zero.y and pos.z +% off.z == zero.z and self.state == 3 and self.unk6c and not other.unk6d:
        other.unk6d = true
        MinecraftEventing.fireEventAwardAchievement(region.getLevel2().getPrimaryLocalPlayer(), MinecraftEventingAchievementIds(0x3a))

proc getLastProgress(self: PistonBlockEntity): float32 {.impl: "pistonblockentity_getLastProgress".} =
  self.lastProgress

proc onRemoved(self: PistonBlockEntity, region: BlockSource) {.impl: "pistonblockentity_onRemoved".} =
  var next = 0'i8
  if self.newState != 0:
    next = if self.newState != 3: 2'i8 else: 0'i8
  self.newState = next
  self.spawnBlocks(region)
  BlockEntity_onRemoved(self, region)

proc destruct(self: PistonBlockEntity) {.impl: "pistonblockentity_destruct".} =
  self.breakBlocks = @[]
  self.attachedBlocks = @[]
  BlockEntity_destruct(self)
