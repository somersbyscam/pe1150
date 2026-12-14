import api
import game/blocks/blockstypes

proc construct(self: BedBlock, name: string, id: int32) {.impl: "bedblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0xc)))
  Block_setVisualShape(self, Vec3(x: 0, y: 0, z: 0), Vec3(x: 1'f32, y: 0.5625'f32, z: 1'f32))
  self.setSolid(false)
  self.properties = BlockProperty(0x2000000)
  self.renderLayer = BlockRenderLayer(0)
  self.blockEntityType = BlockEntityType(0x1b)

proc use(self: BedBlock, player: Player, pos: BlockPos): bool {.impl: "bedblock_use".} =
  if player.getLevel().isClientSide():
    return true
  var p = pos
  let region = player.getRegion()
  var data = region.getData(pos)
  if not Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(data):
    let offset = BedBlock.HEAD_DIRECTION_OFFSETS[blockStateValue(Block.mBed.getBlockState(BlockStateBlockStates(0xc)), data)]
    p.x += offset[0]
    p.z += offset[1]
    if region.getBlockID(p).value != self.blockId.value:
      return true
    data = region.getData(p)
  if not region.getDimension2().mayRespawn() or Biome.hell.id == region.getBiome(p).id:
    var fx = float32(p.x)
    var fy = float32(p.y)
    var fz = float32(p.z)
    discard region.setBlock(p.x, p.y, p.z, BlockID.AIR, 3)

    let offset = BedBlock.HEAD_DIRECTION_OFFSETS[blockStateValue(Block.mBed.getBlockState(BlockStateBlockStates(0xc)), data)]
    p.x += offset[0]
    p.z += offset[1]
    if region.getBlockID(p).value == self.blockId.value:
      discard region.setBlock(p.x, p.y, p.z, BlockID.AIR, 3)
      fx = ((fx + 1'f32) + float32(p.x)) * 0.5'f32
      fy = ((fy + 1'f32) + float32(p.y)) * 0.5'f32
      fz = ((fz + 1'f32) + float32(p.z)) * 0.5'f32
    else:
      fx = fx + 0.5'f32
      fy = fy + 0.5'f32
      fz = fz + 0.5'f32
    player.getLevel().explode(region, nil, Vec3(x: fx, y: fy, z: fz), 5'f32, true, true, cast[float32](0x7f7fffff'u32))
    return true
  if Block.mBed.getBlockState(BlockStateBlockStates(0x19)).getBool(data):
    var sleeper: Player = nil
    let bed = p
    player.getDimension().forEachPlayer(proc (other: Player): bool {.closure, raises: [].} =
      if other.isSleeping() and other.bedPos.x == bed.x and other.bedPos.y == bed.y and other.bedPos.z == bed.z:
        sleeper = other
        return false
      true)
    if sleeper != nil:
      player.displayLocalizableMessage(BedBlock.messagePrefix & "%tile.bed.occupied", @[], false)
      return true
    let cur = region.getBlockAndData(p)
    let st = Block.mBed.getBlockState(BlockStateBlockStates(0x19))
    discard region.setBlockAndData(p.x, p.y, p.z, FullBlock(id: cur.id, data: uint8(not st.getMask() and 0xff'u32) and cur.data), 2)
  let res = player.startSleepInBed(p)
  if res == 5:
    player.displayLocalizableMessage(BedBlock.messagePrefix & "%tile.bed.notSafe", @[], false)
  elif res == 2:
    player.displayLocalizableMessage(BedBlock.messagePrefix & "%tile.bed.noSleep", @[], false)
  elif res == 0:
    let cur = region.getBlockAndData(p)
    let st = Block.mBed.getBlockState(BlockStateBlockStates(0x19))
    let bit = uint8((1'u32 shl ((st.endBit + 1 - st.numBits) and 0x1f)) and 0xff'u32)
    discard region.setBlockAndData(p.x, p.y, p.z, FullBlock(id: cur.id, data: (uint8(not st.getMask() and 0xff'u32) and cur.data) or bit), 2)
  true

proc isHeadPiece(T: typedesc[BedBlock], aux: int32): bool {.impl: "bedblock_isHeadPiece".} =
  Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(uint8(aux and 0xff))

proc isOccupied(T: typedesc[BedBlock], aux: int32): bool {.impl: "bedblock_isOccupied".} =
  Block.mBed.getBlockState(BlockStateBlockStates(0x19)).getBool(uint8(aux and 0xff))

proc setOccupied(T: typedesc[BedBlock], region: BlockSource, pos: BlockPos, occupied: bool) {.impl: "bedblock_setOccupied".} =
  let cur = region.getBlockAndData(pos)
  let st = Block.mBed.getBlockState(BlockStateBlockStates(0x19))
  discard region.setBlockAndData(pos.x, pos.y, pos.z, FullBlock(id: cur.id, data: blockStateInsert(st, cur.data, uint32(occupied))), 2)

proc isInteractiveBlock(self: BedBlock): bool {.impl: "bedblock_isInteractiveBlock".} =
  true

proc onPlace(self: BedBlock, region: BlockSource, pos: BlockPos) {.impl: "bedblock_onPlace".} =
  var other = BlockPos(x: 0, y: 0, z: 0)
  if not self.getSecondPart(region, pos, other):
    discard region.setBlockAndData(pos, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)

proc getVariant(self: BedBlock, aux: int32): int32 {.impl: "bedblock_getVariant".} =
  int32(Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(uint8(aux and 0xff)))

proc getMappedFace(self: BedBlock, face: int8, aux: int32): int32 {.impl: "bedblock_getMappedFace".} =
  if face == 0:
    return 0
  let facing = blockStateValue(Block.mBed.getBlockState(BlockStateBlockStates(0xc)), uint8(aux and 0xff))
  let dir = Direction.RELATIVE_DIRECTION_FACING[facing][face]
  if not Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(uint8(aux and 0xff)):
    if dir == 3:
      return 3
  elif dir == 2:
    return 2
  if (dir or 1) != 5:
    return 1
  4

proc playerWillDestroy(self: BedBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "bedblock_playerWillDestroy".} =
  let region = player.getRegion()
  var other = BlockPos(x: 0, y: 0, z: 0)
  discard self.getSecondPart(region, pos, other)
  if not player.abilities.getBool("instabuild"):
    self.spawnResources(region, pos, aux, 1'f32, 0)
  discard region.setBlockAndData(other, FullBlock(id: BlockID(value: 0), data: 0), 3, nil)
  if Block_playerWillDestroy(self, player, pos, aux):
    discard player.abilities.getBool("instabuild")
  true

proc neighborChanged(self: BedBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "bedblock_neighborChanged".} =
  let data = region.getData(pos)
  var other = BlockPos(x: 0, y: 0, z: 0)
  discard self.getSecondPart(region, pos, other)
  if Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(data):
    let facing = blockStateValue(Block.mBed.getBlockState(BlockStateBlockStates(0xc)), data)
    let offset = BedBlock.HEAD_DIRECTION_OFFSETS[facing]
    if region.getBlockID(pos.x - offset[0], pos.y, pos.z - offset[1]).value == self.blockId.value:
      if region.getBlockID(other).value == self.blockId.value:
        return
    discard region.setBlock(pos, BlockID(value: 0), 3)
    region.getLevel2().broadcastDimensionEvent(region, LevelEvent(0x7d1), initVec3(pos), int32((uint32(data) shl 8) or uint32(self.blockId.value)), nil)

proc spawnResources(self: BedBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "bedblock_spawnResources".} =
  let level = region.getLevel2()
  if not level.isClientSide() and region.getBlockEntity(pos) != nil:
    if level.getGameRules().getBool("dotiledrops"):
      ExperienceOrb.spawnOrbs(region, initVec3(pos), self.getExperienceDrop(region.getLevel2().getRandom()), ExperienceOrbDropType(1), nil)
      if not level.isClientSide():
        let spawner = level.getSpawner()
        let item = self.asItemInstance(region, pos, aux)
        discard spawner[].spawnItem(region, item, nil,
          Vec3(x: float32(pos.x) + 0.5'f32, y: float32(pos.y) + 0.5'f32, z: float32(pos.z) + 0.5'f32), 10)

proc findStandUpPosition(T: typedesc[BedBlock], region: BlockSource, pos: BlockPos, a2: int32, outPos: var BlockPos): bool {.impl: "bedblock_findStandUpPosition".} =
  var remaining = a2
  let facing = stateValue(Block.mBed, 0xc, region.getData(pos))
  let offset = BedBlock.HEAD_DIRECTION_OFFSETS[facing]
  for i in 0'i32 .. 1:
    let x0 = pos.x - offset[0] * i
    let z0 = pos.z - offset[1] * i
    for dx in [-1'i32, 0, 1]:
      for z in z0 - 1 .. z0 + 1:
        let x = x0 + dx
        if region.isSolidBlockingBlock(x, pos.y - 1, z) and region.isEmptyBlock(x, pos.y, z) and region.isEmptyBlock(x, pos.y + 1, z):
          if remaining < 1:
            outPos = BlockPos(x: x, y: pos.y, z: z)
            return true
          remaining -= 1
  false

proc asItemInstance(self: BedBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "bedblock_asItemInstance".} =
  result = initItemInstance(Item.mBed, 1, 0xe)
  let be = region.getBlockEntity(pos)
  if be != nil:
    result.setAuxValue(int16(BedBlockEntity(be).color))

proc getSecondPart(self: BedBlock, region: BlockSource, pos: BlockPos, outPos: var BlockPos): bool {.impl: "bedblock_getSecondPart".} =
  let data = region.getData(pos)
  let facing = blockStateValue(self.getBlockState(BlockStateBlockStates(0xc)), data)
  let offset = BedBlock.HEAD_DIRECTION_OFFSETS[facing]
  var dx = -offset[0]
  var dz = -offset[1]
  if not Block.mBed.getBlockState(BlockStateBlockStates(0x12)).getBool(data):
    dx = offset[0]
    dz = offset[1]
  outPos = BlockPos(x: dx + pos.x, y: pos.y, z: dz + pos.z)
  true

proc canBeSilkTouched(self: BedBlock): bool {.impl: "bedblock_canBeSilkTouched".} =
  false

proc onFallOn(self: BedBlock, region: BlockSource, pos: BlockPos, entity: Entity, fallDistance: float32) {.impl: "bedblock_onFallOn".} =
  entity.fallDistance = entity.fallDistance * 0.5'f32
  Block_onFallOn(self, region, pos, entity, 0.5'f32 * fallDistance)

proc updateEntityAfterFallOn(self: BedBlock, entity: Entity) {.impl: "bedblock_updateEntityAfterFallOn".} =
  if entity.isSneaking():
    Block_updateEntityAfterFallOn(self, entity)
    return
  if entity.velocity.y < 0'f32:
    let v = entity.velocity.y * -0.75'f32
    entity.velocity.y = v
    entity.velocity.y = if not (v > 0.75'f32): v else: 0.75'f32
    entity.onBounceStarted(initBlockPos(entity.getPos()), FullBlock(id: self.blockId, data: 0))

proc checkIsPathable(self: BedBlock, entity: Entity, lastPathPos: BlockPos, pathPos: BlockPos): bool {.impl: "bedblock_checkIsPathable".} =
  true

proc destruct(self: BedBlock) {.impl: "bedblock_destruct".} =
  Block_destruct(self)
