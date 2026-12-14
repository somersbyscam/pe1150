import api
import game/blocks/blockstypes

proc isDeepLeafBlock(T: typedesc[LeafBlock], region: BlockSource, pos: BlockPos): bool {.impl: "leafblock_isDeepLeafBlock".} =
  proc opaqueOrLeaf(blk: Block, prop: BlockProperty): bool =
    blk.hasProperty(prop) or Block.mTranslucency[blk.blockId.value] <= 0'f32
  opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)), BlockProperty(0x20)) and
    opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z - 1)), BlockProperty(0x20)) and
    opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x, y: pos.y, z: pos.z + 1)), BlockProperty(0x20)) and
    opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x - 1, y: pos.y, z: pos.z)), BlockProperty(0x20)) and
    opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x + 1, y: pos.y, z: pos.z)), BlockProperty(0x20)) and
    opaqueOrLeaf(region.getBlock(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)), BlockProperty(0x28))

proc construct(self: LeafBlock, name: string, id: int32) {.impl: "leafblock_construct".} =
  construct(TransparentBlock(self), name, id, Material.getMaterial(MaterialType(7)), false)
  self.unk27d = false
  Block_setTicking(self, true)
  self.setSolid(false)
  self.setPushesOutItems(true)
  self.renderLayer = BlockRenderLayer(8)
  self.unk24 = 0.8
  self.properties = BlockProperty(int32(self.properties) or 0x2000020)

proc destruct(self: LeafBlock) {.impl: "leafblock_destruct".} =
  Block_destruct(self)

proc onRemove(self: LeafBlock, region: BlockSource, pos: BlockPos) {.impl: "leafblock_onRemove".} =
  LeafBlock.runDecay(region, pos, 1)
  Block_onRemove(self, region, pos)

proc runDecay(T: typedesc[LeafBlock], region: BlockSource, pos: BlockPos, range: int32) {.impl: "leafblock_runDecay".} =
  if region.getLevel2().isClientSide():
    return
  let center = initVec3(pos)
  var box = initAABB()
  box.set(center, center)
  let grown = box.grow(Vec3(x: float32(range + 1), y: float32(range + 1), z: float32(range + 1)))
  if region.hasChunksAt(grown):
    let st = Block.mLeaves.getBlockState(BlockStateBlockStates(0x27))
    for dx in -range .. range:
      for dy in -range .. range:
        for dz in -range .. range:
          let p = BlockPos(x: pos.x + dx, y: pos.y + dy, z: pos.z + dz)
          let cur = region.getBlockAndData(p)
          if cur.id.hasProperty(BlockProperty(0x20)):
            let data = (not uint8(st.getMask() and 0xff) and cur.data) or uint8((1'u32 shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff)
            discard region.setBlockAndData(p, FullBlock(id: cur.id, data: data), 4, nil)

proc isSeasonTinted(self: LeafBlock, region: BlockSource, pos: BlockPos): bool {.impl: "leafblock_isSeasonTinted".} =
  let layer = self.getRenderLayer(region, pos)
  self.unk27d and uint32(int32(layer) - 7) < 2

proc getRenderLayer(self: LeafBlock, region: BlockSource, pos: BlockPos): BlockRenderLayer {.impl: "leafblock_getRenderLayer".} =
  let biome = region.getBiome(pos)
  if biome.maxSnowLevel <= 0'f32 or Biome.RAIN_TEMP_THRESHOLD <= biome.temperature:
    return BlockRenderLayer(if self.unk27d: 5 else: 3)
  self.renderLayer

proc getColor(self: LeafBlock, region: BlockSource, pos: BlockPos, aux: uint8): int32 {.impl: "leafblock_getColor".} =
  if self.isSeasonTinted(region, pos):
    return self.getSeasonsColor(region, pos, 5, 7).toARGB()
  var b = 0'i32
  var g = 0'i32
  var r = 0'i32
  for dx in [-4'i32, 0, 4]:
    var offsets = @[-4'i32, 4]
    if dx != 0:
      offsets = @[-4'i32, 0, 4]
    for dz in offsets:
      let c = cast[uint32](region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)).getFoliageColor())
      r += int32((c shr 16) and 0xff)
      g += int32((c shr 8) and 0xff)
      b += int32(c and 0xff)
  cast[int32]((uint32(b div 8) and 0xff) or ((uint32(g div 8) shl 8) and 0xff00) or ((uint32(r div 8) shl 16) and 0xff0000))

proc getSeasonsColor(self: LeafBlock, region: BlockSource, pos: BlockPos, a2: int32, a3: int32): Color {.impl: "leafblock_getSeasonsColor".} =
  var p = pos
  result = Color(r: 0'f32, g: float32(region.getBiome(p).id) * 0.003921568859368563'f32, b: 0'f32, a: 1'f32)
  let height = int32(region.getHeightmap(pos))
  var off = 8'i32
  while p.y < height:
    let id = region.getBlockID(p)
    if id.value != BlockID.AIR.value and not id.hasProperty(BlockProperty(0x2028)):
      off = 0
      break
    inc p.y
  let lo = a2 +% off
  let span = (a3 +% off) -% lo
  var v: float32
  if span <= 0:
    v = float32(lo)
  else:
    if not LeafBlock.seasonsNoiseInit:
      construct(LeafBlock.seasonsNoise, 1234'u32, 1)
      LeafBlock.seasonsNoiseInit = true
    let fspan = float32(span)
    let flo = float32(lo)
    let c = initVec3(pos)
    let k = 0.009999999776482582'f32
    let n = LeafBlock.seasonsNoise.getValue(Vec3(x: c.x * k, y: c.y * k, z: k * c.z))
    let t = n * 0.5'f32 + 0.5'f32

    let m = if 0'f32 > t: 0'f32 else: t
    v = (if 1'f32 < t: 1'f32 else: m) * fspan + flo
  result.r = v * 0.0625'f32 + 0.03125'f32

proc getMapColor(self: LeafBlock, region: BlockSource, pos: BlockPos): Color {.impl: "leafblock_getMapColor".} =
  var b = 0'i32
  var g = 0'i32
  var r = 0'i32
  for dx in [-4'i32, 0, 4]:
    var offsets = @[-4'i32, 4]
    if dx != 0:
      offsets = @[-4'i32, 0, 4]
    for dz in offsets:
      let c = cast[uint32](region.getBiome(BlockPos(x: pos.x + dx, y: pos.y, z: pos.z + dz)).getMapFoliageColor())
      r += int32((c shr 16) and 0xff)
      g += int32((c shr 8) and 0xff)
      b += int32(c and 0xff)
  const k = 0.0021222608629614115'f32
  Color(r: float32((r div 8) and 0xff) * k, g: float32((g div 8) and 0xff) * k, b: float32((b div 8) and 0xff) * k, a: 0)

proc tick(self: LeafBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "leafblock_tick".} =
  if region.getLevel2().isClientSide():
    return
  var data = region.getData(pos)
  let decaying = stateBool(self, 0x27, data)
  let persistent = stateBool(self, 0x1d, data)
  if not persistent and decaying:
    let center = initVec3(pos)
    var box = initAABB()
    box.set(center, center)
    let grown = box.grow(Vec3(x: 5'f32, y: 5'f32, z: 5'f32))
    if region.hasChunksAt(grown):
      # one border cell surrounds the decay search
      var cells: array[11 * 11 * 11, int8]
      template at(x, y, z: int): int = (x + 5) * 121 + (y + 5) * 11 + (z + 5)
      for dx in -4 .. 4:
        for dy in -4 .. 4:
          for dz in -4 .. 4:
            let blk = region.getBlock(pos.x + int32(dx), pos.y + int32(dy), pos.z + int32(dz))
            if blk.isType(Block.mLog) or blk.isType(Block.mLog2):
              cells[at(dx, dy, dz)] = 0
            elif blk.hasProperty(BlockProperty(0x20)):
              cells[at(dx, dy, dz)] = -2
            else:
              cells[at(dx, dy, dz)] = -1
      for pass in 1'i8 .. 4:
        for dx in -4 .. 4:
          for dy in -4 .. 4:
            for dz in -4 .. 4:
              if cells[at(dx, dy, dz)] == pass - 1:
                if cells[at(dx - 1, dy, dz)] == -2: cells[at(dx - 1, dy, dz)] = pass
                if cells[at(dx + 1, dy, dz)] == -2: cells[at(dx + 1, dy, dz)] = pass
                if cells[at(dx, dy - 1, dz)] == -2: cells[at(dx, dy - 1, dz)] = pass
                if cells[at(dx, dy + 1, dz)] == -2: cells[at(dx, dy + 1, dz)] = pass
                if cells[at(dx, dy, dz - 1)] == -2: cells[at(dx, dy, dz - 1)] = pass
                if cells[at(dx, dy, dz + 1)] == -2: cells[at(dx, dy, dz + 1)] = pass
      if cells[at(0, 0, 0)] < 0:
        self.spawnResources(region, pos, int32(region.getData(pos)), 0'f32, 0)
        discard region.setBlock(pos, BlockID.AIR, 3)
        return
    data = uint8(not self.getBlockState(BlockStateBlockStates(0x27)).getMask() and uint32(data) and 0xff)
    discard region.setBlockAndData(pos.x, pos.y, pos.z, self.blockId, data, 4)

proc die(self: LeafBlock, region: BlockSource, pos: BlockPos) {.impl: "leafblock_die".} =
  self.spawnResources(region, pos, int32(region.getData(pos)), 0'f32, 0)
  discard region.setBlock(pos, BlockID(value: 0), 3)

proc playerDestroy(self: LeafBlock, player: Player, pos: BlockPos, aux: int32) {.impl: "leafblock_playerDestroy".} =
  let region = player.getRegion()
  if not region.getLevel2().isClientSide():
    let item = player.getSelectedItem()
    if item[].valid and item[].item != nil and not item[].isNull() and item[].item == Item.mShears:
      let leafType = int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))
      discard self.popResource(region, pos, initItemInstance(int32(self.blockId.value), 1, leafType))
      return
  Block_playerDestroy(self, player, pos, aux)

proc getLeafType(self: LeafBlock, aux: int32): int32 {.impl: "leafblock_getLeafType".} =
  int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff)))

proc getResourceCount(self: LeafBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "leafblock_getResourceCount".} =
  let r = random.genrand_int32()
  int32(r == (r div 5 and 0x3ffffffc'u32) * 5)

proc getResource(self: LeafBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "leafblock_getResource".} =
  int32(Block.mSapling.blockId.value)

proc spawnResources(self: LeafBlock, region: BlockSource, pos: BlockPos, aux: int32, chance: float32, bonusLevel: int32) {.impl: "leafblock_spawnResources".} =
  let level = region.getLevel2()
  if not level.isClientSide():
    var n = 20'u32
    if 0 < bonusLevel:
      let v = 20'i32 - (2'i32 shl (bonusLevel and 31))
      n = if 9 < v: uint32(v) else: 10'u32
    if level.getRandom().genrand_int32() mod n == 0:
      let id = self.getResource(level.getRandom(), aux, 0)
      let a = self.getSpawnResourcesAuxValue(uint8(aux and 0xff))
      discard self.popResource(region, pos, initItemInstance(id, 1, int32(a)))
    var m = 200'u32
    if 0 < bonusLevel:
      let v = 200'i32 - (10'i32 shl (bonusLevel and 31))
      m = if 0x27 < v: uint32(v) else: 0x28'u32
    if level.getRandom().genrand_int32() mod m == 0:
      self.dropExtraLoot(region, pos, int32(self.getSpawnResourcesAuxValue(uint8(aux and 0xff))))

proc onGraphicsModeChanged(self: LeafBlock, a0: bool, fancy: bool, a2: bool) {.impl: "leafblock_onGraphicsModeChanged".} =
  self.unk27c = a2
  self.unk27d = a2
  self.renderLayer = BlockRenderLayer(int32(a2) * 5 + 3)
  discard self.setLightBlock(Brightness(value: 1))
  Block_onGraphicsModeChanged(self, a0, fancy, a2)

proc getSpawnResourcesAuxValue(self: LeafBlock, aux: uint8): uint8 {.impl: "leafblock_getSpawnResourcesAuxValue".} =
  uint8(blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), aux))

proc getMobToSpawn(self: LeafBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "leafblock_getMobToSpawn".} =
  if not LeafBlock.mobToSpawnInit:
    LeafBlock.mobToSpawn = initMobSpawnerData(EntityType(0x40b23), 100, 0, 1, nil, nil, false)
    LeafBlock.mobToSpawnInit = true
  if region.getRawBrightness(pos, true).value < 8:
    return addr LeafBlock.mobToSpawn
  nil

proc asItemInstance(self: LeafBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "leafblock_asItemInstance".} =
  initItemInstance(Block(self), 1, int32(blockStateValue(self.getBlockState(BlockStateBlockStates(0x18)), uint8(aux and 0xff))))
