import api

template blk(x: untyped): Block = x

proc setCoarseDirt(self: Biome, dirt: Block) =
  self.topBlock.id = dirt.blockId
  let st = dirt.getBlockState(BlockStateBlockStates(0x18))
  self.topBlock.data = (not uint8(st.getMask()) and self.topBlock.data) or
    uint8(1'u32 shl ((uint32(st.endBit) + 1 - uint32(st.numBits)) and 0x1f))

proc construct(self: TaigaBiome, id: int32, taigaType: int32) {.impl: "taigabiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(16), nil)
  self.taigaType = taigaType
  self.creatures.add initMobSpawnerData(EntityType(0x530e), 8, 4, 4, nil, nil, false)
  self.decorator.treeCount = 10.0
  if cast[uint32](taigaType - 1) < 2:
    self.decorator.grassCount = 7
    self.decorator.deadBushCount = 1
    self.decorator.mushroomCount = 3
  else:
    self.decorator.grassCount = 1
    self.decorator.mushroomCount = 1
    self.creatures.add initMobSpawnerData(EntityType(0x1312), 4, 2, 3, nil, nil, false)

proc getTreeFeature(self: TaigaBiome, random: ptr Random): Feature {.impl: "taigabiome_getTreeFeature".} =
  if cast[uint32](self.taigaType - 1) > 1 or random[].genrand_int32() mod 3 != 0:
    if random[].genrand_int32() mod 3 == 0:
      return self.decorator.pineFeature
    return self.decorator.spruceFeature
  if self.taigaType == 2 or random[].genrand_int32() mod 13 == 0:
    return self.decorator.megaSpruceFeature
  self.decorator.megaPineFeature

proc getGrassFeature(self: TaigaBiome, random: ptr Random): Feature {.impl: "taigabiome_getGrassFeature".} =
  if random[].genrand_int32() mod 5 != 0:
    return self.decorator.fernFeature
  self.decorator.tallGrassFeature

proc decorate(self: TaigaBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "taigabiome_decorate".} =
  if cast[uint32](self.taigaType - 1) < 2:
    let n = int32(random.genrand_int32() mod 3)
    if n != 0:
      var i = 0'i32
      while true:
        let r1 = random.genrand_int32()
        let r2 = random.genrand_int32()

        var p = BlockPos(x: int32(r2 and 0xf) + origin.z, y: 0, z: int32(r1 and 0xf) + origin.x)
        p.y = int32(region.getHeightmap(p))
        discard self.decorator.blockBlobFeature.place(region, p, random)
        inc i
        if i >= n: break
  let r1 = random.genrand_int32()
  let r2 = random.genrand_int32()
  let p = BlockPos(x: int32(r2 and 0xf) + origin.z, y: 0, z: int32(r1 and 0xf) + origin.x)
  discard DoublePlantFeature(self.decorator.unk80).place(region, region.getHeightmapPos(p), random, 3)
  Biome_decorate(self, region, random, origin, legacy, depthScale)

proc buildSurfaceAt(self: TaigaBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "taigabiome_buildSurfaceAt".} =
  if cast[uint32](self.taigaType - 1) < 2:
    self.topBlock = FullBlock(id: blk(Block.mGrass).blockId, data: 0)
    let dirt = blk(Block.mDirt)
    self.fillerBlock.id = dirt.blockId
    if not (noise > 1.75'f32):
      if -0.95 < float64(noise):
        self.topBlock = FullBlock(id: blk(Block.mPodzol).blockId, data: 0)
    else:
      setCoarseDirt(self, dirt)
  self.buildSurfaceAtDefault(random, blocks, pos, noise, seaLevel)

proc createMutatedCopy(self: TaigaBiome, id: int32): Biome {.impl: "taigabiome_createMutatedCopy".} =
  if self.id == Biome.redwoodTaiga.id:
    let b = newTaigaBiome(id, 2)
    b.setColor(0x596651, true)
    discard b.setName("Mega Spruce Taiga")
    b.setLeafColor(0x4eba31)
    b.setTemperatureAndDownfall(0.25, 0.8)
    b.setDepthAndScale(BiomeBiomeHeight(depth: self.depth, scale: self.scale))
    return b
  Biome_createMutatedCopy(self, id)

proc destruct(self: TaigaBiome) {.impl: "taigabiome_destruct".} =
  discard
