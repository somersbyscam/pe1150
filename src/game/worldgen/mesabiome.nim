import gamemath
import api
import game/worldgen/worldgentypes

template blk(x: untyped): Block = x

proc rintf(x: float32): float32 =
  let r = floor(x)
  let d = x - r
  if d < 0.5'f32: r
  elif d > 0.5'f32: r + 1.0'f32
  elif (ftoi64(r) and 1) == 0: r
  else: r + 1.0'f32

proc setNibble(blocks: var BlockVolume, idx: int, v: uint8) =
  let nib = volData(blocks)
  let cur = nib[idx shr 1]
  if (idx and 1) == 0:
    nib[idx shr 1] = (cur and 0xf0) or (v and 0x0f)
  else:
    nib[idx shr 1] = (cur and 0x0f) or cast[uint8]((uint32(v) shl 4) and 0xff)

proc construct(self: MesaBiome, id: int32, brycePillars: bool, hasForest: bool) {.impl: "mesabiome_construct".} =
  let dec = MesaBiomeDecorator()
  construct(BiomeDecorator(dec))
  construct(Biome(self), id, BiomeBiomeType(8), dec)
  self.brycePillars = brycePillars
  self.hasForest = hasForest
  self.setNoRain()
  self.setTemperatureAndDownfall(2.0, 0.0)
  self.creatures.setLen(0)
  self.topBlock = FullBlock(id: blk(Block.mSand).blockId, data: 1)
  self.fillerBlock.id = blk(Block.mHardenedClay).blockId
  let d = self.decorator
  d.treeCount = -999.0
  d.deadBushCount = 20
  d.reedsCount = 3
  d.cactusCount = 5
  d.flowerCount = 0
  if hasForest:
    d.treeCount = 5.0

proc getTreeFeature(self: MesaBiome, random: ptr Random): Feature {.impl: "mesabiome_getTreeFeature".} =
  self.decorator.oakFeature

proc getFoliageColor(self: MesaBiome): int32 {.impl: "mesabiome_getFoliageColor".} =
  cast[int32](0xffaea42a'u32)

proc getMapFoliageColor(self: MesaBiome): int32 {.impl: "mesabiome_getMapFoliageColor".} =
  self.getFoliageColor()

proc getGrassColor(self: MesaBiome, pos: BlockPos): int32 {.impl: "mesabiome_getGrassColor".} =
  cast[int32](0xff90814d'u32)

proc getMapGrassColor(self: MesaBiome, pos: BlockPos): int32 {.impl: "mesabiome_getMapGrassColor".} =
  self.getGrassColor(pos)

proc refreshBiome(self: MesaBiome, seed: uint32) {.impl: "mesabiome_refreshBiome".} =
  self.generateBands(seed)
  var rng: Random
  rng.setSeed(seed)
  self.pillarNoise = initPerlinSimplexNoise(rng, 4)
  self.pillarRoofNoise = initPerlinSimplexNoise(rng, 1)

proc generateBands(self: MesaBiome, seed: uint32) {.impl: "mesabiome_generateBands".} =
  for i in 0 ..< 64:
    self.clayBands[i] = 0x10
  var rng: Random
  rng.setSeed(seed)
  self.clayBandsOffsetNoise = initPerlinSimplexNoise(rng, 1)
  var r = rng.genrand_int32()
  var i = 0'i32
  while true:
    i = i + 1 + cast[int32](r mod 5)
    if i < 0x40:
      self.clayBands[i] = 1
    i = i + 1
    r = rng.genrand_int32()
    if not (i < 0x40): break
  template stripes(color: uint8, extra: uint32) =
    var count = cast[int32](r and 3) + 2
    var j = rng.genrand_int32()
    while true:
      let k = rng.genrand_int32() and 0x3f
      var len = j mod 3 + extra
      if 0x40 - k < len: len = 0x40 - k
      for n in 0'u32 ..< len:
        self.clayBands[int(k + n)] = color
      j = rng.genrand_int32()
      count = count - 1
      if count == 0: break
    r = j
  stripes(4, 1)
  stripes(0xc, 2)
  stripes(0xe, 1)
  var whites = cast[int32](r mod 3) + 3
  i = 0
  while true:
    i = i + 4 + cast[int32](rng.genrand_int32() and 0xf)
    if i < 0x40:
      self.clayBands[i] = 0
      var skip = false
      if 1 < i:
        if (rng.genrand_int32() and 0x8000000'u32) != 0:
          self.clayBands[i - 1] = 8
        if 0x3e < i:
          skip = true
      if not skip:
        if (rng.genrand_int32() and 0x8000000'u32) != 0:
          self.clayBands[i + 1] = 8
    whites = whites - 1
    if whites == 0: break

proc buildSurfaceAt(self: MesaBiome, random: var Random, blocks: var BlockVolume, pos: BlockPos, noise: float32, seaLevel: int16) {.impl: "mesabiome_buildSurfaceAt".} =
  self.placeBedrock(random, blocks, pos)
  var pillar = 0'i32
  if self.brycePillars:
    var v = abs(noise)
    let n1 = self.pillarNoise.getValue(float32(pos.x) * 0.25'f32, 0.25'f32 * float32(pos.z))
    v = minss(v, n1)
    if v > 0.0'f32:
      let n2 = self.pillarRoofNoise.getValue(float32(pos.x) * 0.001953125'f32, float32(pos.z) * 0.001953125'f32)
      let a = v * v * 2.5'f32
      let b = abs(n2) * 50.0'f32
      let ib = ftoi(b)
      var top = float32(ib + (if zfNe(float32(ib), b): 1'i32 else: 0'i32)) + 14.0'f32
      if a <= top:
        top = a
      pillar = ftoi(top + 64.0'f32)
  var cbp: ChunkBlockPos
  construct(cbp, pos)
  let stained = Block.mStainedClay.blockId.value
  let hardened = Block.mHardenedClay.blockId.value
  let stone = Block.mStone.blockId.value
  var fillerId = self.fillerBlock.id.value
  let t = noise * 0.3333333432674408'f32
  let base = 3.0'f32 + t
  let runDepth = ftoi(random.nextFloat() * 0.25'f32 + base)
  let cosv = cos(t * Math.PI)
  let arr = volBlocks(blocks)
  let sea = int32(seaLevel)
  let col = (int(cbp.x) * int(blocks.depth) + int(cbp.z)) * int(blocks.height)
  var y = 0x7f'i32
  var run = -1'i32
  var count = 0'i32
  var topUsed = false
  var topId = stained
  while true:
    let idx = col + int(y)
    var b = arr[idx]
    if b == Block.mBedrock.blockId.value:
      return
    let mat = Block.mBlocks[b].getMaterial()
    if (mat.isType(MaterialType(0)) or mat.isType(MaterialType(5))) and y < pillar:
      arr[idx] = stone
      b = stone
    if count < 0xf:
      if b == 0:
        run = -1
      elif b == stone:
        if run == -1:
          if runDepth < 1:
            topId = 0
            fillerId = b
          elif y < sea - 4 or sea + 1 < y:
            discard
          else:
            topId = stained
            fillerId = self.fillerBlock.id.value
          if topId == 0 and y < sea:
            topId = Block.mStillWater.blockId.value
          run = y - sea
          if run < 0:
            run = 0
          run = run + runDepth
          if y < sea - 1:
            arr[idx] = fillerId
            if fillerId == stained:
              setNibble(blocks, idx, 1)
            topUsed = false
          elif not self.hasForest or y <= runDepth * 2 + 0x56:
            if sea + 3 + runDepth < y:
              var band = 1'u8
              if (cast[uint32](y) and 0xffc0'u32) == 0x40:
                band = 0x10
                if not (cosv > 0.0'f32):
                  band = self.getBand(pos.x, y, pos.z)
              if band < 0x10:
                arr[idx] = stained
                setNibble(blocks, idx, band)
              else:
                arr[idx] = hardened
              topUsed = false
            else:
              arr[idx] = self.topBlock.id.value
              setNibble(blocks, idx, self.topBlock.data)
              topUsed = true
          elif not (cosv > 0.0'f32):
            arr[idx] = Block.mGrass.blockId.value
            topUsed = false
          else:
            arr[idx] = Block.mDirt.blockId.value
            let state = Block.mDirt.getBlockState(BlockStateBlockStates(0x18))
            discard state.getMask()
            setNibble(blocks, idx, cast[uint8]((1'u32 shl ((state.endBit + 1 - state.numBits) and 0x1f)) and 0xff))
            topUsed = false
        elif 0 < run:
          run = run - 1
          if not topUsed:
            let band = self.getBand(pos.x, y, pos.z)
            if band < 0x10:
              arr[idx] = stained
              setNibble(blocks, idx, band)
            else:
              arr[idx] = hardened
          else:
            arr[idx] = stained
            setNibble(blocks, idx, 1)
        count = count + 1
    y = y - 1
    if y < 1:
      return

proc getBand(self: MesaBiome, x: int32, y: int32, z: int32): uint8 {.impl: "mesabiome_getBand".} =
  let n = self.clayBandsOffsetNoise.getValue(float32(x) * 0.001953125'f32, float32(z) * 0.001953125'f32)
  let off = ftoi(rintf(n + n))
  let v = y + 0x40 + off
  self.clayBands[int(v mod 0x40)]

proc createMutatedCopy(self: MesaBiome, id: int32): Biome {.impl: "mesabiome_createMutatedCopy".} =
  let bryce = self.id == Biome.mesa.id
  let b = newMesaBiome(id, bryce, self.hasForest)
  if bryce:
    discard b.setName(self.name & " (Bryce)")
  else:
    b.setDepthAndScale(Biome.HEIGHTS_MOUNTAINS)
    discard b.setName(self.name & " M")
  b.setColor(self.color, true)
  b

proc decorateOres(self: MesaBiomeDecorator, region: BlockSource, random: var Random, origin: BlockPos) {.impl: "mesabiome_decorateOres".} =
  BiomeDecorator_decorateOres(self, region, random, origin)
  self.decorateDepthSpan(region, random, origin, 20, self.ore2c, 32, 80)

proc destruct(self: MesaBiome) {.impl: "mesabiome_destruct".} =
  discard

proc destruct(self: MesaBiomeDecorator) {.impl: "mesabiome_destructV2".} =
  discard
