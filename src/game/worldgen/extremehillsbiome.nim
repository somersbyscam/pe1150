import api

template blk(x: untyped): Block = x

proc construct(self: ExtremeHillsBiome, id: int32, extraTrees: bool) {.impl: "extremehillsbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(2), nil)
  self.creatures.add initMobSpawnerData(EntityType(0x131d), 5, 4, 6, nil, nil, false)
  self.silverfishFeature = newOreFeature(blk(Block.mMonsterStoneEgg).blockId, 8)
  if extraTrees:
    self.decorator.treeCount = 3.0
  self.hillsType = int32(extraTrees)

proc getTreeFeature(self: ExtremeHillsBiome, random: ptr Random): Feature {.impl: "extremehillsbiome_getTreeFeature".} =
  let r = random[].genrand_int32()
  if r mod 3 == 0:
    return Biome_getTreeFeature(self, random)
  self.decorator.spruceFeature

proc decorate(self: ExtremeHillsBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "extremehillsbiome_decorate".} =
  Biome_decorate(self, region, random, origin, legacy, depthScale)
  let r = random.genrand_int32()
  let n = int(r mod 6) + 3
  for i in 0 ..< n:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    let r3 = random.genrand_int32()
    let p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: origin.y + 4 + int32(r2 mod 0x1c), z: int32(r3 and 0xf) + origin.z)
    if region.getBlockID(p).value == blk(Block.mStone).blockId.value:
      discard region.setBlockAndData(p, FullBlock(id: blk(Block.mEmeraldOre).blockId, data: 0), 2, nil)
  for i in 0 ..< 7:
    let r1 = random.genrand_int32()
    let r2 = random.genrand_int32()
    let r3 = random.genrand_int32()
    let p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: int32(r2 and 0x1f) + origin.y, z: int32(r3 and 0xf) + origin.z)
    discard self.silverfishFeature.place(region, p, random)

proc buildSurfaceAt(self: ExtremeHillsBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "extremehillsbiome_buildSurfaceAt".} =
  self.topBlock = FullBlock(id: blk(Block.mGrass).blockId, data: 0)
  self.fillerBlock.id = blk(Block.mDirt).blockId
  var b: Block = nil
  if (not (-0.10000000149011612'f32 > noise) and not (noise > 0.20000000298023224'f32)) or self.hillsType != 2:
    if not (not (noise > 1.0'f32) or self.hillsType == 1):
      b = blk(Block.mStone)
  else:
    b = blk(Block.mGravel)
  if b != nil:
    self.topBlock.id = b.blockId
    self.fillerBlock.id = b.blockId
  self.buildSurfaceAtDefault(random, blocks, pos, noise, seaLevel)

proc setMutated(self: ExtremeHillsBiome, base: Biome): ExtremeHillsBiome {.impl: "extremehillsbiome_setMutated".} =
  self.hillsType = 2
  self.setColor(base.color, true)
  discard self.setName(base.name & " M")
  self.setDepthAndScale(BiomeBiomeHeight(depth: base.depth, scale: base.scale))
  self.setTemperatureAndDownfall(base.temperature, base.downfall)
  self

proc createMutatedCopy(self: ExtremeHillsBiome, id: int32): Biome {.impl: "extremehillsbiome_createMutatedCopy".} =
  newExtremeHillsBiome(id, false).setMutated(self)

proc destruct(self: ExtremeHillsBiome) {.impl: "extremehillsbiome_destruct".} =
  discard
