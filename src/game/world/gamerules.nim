import api

proc newRulesPacket(): GameRulesChangedPacket =
  GameRulesChangedPacket(unk4: 2, unk8: 1)

proc getRules(self: GameRules): ptr HashMap[string, GameRule] {.impl: "gamerules_getRules".} =
  unsafeAddr self.rules

proc getRule(self: GameRules, name: string): ptr GameRule {.impl: "gamerules_getRule".} =
  let rules = unsafeAddr self.rules
  rules[].getPtr(name)

proc construct(self: var GameRules) {.impl: "gamerules_construct".} =
  self.rules = initHashMap[string, GameRule](10)
  self.registerRules()

proc registerRules(self: var GameRules) {.impl: "gamerules_registerRules".} =
  self.rules.emplace(GameRules.COMMAND_BLOCK_OUTPUT, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_DAYLIGHT_CYCLE, initGameRule(true, true, true))
  self.rules.emplace(GameRules.DO_ENTITY_DROPS, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_FIRE_TICK, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_MOB_LOOT, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_MOB_SPAWNING, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_TILE_DROPS, initGameRule(true, false, true))
  self.rules.emplace(GameRules.DO_WEATHER_CYCLE, initGameRule(true, true, true))
  self.rules.emplace(GameRules.DROWNING_DAMAGE, initGameRule(true, true, true))
  self.rules.emplace(GameRules.FALL_DAMAGE, initGameRule(true, true, true))
  self.rules.emplace(GameRules.FIRE_DAMAGE, initGameRule(true, true, true))
  self.rules.emplace(GameRules.KEEP_INVENTORY, initGameRule(false, true, true))
  self.rules.emplace(GameRules.MOB_GRIEFING, initGameRule(true, true, true))
  self.rules.emplace(GameRules.PVP, initGameRule(true, true, true))
  self.rules.emplace(GameRules.SEND_COMMAND_FEEDBACK, initGameRule(true, true, true))

proc createAllGameRulesPacket(self: GameRules): GameRulesChangedPacket {.impl: "gamerules_createAllGameRulesPacket".} =
  result = newRulesPacket()
  for name, rule in self.rules.pairs:
    result.data.addRule(name, rule)

proc deserializeRules(self: var GameRules, data: GameRulesChangedPacketData) {.impl: "gamerules_deserializeRules".} =
  for named in data.rules:
    let rule = self.rules.getPtr(named.name)
    if rule == nil:
      continue
    case named.rule.kind
    of GameRuleType.Float: rule.value.floatVal = named.rule.value.floatVal
    of GameRuleType.Int: rule.value.intVal = named.rule.value.intVal
    of GameRuleType.Bool: rule.value.boolVal = named.rule.value.boolVal
    else: discard

proc setRule(self: var GameRules, name: string, value: bool, returnPacket: bool): GameRulesChangedPacket {.impl: "gamerules_setRule".} =
  let rule = self.rules.getPtr(name)
  if rule == nil:
    return nil
  rule.value.boolVal = value
  if not returnPacket or not rule.syncToClients:
    return nil
  result = newRulesPacket()
  result.data.addRule(name, rule[])

proc setRule(self: var GameRules, name: string, value: int32, returnPacket: bool): GameRulesChangedPacket {.impl: "gamerules_setRuleV2".} =
  let rule = self.rules.getPtr(name)
  if rule == nil:
    return nil
  rule.value.intVal = value
  if not returnPacket or not rule.syncToClients:
    return nil
  result = newRulesPacket()
  result.data.addRule(name, rule[])

proc setRule(self: var GameRules, name: string, value: float32, returnPacket: bool): GameRulesChangedPacket {.impl: "gamerules_setRuleV3".} =
  let rule = self.rules.getPtr(name)
  if rule == nil:
    return nil
  rule.value.floatVal = value
  if not returnPacket or not rule.syncToClients:
    return nil
  result = newRulesPacket()
  result.data.addRule(name, rule[])

proc registerRule(self: var GameRules, name: string, value: bool, syncToClients: bool, save: bool) {.impl: "gamerules_registerRule".} =
  self.rules.emplace(name, initGameRule(value, syncToClients, save))

proc registerRule(self: var GameRules, name: string, value: int32, syncToClients: bool, save: bool) {.impl: "gamerules_registerRuleV2".} =
  self.rules.emplace(name, initGameRule(value, syncToClients, save))

proc registerRule(self: var GameRules, name: string, value: float32, syncToClients: bool, save: bool) {.impl: "gamerules_registerRuleV3".} =
  self.rules.emplace(name, initGameRule(value, syncToClients, save))

proc setRule(self: var GameRules, name: string, value: GameRuleValue, kind: GameRuleType, returnPacket: bool): GameRulesChangedPacket {.impl: "gamerules_setRuleV4".} =
  let rule = self.rules.getPtr(name)
  if rule != nil:
    case kind
    of GameRuleType.Float, GameRuleType.Int: rule.value.intVal = value.intVal
    of GameRuleType.Bool: rule.value.boolVal = value.boolVal
    else: discard
    if returnPacket and rule.syncToClients:
      result = newRulesPacket()
      result.data.addRule(name, rule[])

proc createPacket(self: GameRules, name: string, rule: GameRule): GameRulesChangedPacket {.impl: "gamerules_createPacket".} =
  if not rule.syncToClients:
    return nil
  result = newRulesPacket()
  result.data.addRule(name, rule)

proc getBool(self: GameRules, name: string): bool {.impl: "gamerules_getBool".} =
  self.rules.getOrDefault(name).value.boolVal

proc getInt(self: GameRules, name: string): int32 {.impl: "gamerules_getInt".} =
  self.rules.getOrDefault(name).value.intVal

proc getFloat(self: GameRules, name: string): float32 {.impl: "gamerules_getFloat".} =
  self.rules.getOrDefault(name).value.floatVal

proc hasRule(self: GameRules, name: string): bool {.impl: "gamerules_hasRule".} =
  name in self.rules

proc setTagData(self: GameRules, tag: CompoundTag) {.impl: "gamerules_setTagData".} =
  for name, rule in self.rules.pairs:
    case rule.kind
    of GameRuleType.Float: tag.putFloat(name, rule.value.floatVal)
    of GameRuleType.Int: tag.putInt(name, rule.value.intVal)
    of GameRuleType.Bool: tag.putBoolean(name, rule.value.boolVal)
    else: discard

proc getTagData(self: var GameRules, tag: CompoundTag) {.impl: "gamerules_getTagData".} =
  for name, rule in self.rules.mpairs:
    if tag.contains(name):
      case rule.kind
      of GameRuleType.Float: rule.value.floatVal = tag.getFloat(name)
      of GameRuleType.Int: rule.value.intVal = tag.getInt(name)
      of GameRuleType.Bool: rule.value.boolVal = tag.getBoolean(name)
      else: discard

proc registerEDURules(self: var GameRules) {.impl: "gamerules_registerEDURules".} =
  self.rules.emplace(GameRules.GLOBAL_MUTE, initGameRule(false, true, false))
  self.rules.emplace(GameRules.ALLOW_DESTRUCTIVE_OBJECTS, initGameRule(true, true, true))
  self.rules.emplace(GameRules.ALLOW_MOBS, initGameRule(true, true, true))
