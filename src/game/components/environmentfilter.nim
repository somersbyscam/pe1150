import api
import game/components/componentstypes
import game/commands/commandstypes

func altitudeGreater(p: EnvironmentFilterParams): int16 =
  cast[int16](uint16(cast[uint32](p.unk8) and 0xffff))

func altitudeLess(p: EnvironmentFilterParams): int16 =
  cast[int16](uint16(cast[uint32](p.unk8) shr 16))

func floorTrunc(v: float32): int32 =
  result = truncInt32(v)
  if float32(result) > v:
    result = result -% 1

proc canSeeSkyAt(entity: Entity): bool =
  let pos = entity.getPos()
  let region = entity.getRegion()
  region.canSeeSky(floorTrunc(pos.x), floorTrunc(pos.y), floorTrunc(pos.z))

proc matchBiome(entity: Entity, params: EnvironmentFilterParams): bool =
  let region = entity.getRegion()
  let biome = region.getBiome(initBlockPos(entity.getPos()))
  for name in params.biomes:
    if name == "snow_covered":
      if not biome.isSnowCovered():
        return false
    elif name == "humid":
      if not biome.isHumid():
        return false
    elif name in EnvironmentFilter.biomeNames:
      let wanted = EnvironmentFilter.biomeNames.getOrDefault(name)
      if int32(biome.getBiomeType()) != int32(wanted):
        return false
  true

proc matchCondition(entity: Entity, condition: int32, params: EnvironmentFilterParams): bool =
  case condition
  of 1: not canSeeSkyAt(entity)
  of 2: canSeeSkyAt(entity)
  of 3: entity.getRegion().getDimensionConst().isDay()
  of 4: not entity.getRegion().getDimensionConst().isDay()
  of 5: not (entity.getBrightness(1'f32) >= params.unk4)
  of 6: entity.getBrightness(1'f32) > params.unk0
  of 7:
    let y = truncInt32(entity.getPos().y)
    int32(cast[int16](uint16(cast[uint32](y) and 0xffff))) < int32(altitudeLess(params))
  of 8:
    let y = truncInt32(entity.getPos().y)
    int32(cast[int16](uint16(cast[uint32](y) and 0xffff))) > int32(altitudeGreater(params))
  else: matchBiome(entity, params)

proc destruct(self: var EnvironmentFilter) {.impl: "environmentfilter_destruct".} = discard

proc assign(self: var EnvironmentFilter, other: var EnvironmentFilter) {.impl: "environmentfilter_assign".} =
  self = move(other)

proc matchCriteria(self: EnvironmentFilter, entity: Entity): bool {.impl: "environmentfilter_matchCriteria".} =
  if self.hasEvery and self.everyMask != 0:
    var passed = 0x3ff'u32
    for bit in 1'i32 .. 9'i32:
      if ((self.everyMask shr uint32(bit)) and 1) != 0:
        if matchCondition(entity, bit, self.every):
          passed = passed or (1'u32 shl uint32(bit))
        else:
          passed = passed and not (1'u32 shl uint32(bit))
    if passed != 0x3ff'u32:
      return false
  if not self.hasAny or self.anyMask == 0:
    return true
  var passed = 0'u32
  for bit in 1'i32 .. 9'i32:
    if ((self.anyMask shr uint32(bit)) and 1) != 0:
      if matchCondition(entity, bit, self.any):
        passed = passed or (1'u32 shl uint32(bit))
      else:
        passed = passed and not (1'u32 shl uint32(bit))
  passed != 0

proc initConditions(T: typedesc[EnvironmentFilter], parser: ParserInterface) {.impl: "environmentfilter_initConditions".} =
  template condition(name: cstring, value: int32) =
    parser.addEnvironmentFilterCondition(EnvironmentFilter.conditions, name, EnvironmentCondition(value), "")
  template biome(name: cstring, value: int32) =
    parser.addBiomeName(EnvironmentFilter.biomeNames, name, BiomeBiomeType(value), "")
  condition("underground", 1)
  condition("surface", 2)
  condition("day", 3)
  condition("night", 4)
  condition("brightness_less", 5)
  condition("brightness_greater", 6)
  condition("altitude_less", 7)
  condition("altitude_greater", 8)
  condition("biome", 9)
  biome("beach", 0)
  biome("desert", 1)
  biome("extreme_hills", 2)
  biome("flat", 3)
  biome("forest", 4)
  biome("the_nether", 5)
  biome("ice", 6)
  biome("jungle", 7)
  biome("mesa", 8)
  biome("mushroom_island", 9)
  biome("ocean", 10)
  biome("plain", 11)
  biome("river", 12)
  biome("savanna", 13)
  biome("stone_beach", 14)
  biome("swamp", 15)
  biome("taiga", 16)
  biome("the_end", 17)

proc parseCondition(params: var EnvironmentFilterParams, mask: var uint32, json: JsonValue) =
  var name = json.asString("")
  let colon = name.find(':')
  if colon != -1:
    let value = name.substr(colon + 1)
    name = name.substr(0, colon - 1)
    if name == "brightness_greater":
      params.unk0 = float32(cStrtod(jsonCStr(value)))
    elif name == "brightness_less":
      params.unk4 = float32(cStrtod(jsonCStr(value)))
    elif name == "altitude_greater":
      var v = altitudeGreater(params)
      discard Util.toInt(jsonCStr(value), v)
      params.unk8 = cast[int32]((cast[uint32](params.unk8) and 0xffff0000'u32) or uint32(cast[uint16](v)))
    elif name == "altitude_less":
      var v = altitudeLess(params)
      discard Util.toInt(jsonCStr(value), v)
      params.unk8 = cast[int32]((cast[uint32](params.unk8) and 0xffff'u32) or (uint32(cast[uint16](v)) shl 16))
    elif name == "biome":
      params.biomes.add value
  if name notin EnvironmentFilter.conditions:
    JsonUtil.warningMessage("Environment filter condition: " & name & " not found.")
    return
  let condition = int32(EnvironmentFilter.conditions.getOrDefault(name))

  if condition != 0:
    mask = mask or (1'u32 shl uint32(condition))

proc parse(self: var EnvironmentFilter, json: JsonValue, op: EnvironmentFilterOperation): var EnvironmentFilter {.impl: "environmentfilter_parse".} =
  let every = (int32(op) and 0xff) == 0
  self = EnvironmentFilter()
  self.every.unk4 = 1'f32
  self.every.unk8 = 0x1000000
  self.any.unk4 = 1'f32
  self.any.unk8 = 0x1000000
  if every:
    self.hasEvery = true
  else:
    self.hasAny = true
  if json.isArray():
    for element in json:
      if every:
        parseCondition(self.every, self.everyMask, element)
      else:
        parseCondition(self.any, self.anyMask, element)
  elif json.isString():
    if every:
      parseCondition(self.every, self.everyMask, json)
    else:
      parseCondition(self.any, self.anyMask, json)
  self
