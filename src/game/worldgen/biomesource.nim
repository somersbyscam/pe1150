import api
import game/worldgen/worldgentypes

proc visualizeTile(x0, z0, width, height, row, col: int32, biomes: ref seq[int32],
    source: ref ThreadLocal_BiomeSource): proc (): bool {.closure, raises: [].} =

  result = proc (): bool {.closure, raises: [].} =
    if biomes == nil or source == nil:
      return true
    var scratch: LayerScratch
    var data = initLayerData(scratch)
    source[].getLocal().zoomedLayer.fillArea(data, col + x0, row + z0, 16, 16)
    for dz in 0'i32 ..< 16:
      for dx in 0'i32 ..< 16:
        let px = dx + col
        let pz = row + dz
        if (pz or px) < 0 or px >= width or pz >= height:
          continue
        let biome = Biome.getBiome(data.at(int(dz * 16 + dx)), Biome.DEFAULT)
        let sum = cast[uint32](x0) + cast[uint32](z0) + cast[uint32](dz) + cast[uint32](dx)
        let color = if ((sum + (sum shr 31)) and 2) != 0: biome.color else: biome.oddColor
        biomes[][int(pz * width + col + dx)] = cast[int32](cast[uint32](color) or 0xff000000'u32)
    true

proc construct(self: BiomeSource, seed: uint32) {.impl: "biomesource_construct".} =
  self.seed = seed

proc construct(self: BiomeSource, seed: uint32, generator: GeneratorType) {.impl: "biomesource_constructV2".} =
  self.seed = seed
  Layer.getDefaultLayers(int64(seed), self.rawLayer, self.zoomedLayer, generator)
  self.spawnBiomes = [Biome.forest.id, Biome.plains.id, Biome.taiga.id, Biome.taigaHills.id,
    Biome.forestHills.id, Biome.jungle.id, Biome.jungleHills.id]

proc fillBiomeData(self: BiomeSource, chunk: LevelChunk, x: int32, z: int32) {.impl: "biomesource_fillBiomeData".} =
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  self.zoomedLayer.fillArea(data, x, z, 16, 16)
  for zz in 0 ..< 16:
    for xx in 0 ..< 16:
      chunk.setBiome(Biome.getBiome(data.at(zz * 16 + xx)), ChunkBlockPos(x: uint8(xx), z: uint8(zz), y: 0))

proc fillRawBiomeData(self: BiomeSource, biomes: ptr Biome, x: int32, z: int32) {.impl: "biomesource_fillRawBiomeData".} =
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  self.rawLayer.fillArea(data, x, z, 10, 10)
  let outp = cast[ptr UncheckedArray[Biome]](biomes)
  for i in 0 ..< 100:
    outp[i] = Biome.getBiome(data.at(i), Biome.DEFAULT)

proc getSpawnPosition(self: BiomeSource): BlockPos {.impl: "biomesource_getSpawnPosition".} =
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  var x = 0'i32
  while true:
    let found = self.findValidSpawnPosition(data, x, 0, result)
    x = x + 0x28
    if found: break

proc isValidSpawn(self: BiomeSource, id: int32): bool {.impl: "biomesource_isValidSpawn".} =
  id in self.spawnBiomes

proc findValidSpawnPosition(self: BiomeSource, data: var LayerData, x: int32, z: int32, outPos: var BlockPos): bool {.impl: "biomesource_findValidSpawnPosition".} =
  self.rawLayer.fillArea(data, x div 4, z div 4, 10, 10)

  for j in 0'i32 ..< 10:
    for i in 0'i32 ..< 10:
      let o = int(j * 10 + i)
      if self.isValidSpawn(data.at(o)) and self.isValidSpawn(data.at(o - 1)) and
          self.isValidSpawn(data.at(o + 1)) and self.isValidSpawn(data.at(o - 10)) and
          self.isValidSpawn(data.at(o + 10)):
        outPos.x = x + i * 4
        outPos.y = 0x7fff
        outPos.z = z + j * 4
        return true
  false

proc debugVisualizeMap(T: typedesc[BiomeSource], x: int32, z: int32, width: int32, height: int32, biomes: ref seq[int32], source: ref ThreadLocal_BiomeSource, group: TaskGroup) {.impl: "biomesource_debugVisualizeMap".} =
  var row = 0'i32
  while row < height:
    var col = 0'i32
    while col < width:
      group.queue(visualizeTile(x - width div 2, z - height div 2, width, height, row, col, biomes, source), nil, 1, -1)
      col = col + 0x10
    row = row + 0x10

proc containsOnly(self: BiomeSource, x: int32, z: int32, radius: int32, allowed: seq[int32]): bool {.impl: "biomesource_containsOnly".} =
  let x0 = ashr(x - radius, 2)
  let z0 = ashr(z - radius, 2)
  let w = (ashr(radius + x, 2) - x0) + 1
  let h = (ashr(radius + z, 2) - z0) + 1
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  self.rawLayer.fillArea(data, x0, z0, w, h)
  let count = h * w
  if count > 0:
    if allowed.len == 0:
      return false
    for i in 0 ..< int(count):
      if data.at(i) notin allowed:
        return false
  true

proc getBiome(self: BiomeSource, x: int32, z: int32): Biome {.impl: "biomesource_getBiome".} =
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  self.zoomedLayer.fillArea(data, x, z, 1, 1)
  Biome.getBiome(data.at(0), Biome.DEFAULT)

proc getBiome(self: BiomeSource, pos: BlockPos): Biome {.impl: "biomesource_getBiomeV2".} =
  self.getBiome(pos.x, pos.z)

proc getBiomeArea(self: BiomeSource, box: BoundingBox, scale: uint32): BiomeSourceBiomeArea {.impl: "biomesource_getBiomeArea".} =
  result.scale = scale
  result.box = box
  let w = cast[uint32](box.x1 - box.x0) div scale
  let h = cast[uint32](box.z1 - box.z0) div scale
  result.width = w
  result.biomes = newSeq[Biome](int(h * w))
  var scratch: LayerScratch
  var data = initLayerData(scratch)
  if h != 0 and w != 0:
    for j in 0'u32 ..< h:
      for i in 0'u32 ..< w:
        self.zoomedLayer.fillArea(data, box.x0 + cast[int32](i * scale), cast[int32](j * scale) + box.z0, 1, 1)
        result.biomes[int(result.width * j + i)] = Biome.getBiome(data.at(0), Biome.DEFAULT)

proc getZoomedLayer(self: BiomeSource): Layer {.impl: "biomesource_getZoomedLayer".} =
  self.zoomedLayer

proc construct(self: var BiomeSourceBiomeArea, box: BoundingBox, scale: uint32, fill: Biome) {.impl: "biomesource_constructV3".} =
  self.scale = scale
  self.box = box
  let w = cast[uint32](box.x1 - box.x0) div scale
  self.width = w
  let count = (cast[uint32](box.z1 - box.z0) div scale) * w
  self.biomes = newSeq[Biome](int(count))
  for i in 0 ..< int(count):
    self.biomes[i] = fill

proc destruct(self: BiomeSource) {.impl: "biomesource_destruct".} =
  discard
