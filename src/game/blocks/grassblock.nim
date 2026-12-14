import api
import game/blocks/blockstypes

const grassSideColors = [
  Color(r: 0.4745098352432251'f32, g: 0.7529412508010864'f32, b: 0.3529411852359772'f32, a: 0.0'f32),
  Color(r: 0.5411764979362488'f32, g: 0.7137255072593689'f32, b: 0.5372549295425415'f32, a: 0.0'f32),
  Color(r: 0.7490196228027344'f32, g: 0.7176470756530762'f32, b: 0.3333333432674408'f32, a: 0.0'f32),
  Color(r: 0.3490196168422699'f32, g: 0.7882353663444519'f32, b: 0.2352941334247589'f32, a: 0.0'f32),
  Color(r: 0.3333333432674408'f32, g: 0.7882353663444519'f32, b: 0.24705883860588074'f32, a: 0.0'f32),
  Color(r: 0.5333333611488342'f32, g: 0.7333333492279053'f32, b: 0.40000003576278687'f32, a: 0.0'f32),
  Color(r: 0.5254902243614197'f32, g: 0.7215686440467834'f32, b: 0.49803924560546875'f32, a: 0.0'f32),
  Color(r: 0.3921568989753723'f32, g: 0.7803922295570374'f32, b: 0.24705883860588074'f32, a: 0.0'f32),
  Color(r: 0.5254902243614197'f32, g: 0.7176470756530762'f32, b: 0.5137255191802979'f32, a: 0.0'f32),
  Color(r: 0.5137255191802979'f32, g: 0.7098039388656616'f32, b: 0.5764706134796143'f32, a: 0.0'f32),
  Color(r: 0.501960813999176'f32, g: 0.7058823704719543'f32, b: 0.5921568870544434'f32, a: 0.0'f32),
  Color(r: 0.5686274766921997'f32, g: 0.7411764860153198'f32, b: 0.3490196168422699'f32, a: 0.0'f32),
  Color(r: 0.5647059082984924'f32, g: 0.5058823823928833'f32, b: 0.3019607961177826'f32, a: 0.0'f32),
  Color(r: 0.5568627715110779'f32, g: 0.7254902124404907'f32, b: 0.4431372880935669'f32, a: 0.0'f32),
  Color(r: 0.41568630933761597'f32, g: 0.4392157196998596'f32, b: 0.22352942824363708'f32, a: 0.0'f32),
  Color(r: 0.3137255012989044'f32, g: 0.4784314036369324'f32, b: 0.19607844948768616'f32, a: 0.0'f32)
]

func colorDistance(argb: int32, c: Color): float32 =
  let k = 0.003921568859368563'f32
  let v = cast[uint32](argb)
  abs(float32(v and 0xff) * k - c.b) + abs(float32((v shr 16) and 0xff) * k - c.r) + abs(float32((v shr 8) and 0xff) * k - c.g)

proc closestSideColor(self: GrassBlock, argb: int32): int32 =
  var best = 0'i32
  var bestDist = 1000'f32
  for i in 0 ..< self.sideColors.len:
    let d = colorDistance(argb, self.sideColors[i])
    if not (d >= bestDist):
      best = int32(i)
    bestDist = minss(bestDist, d)
  best

proc construct(self: GrassBlock, name: string, id: int32) {.impl: "grassblock_construct".} =
  construct(Block(self), name, id, Material.getMaterial(MaterialType(1)))
  self.sideColors = @grassSideColors
  self.setTicking(true)
  self.renderLayer = BlockRenderLayer(3)
proc getColor(self: GrassBlock, aux: int32): int32 {.impl: "grassblock_getColor".} =
  8899913

proc getColor(self: GrassBlock, region: BlockSource, pos: BlockPos, aux: uint8): int32 {.impl: "grassblock_getColorV2".} =
  region.getGrassColor(pos)

proc calcVariant(self: GrassBlock, region: BlockSource, pos: BlockPos, aux: uint8): uint8 {.impl: "grassblock_calcVariant".} =
  let mat = region.getMaterial(BlockPos(x: pos.x, y: pos.y + 1, z: pos.z))
  if mat.isType(MaterialType(0x14)) or mat.isType(MaterialType(0x15)):
    return uint8((int32(self.sideColors.len) - 1) and 0xff)
  uint8(self.closestSideColor(region.getGrassColor(pos)) and 0xff)

proc getGrassSide(self: GrassBlock, color: int32): int32 {.impl: "grassblock_getGrassSide".} =
  self.closestSideColor(color)

proc tick(self: GrassBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "grassblock_tick".} =
  if region.getLevel2().isClientSide():
    return
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  let light = region.getRawBrightness(above, true).value
  var target = pos
  var placed: BlockID
  if light < GrassBlock.MIN_BRIGHTNESS:
    if 0.20000000298023224'f32 <= region.getMaterial(above).getTranslucency():
      return
    if (random.genrand_int32() and 3) != 0:
      return
    placed = Block.mDirt.blockId
  else:
    if int32(light) < int32(Brightness.MAX.value) - 6:
      return
    let rz = random.genrand_int32()
    let ry = random.genrand_int32()
    let rx = random.genrand_int32()
    target = BlockPos(x: pos.x - 1 + int32(rx mod 3), y: pos.y - 3 + int32(ry mod 5), z: pos.z - 1 + int32(rz mod 3))
    let cur = region.getBlockAndData(target)
    if cur.id.value != Block.mDirt.blockId.value:
      return
    if blockStateValue(Block.mDirt.getBlockState(BlockStateBlockStates(0x18)), cur.data) != 0:
      return
    let up = BlockPos(x: target.x, y: target.y + 1, z: target.z)
    let upBlock = region.getBlockAndData(up)
    let mat = region.getMaterial(up)
    if region.getRawBrightness(up, true).value < GrassBlock.MIN_BRIGHTNESS:
      return
    if Block.mBlocks[upBlock.id.value].isSolid():
      return
    if mat.isLiquid():
      return
    placed = Block.mGrass.blockId
  discard region.setBlockAndData(target, FullBlock(id: placed, data: 0), 2, nil)

proc getResource(self: GrassBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "grassblock_getResource".} =
  Block.mDirt.getResource(random, 0, bonusLevel)

proc randomWalk(self: GrassBlock, region: BlockSource, pos: var BlockPos, steps: int32): bool {.impl: "grassblock_randomWalk".} =
  let level = region.getLevel2()
  if steps <= 15:
    return false
  var i = 0'i32
  while true:
    pos.x = cast[int32](uint32(pos.x) - 1 + level.getRandom().genrand_int32() mod 3)
    let a = level.getRandom().genrand_int32()
    let b = level.getRandom().genrand_int32()
    pos.y = pos.y + cast[int32]((b mod 3) * (a mod 3 - 1)) div 2
    pos.z = cast[int32](uint32(pos.z) - 1 + level.getRandom().genrand_int32() mod 3)
    if not region.getBlock(BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)).isType(Block.mGrass) or region.isSolidBlockingBlock(pos):
      return false
    inc i
    if not (i < (steps + (if steps < 0: 15'i32 else: 0'i32)) shr 4):
      break
  true

proc onFertilized(self: GrassBlock, region: BlockSource, pos: BlockPos, entity: Entity): bool {.impl: "grassblock_onFertilized".} =
  let level = region.getLevel2()
  for steps in 0x10'i32 ..< 0x40'i32:
    var p = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
    if self.randomWalk(region, p, steps):
      if region.getBlockID(p).value == 0:
        let r = level.getRandom().genrand_int32()
        var placed: FullBlock
        if (r and 7) == 0:
          placed = region.getBiome(p).getRandomFlowerTypeAndData(level.getRandom(), p)
        else:
          let st = Block.mTallgrass.getBlockState(BlockStateBlockStates(0x18))
          placed = FullBlock(id: Block.mTallgrass.blockId, data: uint8((uint32(int32((r and 7) == 2) + 1) shl ((st.endBit + 1'u32 - st.numBits) and 0x1f)) and 0xff))
        if Block.mBlocks[placed.id.value].canSurvive(region, p):
          discard region.setBlockAndData(p, placed, 3, nil)
  true

proc getMobToSpawn(self: GrassBlock, region: BlockSource, pos: BlockPos): ptr MobSpawnerData {.impl: "grassblock_getMobToSpawn".} =
  let above = BlockPos(x: pos.x, y: pos.y + 1, z: pos.z)
  if region.getRawBrightness(above, true).value < 9 or not region.canSeeSky(above):
    return Block_getMobToSpawn(self, region, pos)
  self.getTypeToSpawn(region, EntityType(0x1300), pos)

proc getMapColor(self: GrassBlock, region: BlockSource, pos: BlockPos): Color {.impl: "grassblock_getMapColor".} =
  let c = cast[uint32](FoliageColor.getMapGrassColor(region, pos))
  let k = 0.003921568859368563'f32
  Color(r: float32((c shr 16) and 0xff) * k, g: float32((c shr 8) and 0xff) * k, b: float32(c and 0xff) * k, a: float32(c shr 24) * k)

proc initSideColorsFromAtlas(self: GrassBlock, atlas: TextureAtlas, item: TextureAtlasItem) {.impl: "grassblock_initSideColorsFromAtlas".} =
  self.sideColors.setLen(0)
  for variants in atlas.parsedNodes[item.parsedNodeIndex].elements:
    self.sideColors.add(variants[0].unkc)

proc destruct(self: GrassBlock) {.impl: "grassblock_destruct".} =
  Block_destruct(self)
