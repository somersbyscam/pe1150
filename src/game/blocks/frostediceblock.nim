import api

proc construct(self: FrostedIceBlock, name: string, id: int32, packed: bool) {.impl: "frostediceblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(0x12)))
  self.friction = 0.98'f32
  Block_setTicking(self, true)
  self.setSolid(false)

proc playerDestroy(self: FrostedIceBlock, player: Player, pos: BlockPos, aux: int32) {.impl: "frostediceblock_playerDestroy".} =
  Block_playerDestroy(self, player, pos, aux)
  let item = player.getSelectedItem()
  if item[].isNull() and EnchantUtils.hasEnchant(0x10, item[]):
    return
  if not player.isCreative():
    let region = player.getRegion()
    if not region.getDimensionConst().isUltraWarm():
      let mat = region.getMaterial(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
      if not mat.getBlocksMotion() and not mat.isLiquid():
        return
      discard region.setBlockAndData(pos, FullBlock(id: Block.mFlowingWater.blockId, data: 0), 3, nil)
    else:
      discard region.removeBlock(pos)

proc playerWillDestroy(self: FrostedIceBlock, player: Player, pos: BlockPos, aux: int32): bool {.impl: "frostediceblock_playerWillDestroy".} =
  let item = player.getSelectedItem()
  if (not item[].isNull() or not EnchantUtils.hasEnchant(0x10, item[])) and not player.isCreative():
    let region = player.getRegion()
    let mat = region.getMaterial(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z))
    if mat.getBlocksMotion() or mat.isLiquid():
      discard player.getRegion().setBlockAndData(pos, FullBlock(id: Block.mFlowingWater.blockId, data: 0), 3, nil)
      return true
  Block_playerWillDestroy(self, player, pos, aux)

proc getResourceCount(self: FrostedIceBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "frostediceblock_getResourceCount".} =
  0

proc tick(self: FrostedIceBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "frostediceblock_tick".} =
  let data = region.getData(pos)
  let r = random.genrand_int32()
  var reschedule = false
  if r mod 3'u32 != 0:
    var count = 0
    for face in Facing.ALL_FACES:
      if region.getBlockID(pos.neighbor(face)).value == Block.mFrostedIce.blockId.value:
        inc count
      if not (count < 4):
        break
    if 3 < count:
      reschedule = true
  if not reschedule:
    let light = region.getRawBrightness(pos, true).value
    if int32(11 - (data and 3)) - int32(Block.mLightBlock[self.blockId.value].value) < int32(light):
      self.slightlyMelt(region, pos, random, true)
      return
  region.getTickQueue(pos)[].add(region, pos, self.blockId, int32(random.genrand_int32() mod 20'u32 + 20'u32), 0)

proc countNeighbors(self: FrostedIceBlock, region: BlockSource, pos: BlockPos): int32 {.impl: "frostediceblock_countNeighbors".} =
  var count = 0'i32
  for face in Facing.ALL_FACES:
    if region.getBlockID(pos.neighbor(face)).value == Block.mFrostedIce.blockId.value:
      inc count
    if 3 < count:
      return count
  count

proc slightlyMelt(self: FrostedIceBlock, region: BlockSource, pos: BlockPos, random: var Random, meltNeighbours: bool) {.impl: "frostediceblock_slightlyMelt".} =
  let data = region.getData(pos)
  if (data and 3) == 3:
    self.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.setBlockAndData(pos, Block.mFlowingWater.blockId, 0, 3, nil)
    if meltNeighbours:
      for face in 0'i8 .. 5'i8:
        let n = pos.neighbor(face)
        if region.getBlockID(n).value == Block.mFrostedIce.blockId.value:
          let blk = region.getBlock(n)
          FrostedIceBlock(blk).slightlyMelt(region, n, random, false)
  else:
    discard region.setBlockAndData(pos, self.blockId, (data and 3) + 1, 3, nil)
    region.getTickQueue(pos)[].add(region, pos, self.blockId, int32(random.genrand_int32() mod 20'u32 + 20'u32), 0)

proc getTickDelay(self: FrostedIceBlock, random: var Random): int32 {.impl: "frostediceblock_getTickDelay".} =
  int32(random.genrand_int32() mod 20'u32 + 20'u32)

proc neighborChanged(self: FrostedIceBlock, region: BlockSource, pos: BlockPos, neighborPos: BlockPos) {.impl: "frostediceblock_neighborChanged".} =
  if pos.x == neighborPos.x and pos.y == neighborPos.y and pos.z == neighborPos.z:
    var count = 0'i32
    for face in Facing.ALL_FACES:
      if region.getBlockID(pos.neighbor(face)).value == Block.mFrostedIce.blockId.value:
        inc count
      if not (count < 4):
        break
    if 1 < count:
      return
    self.spawnResources(region, pos, int32(region.getData(pos)), 1.0'f32, 0)
    discard region.setBlock(pos, Block.mStillWater.blockId, 3)

proc canBeSilkTouched(self: FrostedIceBlock): bool {.impl: "frostediceblock_canBeSilkTouched".} =
  false

proc asItemInstance(self: FrostedIceBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "frostediceblock_asItemInstance".} =
  initItemInstance()

proc onPlace(self: FrostedIceBlock, region: BlockSource, pos: BlockPos) {.impl: "frostediceblock_onPlace".} =
  region.getTickQueue(pos)[].add(region, pos, self.blockId, int32(region.getLevel2().getRandom().genrand_int32() mod 20'u32 + 20'u32), 0)

proc destruct(self: FrostedIceBlock) {.impl: "frostediceblock_destruct".} =
  Block_destruct(self)
