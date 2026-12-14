import api
import game/blocks/blockstypes

proc construct(self: ChorusFlowerBlock, name: string, id: int32) {.impl: "chorusflowerblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(2)))
  Block_setTicking(self, true)
  self.setPushesOutItems(true)
  self.properties = BlockProperty(int32(self.properties) or 0x2000000)

proc getVariant(self: ChorusFlowerBlock, aux: int32): int32 {.impl: "chorusflowerblock_getVariant".} =
  int32(aux == 5)

proc chorusSound(region: BlockSource, sound: int32, pos: BlockPos) =
  region.getLevel().broadcastSoundEvent(region, LevelSoundEvent(sound), initVec3(pos), -1, EntityType(1), false, false)

proc tick(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "chorusflowerblock_tick".} =
  if not self.canSurvive(region, pos):
    discard region.getLevel2().destroyBlock(region, pos, false)
    return
  let up = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  if not region.isEmptyBlock(up):
    return
  if int32(region.maxHeight) <= up.y:
    return
  let age = region.getData(pos)
  if age > 4:
    return
  discard random.genrand_int32()
  let plantId = Block.mChorusPlantBlock.blockId
  let below = region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
  var belowCanGrow = below.canGrowChorus()
  var flag1 = 0'u32

  var action = 0
  if not belowCanGrow and not region.isEmptyBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)):
    action = 1
  elif below.blockId.value == plantId.value:
    var j = 1'u32
    var stop = false
    var k = 0
    while k < 4 and not stop:
      let b = region.getBlock(BlockPos(x: pos.x, y: pos.y - int32(j) - 1, z: pos.z))
      if b.canGrowChorus():
        flag1 = 1
        if b.blockId.value == plantId.value:
          inc j
        else:
          stop = true
      else:
        flag1 = 0
        stop = true
      inc k
    if not stop:
      flag1 = 0
    if 1 < j:
      let r = random.genrand_int32()
      if r mod (flag1 or 4'u32) < j:
        action = 1
  if action == 0:
    for face in FacingPlane.HORIZONTAL:
      if face != 6:
        if not region.isEmptyBlock(up.relative(face, 1)):
          action = 1
          break
  if action == 0:
    discard region.setBlock(pos, plantId, 3)
    discard region.setBlockAndData(up, FullBlock(id: self.blockId, data: age), 3, nil)
    chorusSound(region, 0x60, up)
    return
  let n = int32(flag1) + int32(random.genrand_int32() and 3)
  if n != 0:
    var placed = false
    for i in 0 ..< n:
      let face = FacingPlane.HORIZONTAL[int(random.genrand_int32() and 3)]
      let p = pos.relative(face, 1)
      if region.isEmptyBlock(p) and region.isEmptyBlock(BlockPos(x: p.x, y: p.y - 1, z: p.z)):
        var ok = true
        for f in FacingPlane.HORIZONTAL:
          if f != Facing.OPPOSITE_FACING[face]:
            if not region.isEmptyBlock(p.relative(f, 1)):
              ok = false
              break
        if ok:
          discard region.setBlockAndData(p, FullBlock(id: self.blockId, data: age + 1), 3, nil)
          chorusSound(region, 0x60, p)
          placed = true
    if placed:
      discard region.setBlock(pos, plantId, 3)
      return
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: 5), 3, nil)
  chorusSound(region, 0x61, pos)

proc allNeighborsEmpty(T: typedesc[ChorusFlowerBlock], region: BlockSource, pos: BlockPos, exceptFace: int8): bool {.impl: "chorusflowerblock_allNeighborsEmpty".} =
  for face in FacingPlane.HORIZONTAL:
    if face != exceptFace:
      if not region.isEmptyBlock(pos.relative(face, 1)):
        return false
  true

proc placeGrownFlower(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos, age: uint8) {.impl: "chorusflowerblock_placeGrownFlower".} =
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: age), 3, nil)
  chorusSound(region, 0x60, pos)

proc placeDeadFlower(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos) {.impl: "chorusflowerblock_placeDeadFlower".} =
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: 5), 3, nil)
  chorusSound(region, 0x61, pos)

proc mayPlace(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos): bool {.impl: "chorusflowerblock_mayPlace".} =
  if not Block_mayPlace(self, region, pos):
    return false
  self.canSurvive(region, pos)

proc isWaterBlocking(self: ChorusFlowerBlock): bool {.impl: "chorusflowerblock_isWaterBlocking".} =
  false

proc getResourceCount(self: ChorusFlowerBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "chorusflowerblock_getResourceCount".} =
  0

proc playerDestroy(self: ChorusFlowerBlock, player: Player, pos: BlockPos, aux: int32) {.impl: "chorusflowerblock_playerDestroy".} =
  let region = player.getRegion()
  if not region.getLevel2().isClientSide():
    discard self.popResource(region, pos, initItemInstance(int32(self.blockId.value), 1'i32, 0'i32))

proc neighborChanged(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "chorusflowerblock_neighborChanged".} =
  if not self.canSurvive(region, pos):
    let chunk = region.getChunk(initChunkPos(pos))
    if chunk != nil:
      chunk.getTickQueue()[].add(region, pos, self.blockId, 1, 0)

proc canSurvive(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos): bool {.impl: "chorusflowerblock_canSurvive".} =
  let belowPos = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
  if region.getBlock(belowPos).canGrowChorus():
    return true
  if not region.isEmptyBlock(belowPos):
    return false
  var count = 0
  var ok = true
  for face in FacingPlane.HORIZONTAL:
    if region.getBlock(pos.relative(face, 1)).blockId.value == Block.mChorusPlantBlock.blockId.value:
      inc count
    elif not region.isEmptyBlock(pos.relative(face, 1)):
      ok = false
      break
  count == 1 and ok

proc canProvideSupport(self: ChorusFlowerBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "chorusflowerblock_canProvideSupport".} =
  false

proc generatePlant(T: typedesc[ChorusFlowerBlock], region: BlockSource, pos: BlockPos, random: var Random, maxHorizontalDistance: int32) {.impl: "chorusflowerblock_generatePlant".} =
  discard region.setBlock(pos, Block.mChorusPlantBlock.blockId, 3)
  ChorusFlowerBlock.growTreeRecursive(region, pos, pos, random, maxHorizontalDistance, 0)

proc growTreeRecursive(T: typedesc[ChorusFlowerBlock], region: BlockSource, pos: BlockPos, origin: BlockPos, random: var Random, maxHorizontalDistance: int32, iteration: int32) {.impl: "chorusflowerblock_growTreeRecursive".} =
  let plantId = Block.mChorusPlantBlock.blockId
  let first = iteration == 0
  let height = int32(random.genrand_int32() and 3) + int32(first) + 1
  var i = 0'i32
  while true:
    inc i
    let p = BlockPos(x: pos.x, y: pos.y + i, z: pos.z)
    for face in FacingPlane.HORIZONTAL:
      if face != 6:
        if not region.isEmptyBlock(p.relative(face, 1)):
          return
    discard region.setBlock(p, plantId, 3)
    if not (i < height):
      break
  if iteration < 4:
    let r = random.genrand_int32() and 3
    if first or r != 0:
      let tries = int32(r) + int32(first)
      var grown = false
      var t = 0'i32
      while true:
        let face = FacingPlane.HORIZONTAL[int(random.genrand_int32() and 3)]
        let top = BlockPos(x: pos.x, y: pos.y + height, z: pos.z)
        let p = top.relative(face, 1)
        if abs(p.x - origin.x) < maxHorizontalDistance and abs(p.z - origin.z) < maxHorizontalDistance and region.isEmptyBlock(p):
          if region.isEmptyBlock(BlockPos(x: p.x, y: p.y - 1, z: p.z)):
            var ok = true
            for f in FacingPlane.HORIZONTAL:
              if f != Facing.OPPOSITE_FACING[face]:
                if not region.isEmptyBlock(p.relative(f, 1)):
                  ok = false
                  break
            if ok:
              discard region.setBlock(p, plantId, 3)
              ChorusFlowerBlock.growTreeRecursive(region, p, origin, random, maxHorizontalDistance, iteration + 1)
              grown = true
        inc t
        if t == tries:
          break
      if grown:
        return
  discard region.setBlockAndData(BlockPos(x: pos.x, y: pos.y + height, z: pos.z), FullBlock(id: Block.mChorusFlowerBlock.blockId, data: 5), 3, nil)

proc destruct(self: ChorusFlowerBlock) {.impl: "chorusflowerblock_destruct".} =
  Block_destruct(self)
