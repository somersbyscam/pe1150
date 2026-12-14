import gamemath
import api

proc construct(self: var Seasons, dimension: Dimension) {.impl: "seasons_construct".} =
  self.dimension = dimension
  self.snowNoise = initPerlinSimplexNoise(0x15cf0'u32, 5)

proc destruct(self: var Seasons) {.impl: "seasons_destruct".} =
  discard

proc clampSnow(value: float32, lo: float32, hi: float32): float32 =
  let lifted = if value > lo: value else: lo
  if hi < value: hi else: lifted

proc clampFoliage(value: float32): float32 =
  let lifted = if value > 0.0'f32: value else: 0.0'f32
  if 1.0'f32 < value: 1.0'f32 else: lifted

proc tick(self: var Seasons) {.impl: "seasons_tick".} =
  if not self.dimension.getLevel().getGameRules().getBool(GameRules.DO_WEATHER_CYCLE):
    return
  let weather = self.dimension.getWeather()
  let threshold = Biome.RAIN_TEMP_THRESHOLD
  for i in 0 ..< 0x100:
    let biome = Biome.getBiome(int32(i))
    if biome == nil:
      continue
    var snow: float32
    var foliage: float32
    if not weather.isRaining():
      biome.snowAccumulation = clampSnow(biome.snowAccumulation + -5.0000002374872565e-05'f32, biome.minSnowLevel, biome.maxSnowLevel)
      foliage = biome.foliageSnow + -0.001999999862164259'f32
    else:
      let temperature = biome.temperature
      let rainFirst = weather.getRainLevel(0.0'f32)
      let downfall = biome.downfall
      var lane0: float32
      var lane1: float32
      if threshold >= temperature:
        let rainSecond = weather.getRainLevel(0.0'f32)
        lane0 = downfall * (rainSecond * 0.03999999910593033'f32)
        lane1 = downfall * (rainFirst * 0.0010000000474974513'f32)
      else:
        let gap = threshold - temperature
        let rainSecond = weather.getRainLevel(0.0'f32)
        lane0 = (downfall * rainSecond) * (gap * 0.07999999821186066'f32)
        lane1 = (downfall * rainFirst) * (gap * 0.0020000000949949026'f32)
      biome.snowAccumulation = clampSnow(lane1 * 0.05000000074505806'f32 + biome.snowAccumulation, biome.minSnowLevel, biome.maxSnowLevel)
      foliage = lane0 * 0.05000000074505806'f32 + biome.foliageSnow
    biome.foliageSnow = clampFoliage(foliage)

proc postProcess(self: var Seasons, chunk: LevelChunk, region: BlockSource, pos: ChunkPos) {.impl: "seasons_postProcess".} =
  var saved: seq[DirtyTicksCounter] = @[]
  for i in 0 ..< int(chunk.subChunkCount):
    saved.add chunk.subChunks[i][].dirtyTicksCounter
  let weather = region.getDimension2().getWeather()
  let origin = initBlockPos(pos, 0)
  let threshold = Biome.RAIN_TEMP_THRESHOLD
  var z = origin.z
  while true:
    var x = origin.x
    while x <= origin.x + 0xf:
      var p = BlockPos(x: x, y: 0, z: z)
      var local = initChunkBlockPos(p)
      p = chunk.getTopRainBlockPos(local)
      local.y = 0
      let biome = chunk.getBiome(local)
      if not (0.0'f32 >= biome.maxSnowLevel) and biome.temperature < threshold and
          weather.canPlaceTopSnow(region, p, true, false, nil):
        let n = self.snowNoise.getValue(initVec3(p))
        let scaled = ceil(float32(ftoi(biome.minSnowLevel * 8.0'f32)) * ((n + 26.0'f32) * 0.01923076994717121'f32 + -0.17000000178813934'f32))
        var depth = ftoi(scaled)
        for face in FacingPlane.HORIZONTAL:
          let around = region.getTopRainBlockPos(p.relative(face, 1))
          if around.y > p.y:
            inc depth
          else:
            depth = depth - int32(depth > 1 and around.y < p.y)
        let limit = ftoi(biome.maxSnowLevel * 8.0'f32)
        if depth < 0:
          depth = 0
        if limit < 0:
          depth = limit
        weather.rebuildTopSnowToDepth(region, p, depth)
      let lastX = p.x
      x = lastX + 1
      if lastX >= origin.x + 0xf:
        break
    if z >= origin.z + 0xf:
      break
    inc z
  let keep = min(saved.len, int(chunk.subChunkCount))
  for i in 0 ..< keep:
    chunk.subChunks[i][].dirtyTicksCounter = saved[i]
