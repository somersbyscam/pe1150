import api

proc construct(self: MinecraftOptionValue, game: MinecraftGame) {.impl: "minecraftoptionvalue_construct".} =
  self.game = game

const
  levelsLow = @[5'i32, 6, 8, 10, 12, 14, 16]
  levelsMid = @[5'i32, 8, 10, 12, 14, 16, 20]
  levelsHigh = @[5'i32, 8, 10, 12, 18, 24, 30]
  levelsHigher = @[5'i32, 8, 16, 20, 24, 32, 40, 48]
  levelsTop = @[5'i32, 8, 16, 24, 32, 40, 48, 56]
  levelsMax = @[5'i32, 8, 16, 32, 40, 48, 52, 60]
  levelsSmallFallback = @[5'i32, 8, 10, 12, 14, 18, 22]
  levelsSmallHigh = @[5'i32, 8, 10, 12, 14, 18, 22]
  levelsSmallMid = @[5'i32, 6, 8, 10, 12, 14]
  levelsSmallLow = @[4'i32, 5, 6]
  levelsSmallMin = @[4'i32, 5, 6]
  levelsPlatform1 = @[4'i32, 5, 6, 7]
  levelsPlatform2 = @[8'i32, 10, 12, 14, 16, 18]

proc getRenderDistanceLevels(self: MinecraftOptionValue): seq[int32] {.impl: "minecraftoptionvalue_getRenderDistanceLevels".} =
  let adapter = MceRenderDevice.instance[].getDeviceInformation()[].getAdapterDescription()
  let avail = uint64(AppPlatform.singleton().getAvailableMemory())
  var limit = (uint64(adapter.unk24) shl 32) or uint64(adapter.unk20)
  var chosen = 0'u64
  if limit == 0:
    limit = uint64(adapter.unk14 shr 1)
  if limit != 0:
    chosen = limit
    if limit >= avail:
      chosen = avail
  if chosen == 0:
    if avail <= 0xf3c00000'u64:
      if avail < 0x76c00001'u64:
        if avail < 0x1ea00001'u64:
          if avail < 0xe600001'u64:
            return levelsSmallMin
          return levelsSmallLow
        return levelsSmallMid
      return levelsSmallHigh
    return levelsSmallFallback
  if AppPlatform.singleton().getPlatformType() == 2:
    return levelsPlatform2
  if chosen <= 0xe1000000'u64:
    if chosen < 0x70800001'u64:
      if chosen < 0x51400001'u64:
        if chosen < 0x38400001'u64:
          if chosen < 0x1c200001'u64:
            return levelsLow
          return levelsMid
        return levelsHigh
      return levelsHigher
    return levelsTop
  levelsMax

proc getVRRenderDistanceLevels(self: MinecraftOptionValue): seq[int32] {.impl: "minecraftoptionvalue_getVRRenderDistanceLevels".} =
  if AppPlatform.singleton().getPlatformType() == 1:
    return levelsPlatform1
  var levels = self.getRenderDistanceLevels()
  for v in levels.mitems:
    v = ftoi(float32(v) * 0.5'f32)
  if levels[0] < 3:
    result = @[3'i32]
    for v in levels:
      if 3 < v:
        result.add v
  else:
    result = levels

proc getDefaultVRRenderDistanceLevel(self: MinecraftOptionValue): int32 {.impl: "minecraftoptionvalue_getDefaultVRRenderDistanceLevel".} =
  2

proc getDefaultRenderDistanceLevel(self: MinecraftOptionValue): int32 {.impl: "minecraftoptionvalue_getDefaultRenderDistanceLevel".} =
  2

proc getDefaultVRTexelAA(self: MinecraftOptionValue): bool {.impl: "minecraftoptionvalue_getDefaultVRTexelAA".} =
  true

proc getDefaultTexelAA(self: MinecraftOptionValue): bool {.impl: "minecraftoptionvalue_getDefaultTexelAA".} =
  AppPlatform.singleton().getPlatformType() == 2

proc getDefaultVRMSAA(self: MinecraftOptionValue): int32 {.impl: "minecraftoptionvalue_getDefaultVRMSAA".} =
  if AppPlatform.singleton().getPlatformType() == 1: 4 else: 2

proc getDefaultMSAA(self: MinecraftOptionValue): int32 {.impl: "minecraftoptionvalue_getDefaultMSAA".} =
  if AppPlatform.singleton().getPlatformType() != 1: 4 else: 1

proc getSupportedMSAAValues(self: MinecraftOptionValue, vr: bool): seq[int32] {.impl: "minecraftoptionvalue_getSupportedMSAAValues".} =
  let adapter = MceRenderDevice.instance[].getDeviceInformation()[].getAdapterDescription()
  var levels: seq[MceSampleDescription] = @[]
  MceRenderDevice.instance[].getMultisampleQualityLevels(MceRendererSettings.instance.format, levels)
  for level in levels:
    if not vr:
      result.add level.count
    elif level.count < 5:
      result.add level.count
    elif cast[int32](adapter.unk18) < 0:
      result.add level.count
  if result.len == 0:
    result.add 1

proc setMSAAValue(self: MinecraftOptionValue, value: int32) {.impl: "minecraftoptionvalue_setMSAAValue".} =
  var v = value
  let mag = cast[uint32](absw(value))
  if ((mag - 1) and mag) != 0:
    var top = 0'u32
    if value != 0:
      var rest = cast[uint32](value)
      while true:
        top = rest
        let low = (0'u32 - top) and top
        rest = low xor top
        if low == top:
          break
    let up = cast[int32](top * 2) -% value
    let down = value -% cast[int32](top)
    v = cast[int32](top * 2)
    if down <= up:
      v = cast[int32](top)
  let settings = MceRendererSettings.instance
  settings.sampleDescription.count = v
  settings.sampleDescription = MceRenderDevice.instance[].getClosestSupportedSampleDescription(settings.format, settings.sampleDescription)

proc setTexelAA(self: MinecraftOptionValue, value: bool) {.impl: "minecraftoptionvalue_setTexelAA".} =
  MceRendererSettings.instance.unk31 = value

proc destruct(self: MinecraftOptionValue) {.impl: "minecraftoptionvalue_destruct".} =
  discard
