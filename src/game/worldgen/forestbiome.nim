import api

template blk(x: untyped): Block = x

proc construct(self: ForestBiome, id: int32, forestType: int32) {.impl: "forestbiome_construct".} =
  construct(Biome(self), id, BiomeBiomeType(4), nil)
  self.forestType = forestType
  self.decorator.treeCount = 10.0
  self.decorator.grassCount = 0
  if forestType == 1:
    self.decorator.treeCount = 1.0
    self.decorator.flowerCount = 100
    self.decorator.grassCount = 1
  self.setLeafColor(0x4eba31)
  self.setTemperatureAndDownfall(0.7, 0.8)
  if self.forestType == 2:
    self.oddColor = 0x56621
    self.color = 0x307444
    self.setTemperatureAndDownfall(0.6, 0.6)
  if self.forestType == 0:
    self.creatures.add initMobSpawnerData(EntityType(0x130d), 5, 4, 4, nil, nil, false)
  if self.forestType == 3:
    self.decorator.treeCount = -999.0

proc setColor(self: ForestBiome, color: int32, darken: bool) {.impl: "forestbiome_setColor".} =
  if self.forestType == 2:
    self.oddColor = 0x56621
    self.color = color
    if darken:
      self.oddColor = 0x23310
  else:
    Biome_setColor(self, color, darken)

proc setColor(self: ForestBiome, color: int32) {.impl: "forestbiome_setColorV2".} =
  Biome_setColor(self, color)

proc getTreeFeature(self: ForestBiome, random: ptr Random): Feature {.impl: "forestbiome_getTreeFeature".} =
  if self.forestType == 3:
    if random[].genrand_int32() mod 3 == 0:
      return self.decorator.roofTreeFeature
  if self.forestType == 2 or random[].genrand_int32() mod 5 == 0:
    return self.decorator.birchFeature
  Biome_getTreeFeature(self, random)

proc getRandomFlowerTypeAndData(self: ForestBiome, random: var Random, pos: BlockPos): FullBlock {.impl: "forestbiome_getRandomFlowerTypeAndData".} =
  if self.forestType == 1:
    let n = self.surfaceNoise[].getValue(float32(pos.x) * 0.02083333395421505'f32, float32(pos.z) * 0.02083333395421505'f32)
    var f = (n + 1.0'f32) * 0.5'f32
    var v = 8'u32
    if not (f > 0.9998999834060669'f32):
      f = maxss(f, 0.0'f32)
      v = cast[uint32](ftoi(f * 9.0'f32))
    var d = uint8(v and 0xff)
    if (v and 0xff) == 1: d = 0
    return FullBlock(id: blk(Block.mRedFlower).blockId, data: d)
  Biome_getRandomFlowerTypeAndData(self, random, pos)

proc isHumid(self: ForestBiome): bool {.impl: "forestbiome_isHumid".} =
  self.forestType == 3 or Biome_isHumid(self)

proc decorate(self: ForestBiome, region: BlockSource, random: var Random, origin: BlockPos, legacy: bool, depthScale: float32) {.impl: "forestbiome_decorate".} =
  if self.forestType == 3:
    for i in 0'i32 ..< 4:
      let bx = i * 4 + 1
      var bz = 1'i32
      while bz != 0x11:
        let r1 = random.genrand_int32()
        let r2 = random.genrand_int32()
        var p = BlockPos(x: int32(r1 mod 3) + bx + origin.x, y: origin.y, z: origin.z + int32(r2 mod 3) + bz)
        p.y = int32(cast[int16](region.getHeightmap(p.x, p.z)))
        let r = random.genrand_int32()
        if r mod 20 == 0:
          discard self.decorator.hugeMushroomFeature.place(region, p, random)
        else:
          var rr = addr random
          let tree = self.getTreeFeature(rr)
          discard tree.place(region, p, random)
          if not legacy:
            let grass = newTallGrassFeature(blk(Block.mTallgrass).blockId, 1)
            discard grass.place(region, p, random, 0x14, 3)
        bz += 4
  let r = random.genrand_int32()
  var base = -1'i32
  if self.forestType != 1: base = -3
  let n = base + int32(r mod 5)
  if n > 0:
    for k in 0 ..< n:
      let rt = random.genrand_int32()
      var t = int32(rt mod 3 != 1) or 4
      if rt mod 3 == 0: t = 1
      var tries = 4
      while true:
        let r1 = random.genrand_int32()
        let r2 = random.genrand_int32()
        let h = cast[uint32](int32(cast[int16](region.getHeightmap(origin.x + int32(r1 and 0xf), origin.z + int32(r2 and 0xf)))) + 0x20)
        var y = 0'u32
        if h != 0:
          y = random.genrand_int32() mod h
        let p = BlockPos(x: int32(r1 and 0xf) + origin.x, y: cast[int32](y), z: int32(r2 and 0xf) + origin.z)
        let ok = DoublePlantFeature(self.decorator.unk80).place(region, p, random, t)
        if ok: break
        let more = tries != 0
        dec tries
        if not more: break
  Biome_decorate(self, region, random, origin, legacy, depthScale)

proc createMutatedCopy(self: ForestBiome, id: int32): Biome {.impl: "forestbiome_createMutatedCopy".} =
  if self.id == Biome.forest.id:
    let b = newForestBiome(id, 1)
    b.setDepthAndScale(BiomeBiomeHeight(depth: self.depth, scale: self.scale + 0.20000000298023224'f32))
    discard b.setName("Flower Forest")
    b.setColor(0x6a7425, true)
    b.setLeafColor(0x7da225)
    b.creatures.setLen(0)
    b.creatures.add initMobSpawnerData(EntityType(0x1312), 20, 2, 4, nil, nil, false)
    return b
  if self.id == Biome.birchForest.id or self.id == Biome.birchForestHills.id:
    return newMutatedBirchForest(id, self)
  newMutatedBiome(id, self)

proc destruct(self: ForestBiome) {.impl: "forestbiome_destruct".} =
  discard
