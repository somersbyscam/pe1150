import api

proc getDefaultLayers(T: typedesc[Layer], seed: int64, biomeLayer: var Layer, zoomedLayer: var Layer, generator: GeneratorType) {.impl: "layer_getDefaultLayers".} =
  var base: Layer = newIslandLayer(1)
  base = newFuzzyZoomLayer(2000, base)
  base = newAddIslandLayer(1, base)
  base = newZoomLayer(2001, base)
  base = newAddIslandLayer(2, base)
  base = newAddIslandLayer(50, base)
  base = newAddIslandLayer(70, base)
  base = newRemoveTooMuchOceanLayer(2, base)
  base = newAddSnowLayer(2, base)
  base = newAddIslandLayer(3, base)
  base = newAddEdgeLayer(2, base, AddEdgeLayerMode(0))
  base = newAddEdgeLayer(2, base, AddEdgeLayerMode(1))
  base = newAddEdgeLayer(3, base, AddEdgeLayerMode(2))
  base = newZoomLayer(2002, base)
  base = newZoomLayer(2003, base)
  base = newAddIslandLayer(4, base)
  base = newAddMushroomIslandLayer(5, base)
  base = newAddDeepOceanLayer(4, base)
  base = ZoomLayer.zoom(1000, base, 0)
  let zoomCount: int32 = if generator.int32 != 0: 4 else: 2
  var river: Layer = ZoomLayer.zoom(1000, base, 0)
  river = newRiverInitLayer(100, river)
  biomeLayer = base
  biomeLayer = newBiomeInitLayer(200, biomeLayer, generator)
  biomeLayer = ZoomLayer.zoom(1000, biomeLayer, 2)
  biomeLayer = newBiomeEdgeLayer(1000, biomeLayer, generator.int32 == 1)
  var hills: Layer = ZoomLayer.zoom(1000, river, 2)
  biomeLayer = newRegionHillsLayer(1000, biomeLayer, hills)
  river = ZoomLayer.zoom(1000, river, 2)
  river = ZoomLayer.zoom(1000, river, zoomCount)
  river = newRiverLayer(1, river)
  river = newSmoothLayer(1000, river)
  biomeLayer = newRareBiomeSpotLayer(1001, biomeLayer)
  var i: int32 = 0
  while true:
    biomeLayer = newZoomLayer(uint32(i + 1000), biomeLayer)
    if i == 1:
      biomeLayer = newShoreLayer(1000, biomeLayer)
    elif i == 0:
      biomeLayer = newAddIslandLayer(3, biomeLayer)
    inc i
    if zoomCount == i: break
  biomeLayer = newSmoothLayer(1000, biomeLayer)
  biomeLayer = newRiverMixerLayer(100, biomeLayer, river)
  zoomedLayer = newVoronoiZoom(10, biomeLayer)
  biomeLayer.init(seed)
  zoomedLayer.init(seed)

proc destruct(self: Layer) {.impl: "layer_destruct".} =
  discard

proc construct(self: Layer, seedMixup: uint32) {.impl: "layer_construct".} =
  const m = 0x5851f42d4c957f2d'u64
  const a = 0x14057b7ef767814f'u64
  let s = uint64(seedMixup)
  var v = s
  for i in 0 ..< 3:
    v = v * (v * m + a) + s
  self.seedMixup = cast[int64](v)

proc init(self: Layer, seed: int64) {.impl: "layer_init".} =
  const m = 0x5851f42d4c957f2d'u64
  const a = 0x14057b7ef767814f'u64
  self.seed = seed
  if self.parent != nil:
    self.parent.init(seed)
  var v = cast[uint64](self.seed)
  for i in 0 ..< 3:
    v = v * (v * m + a) + cast[uint64](self.seedMixup)
  self.seed = cast[int64](v)

proc initRandom(self: Layer, x: int64, z: int64) {.impl: "layer_initRandom".} =
  const m = 0x5851f42d4c957f2d'u64
  const a = 0x14057b7ef767814f'u64
  var v = cast[uint64](self.seed)
  v = v * (v * m + a) + cast[uint64](x)
  v = v * (v * m + a) + cast[uint64](z)
  v = v * (v * m + a) + cast[uint64](x)
  v = v * (v * m + a) + cast[uint64](z)
  self.rval = cast[int64](v)

proc nextRandom(self: Layer, max: int32): int32 {.impl: "layer_nextRandom".} =
  const m = 0x5851f42d4c957f2d'u64
  const a = 0x14057b7ef767814f'u64
  var r = ashr(self.rval, 24) mod int64(max)
  if r < 0: r += int64(max)
  let v = cast[uint64](self.rval)
  self.rval = cast[int64](v * (v * m + a) + cast[uint64](self.seed))
  int32(r)

proc isSame(T: typedesc[Layer], a: int32, b: int32): bool {.impl: "layer_isSame".} =
  if a == b: return true
  if Biome.mesaRock.id == a or Biome.mesaClearRock.id == a:
    if Biome.mesaRock.id != b:
      return Biome.mesaClearRock.id == b
    return true
  let ba = Biome.getBiome(a)
  let bb = Biome.getBiome(b)
  if ba != nil and bb != nil:
    return ba.isSame(bb)
  false

proc isOcean(T: typedesc[Layer], id: int32): bool {.impl: "layer_isOcean".} =
  Biome.ocean.id == id or Biome.deepOcean.id == id or Biome.frozenOcean.id == id

proc random(self: Layer, values: ptr int32, count: int32): int32 {.impl: "layer_random".} =
  let i = self.nextRandom(count)
  cast[ptr UncheckedArray[int32]](values)[i]

proc modeOrRandom(self: Layer, a: int32, b: int32, c: int32, d: int32): int32 {.impl: "layer_modeOrRandom".} =
  if b == c and c == d: return b
  if a == b and c != d: return a
  if (a == c and a == d) or (a == b and (a == c or a == d)): return a
  if b != d and a == c: return a
  if b != c and a == d: return a
  if (b != c or a == d) and (a == c or b != d):
    if a == b or c != d:
      let vals = [a, b, c, d]
      return vals[self.nextRandom(4)]
    return c
  b
