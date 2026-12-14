import api
import worldcorehelpers

proc construct(self: Weather, dimension: Dimension) {.impl: "weather_construct".} =
  construct(self.noise, 0xb047'u32, 1)
  self.tick = 0
  self.oRainLevel = 0
  self.rainLevel = 0
  self.targetRainLevel = 0
  self.oLightningLevel = 0
  self.lightningLevel = 0
  self.targetLightningLevel = 0
  self.fogLevel = 0
  self.skyFlashTime = 0
  self.dimension = dimension
  dimension.getLevel().addListener(self)
  let data = self.dimension.getLevel().getLevelData()
  self.targetRainLevel = data.getRainLevel()
  self.targetLightningLevel = data.getLightningLevel()

proc setRainLevel(self: Weather, level: float32) {.impl: "weather_setRainLevel".} =
  self.targetRainLevel = level

proc setLightningLevel(self: Weather, level: float32) {.impl: "weather_setLightningLevel".} =
  self.targetLightningLevel = level

proc destruct(self: Weather) {.impl: "weather_destruct".} =
  self.dimension.getLevel().removeListener(self)

proc prepareWeather(self: Weather) {.impl: "weather_prepareWeather".} =
  discard

proc levelEvent(self: Weather, event: LevelEvent, pos: Vec3, data: int32) {.impl: "weather_levelEvent".} =
  case int32(cast[int16](int32(event) and 0xffff))
  of 0xbb9:
    self.targetRainLevel = float32(data) * 1.5259022e-05'f32
  of 0xbba:
    self.targetLightningLevel = float32(data) * 1.5259022e-05'f32
  of 0xbbb:
    self.targetRainLevel = 0
  of 0xbbc:
    self.targetLightningLevel = 0
  else:
    discard

func approach(current, target: float32): float32 =
  var v = target
  if target <= current:
    let cand = current + -0.01'f32
    if not (target >= cand):
      v = cand
  else:
    let cand = current + 0.01'f32
    if not (cand >= target):
      v = cand
  if 1.0'f32 < v:
    return 1.0'f32
  maxss(0.0'f32, v)

proc tick(self: Weather) {.impl: "weather_tick".} =
  if not self.dimension.hasSkylight:
    return
  self.tick = self.tick + 1
  let rain = self.rainLevel
  self.oRainLevel = rain
  let lightning = self.lightningLevel
  self.oLightningLevel = lightning
  self.lightningLevel = approach(lightning, self.targetLightningLevel)
  self.rainLevel = approach(rain, self.targetRainLevel)
  if not self.dimension.getLevel().isClientSide():
    self.serverTick()
    let data = self.dimension.getLevel().getLevelData()
    data.setRainLevel(self.rainLevel)
    data.setLightningLevel(self.lightningLevel)
  if 0 < self.skyFlashTime:
    self.skyFlashTime = self.skyFlashTime - 1

proc serverTick(self: Weather) {.impl: "weather_serverTick".} =
  let level = self.dimension.getLevel()
  let data = level.getLevelData()
  if not level.getGameRules().getBool(GameRules.DO_WEATHER_CYCLE):
    return
  let lightningTime = level.getLevelData().getLightningTime()
  if lightningTime < 2:
    data.setLightningLevel(0.0'f32)
    let r = self.dimension.getLevel().getRandom().genrand_int32()
    data.setLightningTime(cast[int32]((r mod 600'u32) * 0x14'u32 + 6000'u32))
    level.broadcastLevelEvent(LevelEvent(0xbbc), Vec3.ZERO, 0, nil)
    self.targetLightningLevel = 0
  else:
    data.setLightningTime(lightningTime - 1)
  let rainTime = data.getRainTime()
  if rainTime < 2:
    if not data.isRaining():
      let duration = cast[int32](self.dimension.getLevel().getRandom().genrand_int32() mod 12000'u32 + 12000'u32)
      let storm = level.getRandom().genrand_int32()
      let f = float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10)
      if storm mod 10'u32 == 0:
        let lightning = 0.39999998'f32 * f + 0.3'f32
        data.setRainLevel(1.0'f32)
        data.setRainTime(duration)
        data.setLightningLevel(lightning)
        data.setLightningTime(duration)
        level.broadcastLevelEvent(LevelEvent(0xbb9), Vec3.ZERO, 0xffff, nil)
        level.broadcastLevelEvent(LevelEvent(0xbba), Vec3.ZERO, ffloor(f * 26213.998'f32 + 19660.5'f32), nil)
        self.targetRainLevel = 1.0'f32
        self.targetLightningLevel = lightning
      else:
        let rain = 0.5'f32 * f + 0.3'f32
        data.setRainLevel(rain)
        data.setRainTime(duration)
        level.broadcastLevelEvent(LevelEvent(0xbb9), Vec3.ZERO, ffloor(f * 32767.5'f32 + 19660.5'f32), nil)
        self.targetRainLevel = rain
    else:
      data.setRainLevel(0.0'f32)
      let r = self.dimension.getLevel().getRandom().genrand_int32()
      data.setRainTime(cast[int32](r mod 0x29040'u32 + 12000'u32))
      level.broadcastLevelEvent(LevelEvent(0xbbb), Vec3.ZERO, 0, nil)
      self.targetRainLevel = 0
  else:
    data.setRainTime(rainTime - 1)
proc calcLightningCycleTime(self: Weather): int32 {.impl: "weather_calcLightningCycleTime".} =
  let r = self.dimension.getLevel().getRandom().genrand_int32()
  cast[int32]((r mod 600'u32) * 0x14'u32 + 6000'u32)

proc calcRainCycleTime(self: Weather): int32 {.impl: "weather_calcRainCycleTime".} =
  let r = self.dimension.getLevel().getRandom().genrand_int32()
  cast[int32](r mod 0x29040'u32 + 12000'u32)

proc calcRainDuration(self: Weather): int32 {.impl: "weather_calcRainDuration".} =
  let r = self.dimension.getLevel().getRandom().genrand_int32()
  cast[int32](r mod 12000'u32 + 12000'u32)
proc getLightningLevel(self: Weather, a: float32): float32 {.impl: "weather_getLightningLevel".} =
  (self.lightningLevel - self.oLightningLevel) * a + self.oLightningLevel

proc getRainLevel(self: Weather, a: float32): float32 {.impl: "weather_getRainLevel".} =
  (self.rainLevel - self.oRainLevel) * a + self.oRainLevel

proc getFogLevel(self: Weather): float32 {.impl: "weather_getFogLevel".} =
  self.fogLevel

proc setFogLevel(self: Weather, level: float32) {.impl: "weather_setFogLevel".} =
  self.fogLevel = level

proc isLightning(self: Weather): bool {.impl: "weather_isLightning".} =
  not (self.lightningLevel <= 0)

proc isRaining(self: Weather): bool {.impl: "weather_isRaining".} =
  not (self.rainLevel <= 0)

proc isPrecipitatingAt(self: Weather, region: BlockSource, pos: BlockPos): bool {.impl: "weather_isPrecipitatingAt".} =
  let biome = region.getBiome(pos)
  if not biome.rain:
    return false
  if self.rainLevel <= 0.0'f32:
    return false
  if not region.canSeeSky(pos):
    return false
  if pos.y < region.getTopRainBlockPos(pos).y:
    return false
  biome.rain

proc isRainingAt(self: Weather, region: BlockSource, pos: BlockPos): bool {.impl: "weather_isRainingAt".} =
  let biome = region.getBiome(pos)
  if biome.rain and not (0.0'f32 >= self.rainLevel) and region.canSeeSky(pos) and
      region.getTopRainBlockPos(pos).y <= pos.y:
    if not biome.rain:
      return false
    return not region.isSnowTemperature(pos)
  false

proc isSnowingAt(self: Weather, region: BlockSource, pos: BlockPos): bool {.impl: "weather_isSnowingAt".} =
  let biome = region.getBiome(pos)
  if biome.rain and not (0.0'f32 >= self.rainLevel) and region.canSeeSky(pos) and
      region.getTopRainBlockPos(pos).y <= pos.y:
    if not biome.rain:
      return false
    return region.isSnowTemperature(pos)
  false
proc getSkyFlashTime(self: Weather): int32 {.impl: "weather_getSkyFlashTime".} =
  self.skyFlashTime

proc setSkyFlashTime(self: Weather, time: int32) {.impl: "weather_setSkyFlashTime".} =
  self.skyFlashTime = time

proc stop(self: Weather) {.impl: "weather_stop".} =
  let level = self.dimension.getBlockSourceDEPRECATEDUSEPLAYERREGIONINSTEAD().getLevel2()
  if level.getGameRules().getBool(GameRules.DO_WEATHER_CYCLE) and
      (zfNe(self.rainLevel, 0.0'f32) or zfNe(self.lightningLevel, 0.0'f32)):
    self.lightningLevel = 0
    self.oRainLevel = 0
    self.rainLevel = 0
    self.targetRainLevel = 0
    self.oLightningLevel = 0
    self.targetLightningLevel = 0
    self.skyFlashTime = 0
    if not level.isClientSide():
      let data = level.getLevelData()
      data.setLightningLevel(0.0'f32)
      let r1 = self.dimension.getLevel().getRandom().genrand_int32()
      data.setLightningTime(cast[int32]((r1 mod 600'u32) * 0x14'u32 + 6000'u32))
      data.setRainLevel(0.0'f32)
      let r2 = self.dimension.getLevel().getRandom().genrand_int32()
      data.setRainTime(cast[int32](r2 mod 0x29040'u32 + 12000'u32))
      level.broadcastLevelEvent(LevelEvent(0xbbb), Vec3.ZERO, 0, nil)
      level.broadcastLevelEvent(LevelEvent(0xbbc), Vec3.ZERO, 0, nil)
proc snowDepthAt(region: BlockSource, pos: BlockPos, maxLayerDepth: int32): int32 =
  var p = pos
  var n = maxLayerDepth + 1
  while true:
    let id = region.getBlockID(p).value
    var h: int32
    if id == Block.mTopSnow.blockId.value:
      h = TopSnowBlock.dataIDToHeight(region.getData(p))
    else:
      h = 8
      if id != Block.mSnow.blockId.value:
        return
    result = result + h
    dec p.y
    dec n
    if not (0 < n):
      break

proc canPlaceTopSnow(self: Weather, region: BlockSource, pos: BlockPos, fromFallingSnow: bool, checkSnowDepthLevel: bool, newHeightAfterPlacement: ptr int32): bool {.impl: "weather_canPlaceTopSnow".} =
  if not region.isSnowTemperature(pos):
    return false
  if not (brv(region.getBrightnessPair(pos).blk) < 0xc):
    return false
  if fromFallingSnow:
    if pos.y < 0:
      return false
    if int32(region.maxHeight) <= pos.y:
      return false
  let blk = region.getBlock(pos)
  if not blk.isType(Block.mTopSnow):
    if not blk.isType(Block.mAir):
      if not TopSnowBlock.checkIsRecoverableBlock(blk.blockId):
        return false
    let below = BlockPos(x: pos.x, y: pos.y - 1, z: pos.z)
    let support = region.getBlock(below)
    let mat = support.getMaterial()
    if not support.hasProperty(BlockProperty(8)):
      if fromFallingSnow:
        let id = support.blockId.value
        if id == Block.mIce.blockId.value:
          return false
        if id == Block.mPackedIce.blockId.value:
          return false
        if id == Block.mGrassPathBlock.blockId.value:
          return false
      if mat.isType(MaterialType(0)) or not support.isSolid():
        let m2 = support.getMaterial()
        if not m2.isType(MaterialType(7)) and not m2.isType(MaterialType(0x12)) and not m2.isType(MaterialType(1)):
          return false
      if not region.getMaterial(pos.x, pos.y - 1, pos.z).getBlocksMotion():
        return false
    else:
      if TopSnowBlock.dataIDToHeight(region.getData(below)) != TopSnowBlock.MAX_HEIGHT:
        return false
      if checkSnowDepthLevel:
        let maxDepth = ftoi(region.getBiome(pos).maxSnowLevel * 8.0'f32)
        if 0 < maxDepth:
          if maxDepth <= snowDepthAt(region, pos, maxDepth):
            return false
    if not newHeightAfterPlacement.isNil:
      newHeightAfterPlacement[] = 1
    return true
  let height = TopSnowBlock.dataIDToHeight(region.getData(pos))
  if newHeightAfterPlacement.isNil or height != TopSnowBlock.MAX_HEIGHT:
    if checkSnowDepthLevel:
      let maxDepth = ftoi(region.getBiome(pos).maxSnowLevel * 8.0'f32)
      if maxDepth < 1:
        result = true
      else:
        let depth = snowDepthAt(region, pos, maxDepth)
        result = depth < maxDepth
        if maxDepth <= depth:
          return
    else:
      result = true
    if not newHeightAfterPlacement.isNil:
      newHeightAfterPlacement[] = height + 1
      result = true
  else:
    result = false
proc calcSnowBlockDepth(self: Weather, region: BlockSource, pos: BlockPos, maxLayerDepth: int32): int32 {.impl: "weather_calcSnowBlockDepth".} =
  snowDepthAt(region, pos, maxLayerDepth)

proc tryToPlaceTopSnow(self: Weather, region: BlockSource, pos: BlockPos, fromFallingSnow: bool, fillLowerNeighborsFirst: bool): bool {.impl: "weather_tryToPlaceTopSnow".} =
  if not self.dimension.getLevel().getGameRules().getBool(GameRules.DO_WEATHER_CYCLE):
    return false
  var height = 0'i32
  let can = self.canPlaceTopSnow(region, pos, fromFallingSnow, true, addr height)
  if fillLowerNeighborsFirst:
    var best = height
    let half = height div 2
    var target = pos
    var nh: int32
    var n = pos.neighbor(2)
    if self.canPlaceTopSnow(region, n, fromFallingSnow, true, addr nh) and nh < height and
        (region.checkIsTopRainBlockPos(n) or nh < half):
      target = n
      best = nh
    n = pos.neighbor(3)
    if self.canPlaceTopSnow(region, n, fromFallingSnow, true, addr nh) and nh < best and
        (region.checkIsTopRainBlockPos(n) or nh < half):
      target = n
    if target.x != pos.x or target.y != pos.y or target.z != pos.z:
      let data = cast[uint8](TopSnowBlock.buildData(region, target, 1, true) and 0xff)
      discard region.setBlockAndData(target, FullBlock(id: Block.mTopSnow.blockId, data: data), 2, nil)
      return true
  if not can:
    return false
  let data = cast[uint8](TopSnowBlock.buildData(region, pos, 1, true) and 0xff)
  discard region.setBlockAndData(pos, FullBlock(id: Block.mTopSnow.blockId, data: data), 2, nil)
  true
proc rebuildTopSnowToDepth(self: Weather, region: BlockSource, pos: BlockPos, depth: int32) {.impl: "weather_rebuildTopSnowToDepth".} =
  var top = pos.y
  var id = region.getBlockID(pos.x, top, pos.z)
  while id.value != BlockID.AIR.value:
    inc top
    id = region.getBlockID(pos.x, top, pos.z)
  var p = BlockPos(x: pos.x, y: top - 1, z: pos.z)
  id = region.getBlockID(p)
  var snowBlocks = 0'i32
  while id.hasProperty(BlockProperty(0x2008)):
    if id.value == Block.mSnow.blockId.value:
      inc snowBlocks
    dec p.y
    id = region.getBlockID(p)
  if not id.hasProperty(BlockProperty(0x2008)):
    if not TopSnowBlock.checkIsRecoverableBlock(id):
      inc p.y
  while 0 < snowBlocks:
    discard region.setBlockAndData(p, FullBlock(id: Block.mSnow.blockId, data: 0), 2, nil)
    inc p.y
    dec snowBlocks
  var left = depth
  if 0 < left:
    while true:
      let layer = if 8 < left: 8'i32 else: left
      let data = cast[uint8](TopSnowBlock.buildData(region, p, layer, false) and 0xff)
      discard region.setBlockAndData(p, FullBlock(id: Block.mTopSnow.blockId, data: data), 2, nil)
      inc p.y
      let rest = left - layer
      let more = layer <= left
      left = rest
      if not (rest != 0 and more):
        break
  while p.y < top:
    discard region.setBlockAndData(p, FullBlock.AIR, 2, nil)
    inc p.y
