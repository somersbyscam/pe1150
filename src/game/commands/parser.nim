import api
import game/components/componentstypes
import core/util/coreutiljson
from std/strutils import rfind

proc addFilter(self: Parser, a0: var HashMap[string, (string, pointer)], a1: cstring, a2: cstring, a3: pointer, a4: cstring) {.impl: "parser_addFilter".} =
  a0[$a1] = ($a2, a3)

proc addEnvironmentFilterCondition(self: Parser, a0: var HashMap[string, EnvironmentCondition], a1: cstring, a2: EnvironmentCondition, a3: cstring) {.impl: "parser_addEnvironmentFilterCondition".} =
  a0[$a1] = a2

proc addBiomeName(self: Parser, a0: var HashMap[string, BiomeBiomeType], a1: cstring, a2: BiomeBiomeType, a3: cstring) {.impl: "parser_addBiomeName".} =
  a0[$a1] = a2

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: var JsonValue, a2: var DefinitionTrigger, a3: cstring, a4: cstring) {.impl: "parser_parse".} =
  discard Description.parseTrigger(a1, a2, a3)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var MobEffectInstance, a3: cstring, a4: cstring) {.impl: "parser_parseV2".} =
  if a1.isNull() or not a1.isObject():
    a2 = initMobEffectInstance()
    return
  let effect = MobEffect.getByName(a1[$a3].asString(""))
  if effect == nil:
    a2 = initMobEffectInstance()
    return
  let duration = a1["duration"].asFloat(0'f32) * 20'f32
  a2 = initMobEffectInstance(effect.getId(), ftoi(duration), a1["amplifier"].asInt(0), a1["ambient"].asBool(false), a1["visible"].asBool(true))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var int32, a3: cstring, a4: int32, a5: cstring) {.impl: "parser_parseV3".} =
  a2 = a1[$a3].asInt(a4)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var uint32, a3: cstring, a4: var uint32, a5: cstring) {.impl: "parser_parseV4".} =
  a2 = a1[$a3].asUInt(a4)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var float32, a3: cstring, a4: float32, a5: cstring) {.impl: "parser_parseV5".} =
  a2 = a1[$a3].asFloat(a4)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var FloatRange, a3: cstring, a4: cstring) {.impl: "parser_parseV6".} =
  discard a2.parseJson(a1[$a3])

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var Vec3, a3: cstring, a4: var Vec3, a5: cstring) {.impl: "parser_parseV7".} =
  let value = a1[$a3]
  if value.isArray() and not value.isNull():
    a2.x = value[0].asFloat(a4.x)
    a2.y = value[1].asFloat(a4.y)
    a2.z = value[2].asFloat(a4.z)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var bool, a3: cstring, a4: bool, a5: cstring) {.impl: "parser_parseV8".} =
  a2 = a1[$a3].asBool(a4)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var ParticleType, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV9".} =
  a2 = GlobalScope.particleTypeFromString(a1[$a3].asString($a4))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var string, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV10".} =
  a2 = a1[$a3].asString($a4)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var EntityDamageCause, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV11".} =
  a2 = EntityDamageSource.lookupCause(a1[$a3].asString($a4))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var EntityDefinitionIdentifier, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV12".} =
  let name = a1[$a3].asString($a4)
  a2 = initEntityDefinitionIdentifier(GlobalScope.entityTypeResolveAlias(name, EntityTypeNamespaceRules(1)))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var EntityType, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV13".} =
  a2 = GlobalScope.entityTypeFromString(a1[$a3].asString($a4))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var JsonValue, a3: cstring, a4: cstring) {.impl: "parser_parseV14".} =
  a2 = a1[$a3]

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var SortedSet[Unowned[Item]], a3: cstring, a4: cstring) {.impl: "parser_parseV15".} =
  ItemListSerializer.loadJSONSet($a3, a2, a1)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var SortedSet[Unowned[Block]], a3: cstring, a4: cstring) {.impl: "parser_parseV16".} =
  BlockListSerializer.loadJSONSet($a3, a2, a1)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var SortedSet[string], a3: cstring, a4: cstring) {.impl: "parser_parseV17".} =
  discard JsonUtil.parseStrings(a1[$a3], a2)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var seq[string], a3: cstring, a4: cstring) {.impl: "parser_parseV18".} =
  discard JsonUtil.parseStrings(a1[$a3], a2)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var seq[DefinitionFilter], a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV19".} =
  if a1.isMember($a3):
    discard DefinitionFilter.parseFilters(a1[$a3], a2)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var seq[EntityDefinitionIdentifier], a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV20".} =
  let value = a1[$a3]
  if value.isNull():
    return
  if value.isArray():
    for item in value:
      if item.isString():
        a2.add initEntityDefinitionIdentifier(item.asString($a4))
  elif value.isString():
    a2.add initEntityDefinitionIdentifier(value.asString($a4))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var seq[LevelSoundEvent], a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV21".} =
  let value = a1[$a3]
  if value.isNull():
    return
  if value.isArray():
    for item in value:
      if item.isString():
        a2.add GlobalScope.soundEventFromString(item.asString($a4))
  elif value.isString():
    a2.add GlobalScope.soundEventFromString(value.asString($a4))

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var Item, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV22".} =
  a2 = Item.lookupByName(a1[$a3].asString($a4), true)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var ItemDefinition, a3: cstring, a4: cstring, a5: cstring) {.impl: "parser_parseV23".} =
  let text = a1[$a3].asString($a4)
  if text.len == 0:
    return
  a2.id = 0
  a2.aux = 0
  var name = text
  let colon = text.rfind(':')
  if colon < 0:
    a2.aux = 0
  else:
    name = text[0 ..< colon]
    discard Util.toInt(text[colon + 1 .. ^1], a2.aux, 0, 0xff)
  let item = Item.lookupByName(name, true)
  if item != nil:
    a2.id = int32(item.id)
  else:
    let blk = Block.lookupByName(name, true)
    if blk != nil:
      a2.id = int32(blk.blockId.value)

proc parse(self: Parser, a0: ptr DocumentationComponent, a1: JsonValue, a2: var EnvironmentFilter, a3: EnvironmentFilterOperation, a4: cstring, a5: cstring, a6: cstring) {.impl: "parser_parseV24".} =
  var parsed: EnvironmentFilter
  discard parsed.parse(a1[$a4], a3)
  a2 = parsed

proc destruct(self: Parser) {.impl: "parser_destruct".} =
  ParserInterface_destruct(self)
