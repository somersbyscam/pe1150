import gamemath
import api
import game/blockentity/blockentitycontainer

proc construct(self: EndGatewayBlockEntity, pos: BlockPos) {.impl: "endgatewayblockentity_construct".} =
  construct(BlockEntity(self), betEndGateway, pos, "EndGateway")
  self.age = 0
  self.teleportCooldown = 0
  self.exitPortal = BlockPos.ZERO
  self.exactTeleport = false
  self.rendererId = BlockEntityRendererId(11)

proc hasAlphaLayer(self: EndGatewayBlockEntity): bool {.impl: "endgatewayblockentity_hasAlphaLayer".} =
  true

proc load(self: EndGatewayBlockEntity, tag: CompoundTag) {.impl: "endgatewayblockentity_load".} =
  BlockEntity_load(self, tag)
  self.age = tag.getInt("Age")
  let list = tag.getList("ExitPortal")
  self.exactTeleport = tag.getBoolean("ExactTeleport")
  self.exitPortal = BlockPos(x: list.getInt(0), y: list.getInt(1), z: list.getInt(2))

proc save(self: EndGatewayBlockEntity, tag: CompoundTag): bool {.impl: "endgatewayblockentity_save".} =
  discard BlockEntity_save(self, tag)
  tag.putInt("Age", self.age)
  tag.putBoolean("ExactTeleport", self.exactTeleport)
  let list = newListTag()
  list.add(newIntTag("", self.exitPortal.x))
  list.add(newIntTag("", self.exitPortal.y))
  list.add(newIntTag("", self.exitPortal.z))
  tag.put("ExitPortal", list)
  true

proc canTeleport(self: EndGatewayBlockEntity, entity: Entity, region: BlockSource): bool {.impl: "endgatewayblockentity_canTeleport".} =
  if int32(region.getDimensionId()) == 2 and not entity.isRiding():
    return not entity.isRide()
  false

proc tick(self: EndGatewayBlockEntity, region: BlockSource) {.impl: "endgatewayblockentity_tick".} =
  let oldAge = self.age
  let oldCooldown = self.teleportCooldown
  self.age = oldAge +% 1
  if oldCooldown < 1:
    if not region.getLevel2().isClientSide():
      if int32(region.getDimensionId()) == 2:
        let base = self.getPosition()
        let box = initAABB(initVec3(base), initVec3(BlockPos(x: base.x +% 1, y: base.y +% 1, z: base.z +% 1)))
        let found = region.getEntities(nil, box)[]
        for entity in found:
          if entity.getEntityTypeId().int32 != 0x400057:
            if not entity.isRiding():
              if not entity.isRide():
                self.teleportEntity(entity)
  else:
    self.teleportCooldown = oldCooldown - 1
  if (self.age < 200) != (oldAge < 200) or (0 < self.teleportCooldown) != (0 < oldCooldown):
    self.setChanged()
  BlockEntity_tick(self, region)

proc isSpawning(self: EndGatewayBlockEntity): bool {.impl: "endgatewayblockentity_isSpawning".} =
  self.age < 200

proc isCoolingDown(self: EndGatewayBlockEntity): bool {.impl: "endgatewayblockentity_isCoolingDown".} =
  self.teleportCooldown > 0

proc teleportEntity(self: EndGatewayBlockEntity, entity: Entity) {.impl: "endgatewayblockentity_teleportEntity".} =
  let level = entity.getLevel()
  let region = entity.getRegion()
  if level.isClientSide() or self.teleportCooldown > 0:
    return
  if int32(entity.getDimensionId()) != 2:
    return
  self.teleportCooldown = 100
  if self.exitPortal.x != BlockPos.ZERO.x or self.exitPortal.y != BlockPos.ZERO.y or self.exitPortal.z != BlockPos.ZERO.z:
    let exit = if not self.exactTeleport: self.findExitPosition(region) else: self.exitPortal
    var pos = Vec3(x: float32(exit.x) + 0.5'f32, y: float32(exit.y) + 0.5'f32, z: float32(exit.z) + 0.5'f32)
    if entity.hasType(EntityType(0x13f)):
      entity.teleportTo(pos, 0, 1)
      let packet = MovePlayerPacket(unk4: 2, unk8: 1)
      packet.runtimeId = entity.getRuntimeID()
      packet.pos = pos
      packet.rot = entity.rot
      packet.yHeadRot = Mob(entity).yHeadRot
      packet.mode = 2
      packet.onGround = entity.onGround
      if entity.ride != nil:
        packet.ridingId = entity.ride.getRuntimeID()
      entity.getLevel().getPacketSender().send(packet)
    else:
      if entity.hasCategory(EntityCategory(2)):
        entity.lerpTo(Vec3.ZERO, Vec2.ZERO, 0)
        entity.dropLeash(true, false)
      entity.setPos(pos)
      let tag = newCompoundTag()
      discard entity.save(tag)
      region.getLevel2().forceRemoveEntity(entity)
      region.getDimension2().transferEntity(pos, tag)
  if not region.getLevel2().isClientSide():
    self.teleportCooldown = 20
    region.blockEvent(self.getPosition(), 1, 0)
    self.setChanged()

proc onChanged(self: EndGatewayBlockEntity, region: BlockSource) {.impl: "endgatewayblockentity_onChanged".} =
  if not region.getLevel2().isClientSide():
    discard region.setBlockAndData(self.position, region.getBlockAndData(self.position), 0x13, nil)

proc getSpawnPercentage(self: EndGatewayBlockEntity): float32 {.impl: "endgatewayblockentity_getSpawnPercentage".} =
  let value = float32(self.age) * 0.005'f32
  var floor0 = 0.0'f32
  floor0 = maxss(0.0'f32, value)
  if 1.0'f32 < value: 1.0'f32 else: floor0

proc getCoolDownPercentage(self: EndGatewayBlockEntity): float32 {.impl: "endgatewayblockentity_getCoolDownPercentage".} =
  let value = float32(self.teleportCooldown) * 0.05'f32
  var floor0 = 0.0'f32
  floor0 = maxss(0.0'f32, value)
  if 1.0'f32 < value: 0.0'f32 else: 1.0'f32 - floor0

proc getUpdatePacket(self: EndGatewayBlockEntity, region: BlockSource): Packet {.impl: "endgatewayblockentity_getUpdatePacket".} =
  let tag = newCompoundTag()
  discard self.save(tag)
  updatePacket(self.position, tag)

proc triggerCooldown(self: EndGatewayBlockEntity, region: BlockSource) {.impl: "endgatewayblockentity_triggerCooldown".} =
  if not region.getLevel2().isClientSide():
    self.teleportCooldown = 20
    region.blockEvent(self.getPosition(), 1, 0)
    self.setChanged()

proc triggerEvent(self: EndGatewayBlockEntity, b0: int32, b1: int32) {.impl: "endgatewayblockentity_triggerEvent".} =
  if b0 == 1:
    self.teleportCooldown = 20
  else:
    BlockEntity_triggerEvent(self, b0, b1)

proc findExitPosition(self: EndGatewayBlockEntity, region: BlockSource): BlockPos {.impl: "endgatewayblockentity_findExitPosition".} =
  let source = TheEndDimension(region.getDimension2()).getGatewayChunkAt(self.exitPortal)
  let local = BlockSource()
  construct(local, source.getLevel(), source.getDimension(), source, false, false)
  result = EndGatewayBlockEntity.findTallestBlock(local, self.exitPortal, 5, false)
  result.y = result.y +% 1
  BlockSource_destruct(local)

proc findTallestBlock(T: typedesc[EndGatewayBlockEntity], region: BlockSource, pos: BlockPos, radius: int32, allowBedrock: bool): BlockPos {.impl: "endgatewayblockentity_findTallestBlock".} =
  var best = BlockPos.ZERO
  var dx = 0'i32 -% radius
  if dx <= radius:
    while true:
      var dz = 0'i32 -% radius
      while true:
        if allowBedrock or (dz or dx) != 0:
          var y = 0xff'i32
          let floorY = best.y
          if floorY <= 0xfe:
            while true:
              let at = BlockPos(x: pos.x +% dx, y: y, z: pos.z +% dz)
              let blk = region.getBlock(at)
              if blk.isSolidBlockingBlock() and (allowBedrock or blk.blockId.value != Block.mBedrock.blockId.value):
                best = at
                break
              y = y -% 1
              if y <= floorY:
                break
        let lastZ = dz
        dz = dz +% 1
        if lastZ >= radius:
          break
      let lastX = dx
      dx = dx +% 1
      if lastX >= radius:
        break
  if best.x == BlockPos.ZERO.x and best.y == BlockPos.ZERO.y and best.z == BlockPos.ZERO.z:
    return pos
  best

proc getHighestSection(self: EndGatewayBlockEntity, region: BlockSource, volume: var BlockVolume, pos: BlockPos): int32 {.impl: "endgatewayblockentity_getHighestSection".} =
  region.getChunkSource().prepareHeights(volume, pos.x, pos.z)
  let height = volume.height
  let blocks = cast[ptr UncheckedArray[uint8]](volume.blocks)
  var y = height - 1
  while y >= 0:
    for a in 0'i32 ..< 16:
      for b in 0'i32 ..< 16:
        if blocks[y +% height *% a +% height *% 16 *% b] != BlockID.AIR.value:
          return y
    dec y
  0

proc findExitPortal(self: EndGatewayBlockEntity, region: BlockSource) {.impl: "endgatewayblockentity_findExitPortal".} =
  let x = float32(self.getPosition().x)
  let z = float32(self.getPosition().z)
  let length = sqrt(z * z + x * x)
  var dir: Vec3
  if length >= 0.0001'f32:
    let scale = 1.0'f32 / length
    dir = Vec3(x: x * scale, y: 0.0'f32, z: z * scale)
  else:
    dir = Vec3.ZERO
  var pos = Vec3(x: dir.x * 1024.0'f32, y: dir.y * 1024.0'f32, z: dir.z * 1024.0'f32)
  var buffer = newSeq[uint8](32768)
  var volume = BlockVolume(blocks: addr buffer[0], blocksEnd: cast[ptr uint8](cast[uint](addr buffer[0]) + 32768'u),
    depth: 16, height: 128, width: 16)
  if self.getHighestSection(region, volume, initBlockPos(pos)) > 0:
    let step = Vec3(x: dir.x * 16.0'f32, y: dir.y * 16.0'f32, z: dir.z * 16.0'f32)
    var left = 16'i32
    while true:
      pos.x = pos.x - step.x
      pos.y = pos.y - step.y
      pos.z = pos.z - step.z
      let found = self.getHighestSection(region, volume, initBlockPos(pos))
      if left < 2:
        break
      dec left
      if found <= 0:
        break
  if self.getHighestSection(region, volume, initBlockPos(pos)) == 0:
    dir.x = dir.x * 16.0'f32
    dir.y = dir.y * 16.0'f32
    dir.z = dir.z * 16.0'f32
    var left = 16'i32
    while true:
      pos.x = pos.x + dir.x
      pos.y = pos.y + dir.y
      pos.z = pos.z + dir.z
      let found = self.getHighestSection(region, volume, initBlockPos(pos))
      if left < 2:
        break
      dec left
      if found != 0:
        break
  let dimension = TheEndDimension(region.getDimension2())
  dimension.addGatewayChunkSource(self.getPosition(), initBlockPos(pos))
  dimension.addGatewayChunkSource(initBlockPos(pos), self.getPosition())

proc getParticleAmount(self: EndGatewayBlockEntity, region: BlockSource, pos: BlockPos): int32 {.impl: "endgatewayblockentity_getParticleAmount".} =
  for face in 0'i8 .. 5'i8:
    let blk = region.getBlock(pos)
    if blk.shouldRenderFace(region, pos, face, initAABB()):
      result += 10

proc createExitPortal(T: typedesc[EndGatewayBlockEntity], region: BlockSource, pos: BlockPos, chunk: LevelChunk, exitPos: BlockPos) {.impl: "endgatewayblockentity_createExitPortal".} =
  var random: Random
  construct(random)
  let feature = EndGatewayFeature()
  construct(Feature(feature), nil)
  discard EndGatewayFeature_place(feature, region, pos, random)
  let first = region.getBlockEntity(pos)
  if first != nil and first.isType(betEndGateway):
    let gateway = EndGatewayBlockEntity(first)
    gateway.exactTeleport = false
    gateway.exitPortal = exitPos
    gateway.setChanged()
  var local: ChunkBlockPos
  construct(local, exitPos)
  let second = chunk.getBlockEntity(local)
  if second != nil and second.isType(betEndGateway):
    let gateway = EndGatewayBlockEntity(second)
    gateway.exactTeleport = false
    gateway.exitPortal = pos
    gateway.setChanged()

proc setExitPosition(self: EndGatewayBlockEntity, pos: BlockPos, exact: bool) {.impl: "endgatewayblockentity_setExitPosition".} =
  self.exactTeleport = exact
  self.exitPortal = pos

proc chunkFullBlock(chunk: LevelChunk, pos: BlockPos): FullBlock =
  var local: ChunkBlockPos
  construct(local, pos)
  let y = int32(local.y)
  if cast[uint32](ashr(y, 4)) >= chunk.subChunkCount:
    return FullBlock.AIR
  let sub = chunk.subChunks[ashr(y, 4)]
  if sub == nil:
    return FullBlock(id: BlockID.AIR, data: 0)
  let index = ((int32(local.x) shl 8) + (int32(local.z) shl 4) + (y and 0xf)) and 0xffff
  let packed = sub.data[index shr 1]
  FullBlock(id: BlockID(value: sub.blocks[index]), data: if (index and 1) == 0: packed and 0xf else: packed shr 4)

proc findValidSpawnInChunk(T: typedesc[EndGatewayBlockEntity], chunk: LevelChunk): BlockPos {.impl: "endgatewayblockentity_findValidSpawnInChunk".} =
  let column = chunk.getPosition()
  let low = BlockPos(x: column.x shl 4, y: 30, z: column.z shl 4)
  let high = BlockPos(x: (column.x shl 4) or 0xf, y: 127, z: (column.z shl 4) or 0xf)
  var best = BlockPos.ZERO
  var bestDistance = 0.0'f32
  result = best
  var area: BlockPosIterator
  construct(area, low, high)
  var current = area.begin()
  let last = area.`end`()
  while current != last:
    let pos = `*`(current)
    if chunkFullBlock(chunk, pos).id.value == Block.mEndStone.blockId.value:
      let above = chunkFullBlock(chunk, BlockPos(x: pos.x, y: pos.y +% 1, z: pos.z))
      if not above.getBlock().isSolidBlockingBlock():
        let higher = chunkFullBlock(chunk, BlockPos(x: pos.x, y: pos.y +% 2, z: pos.z))
        if not higher.getBlock().isSolidBlockingBlock():
          let fx = float32(pos.x) + 0.5'f32
          let fy = float32(pos.y) + 0.5'f32
          let fz = float32(pos.z) + 0.5'f32
          let distance = (fz * fz + fx * fx) + fy * fy
          let none = best.x == BlockPos.ZERO.x and best.y == BlockPos.ZERO.y and best.z == BlockPos.ZERO.z
          if not (distance >= bestDistance) or none:
            result = pos
            best = pos
            bestDistance = distance
    current.incr()

proc destruct(self: EndGatewayBlockEntity) {.impl: "endgatewayblockentity_destruct".} =
  BlockEntity_destruct(self)
