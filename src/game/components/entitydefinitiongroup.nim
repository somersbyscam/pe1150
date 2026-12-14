import api
import game/components/componentstypes
import core/util/jsontext

proc construct(self: EntityDefinitionGroup, resourcePackManager: ResourcePackManager, unused: bool) {.impl: "entitydefinitiongroup_construct".} =
  self.resourcePackManager = resourcePackManager
  self.mutex = 0
  let parser = Parser()
  ParserInterface.parser = parser
  DefinitionEvent.initConditionPredicates(parser)
  EnvironmentFilter.initConditions(parser)
  self.getResources(parser)
  if ParserInterface.parser == ParserInterface(parser):
    ParserInterface.parser = nil

proc getResources(self: EntityDefinitionGroup, parser: ParserInterface) {.impl: "entitydefinitiongroup_getResources".} =
  let diagnostics = JsonUtilParseHandler.get()
  if not diagnostics[].isParsing():
    diagnostics[].clear()
  let stack = self.resourcePackManager.fullStack.getStack()

  var found: HashMap[string, (string, ResourcePack)]
  for i in countdown(stack.high, 0):
    let pack = stack[i]
    for path in self.resourcePackManager.getResourcesOfGroup(pack, "entities"):
      var content = ""
      discard pack.getResource(path, content)
      if content.len != 0:
        var reader = initJsonReader()
        var root = jsonNull()
        let label = pack.getPackId().asString() & ":" & path
        let parsed = reader.parse(content, root, true)
        JSONReadVerifier.verifyRead(label, reader, parsed)
        let id = root["minecraft:entity"]["components"]["minecraft:identifier"]["id"]
        if not id.isNull and id.isString:
          let name = id.asString("")
          if name.len != 0:
            let entityType = GlobalScope.entityTypeFromString(name)
            if int32(entityType) == 1:
              found.mgetOrPut(name, ("", nil)) = (path, pack)
            else:
              let key = GlobalScope.entityTypeToString(EntityType(entityType), EntityTypeNamespaceRules(1))
              found.mgetOrPut(key, ("", nil)) = (path, pack)
  var node = found.firstNode()
  while node != 0:
    let name = found.nodeKey(node)
    let (path, pack) = found.nodeVal(node)
    var content = ""
    discard pack.getResource(path, content)
    var reader = initJsonReader()
    var root = jsonNull()
    discard reader.parse(content, root, true)
    var marker = initJsonUtilScopeMarker(name)
    let def = newEntityDefinition(name)
    var descriptor: EntityDefinitionDescriptor
    construct(descriptor)
    self.upgradePatchPack(EntityType(GlobalScope.entityTypeFromString(name)), root)
    block:
      let components = root["minecraft:entity"]["components"]
      def.parse(components, descriptor, parser)
    def.descriptor = descriptor
    block:
      let events = root["minecraft:entity"]["events"]
      self.loadEvents(events, def)
    self.definitions[name] = def
    block:
      let groups = root["minecraft:entity"]["component_groups"]
      self.loadTemplates(name, groups, parser)
    destruct(marker)
    node = found.nextNode(node)

proc destruct(self: EntityDefinitionGroup) {.impl: "entitydefinitiongroup_destruct".} =
  for r in self.refs:
    r[].group = nil
    r[].def = nil
  self.templates.clear()
  self.definitions.clear()
  self.refs.clear()

proc loadTemplates(self: EntityDefinitionGroup, name: string, json: JsonValue, parser: ParserInterface) {.impl: "entitydefinitiongroup_loadTemplates".} =
  if json.isNull:
    JsonUtil.debugMessage("Entity has no component groups.")
    return
  for groupName in json.getMemberNames():
    var marker = initJsonUtilScopeMarker(groupName)
    let def = newEntityDefinition(groupName)
    var descriptor: EntityDefinitionDescriptor
    construct(descriptor)
    def.parse(json[groupName], descriptor, parser)
    def.descriptor = move(descriptor)
    self.templates.mgetOrPut(name, EntityDefinitionGroupEDLWrapper()).definitions[groupName] = def
    destruct(marker)

proc loadEvents(self: EntityDefinitionGroup, json: JsonValue, def: EntityDefinition) {.impl: "entitydefinitiongroup_loadEvents".} =
  for name in json.getMemberNames():
    var marker = initJsonUtilScopeMarker(name)
    let ev = DefinitionEventLoader.loadEvent(json[name])
    if ev.unk70 != 3:
      def.events[name] = ev
      def.descriptor.events[name] = ev
    destruct(marker)

proc upgradeJSONObject(json: var JsonValue, value: JsonValue, name: string) =
  if not json.isNull:
    if not json.isMember(name):
      json[name] = value

proc upgradePatchPack(self: EntityDefinitionGroup, entityType: EntityType, json: var JsonValue) {.impl: "entitydefinitiongroup_upgradePatchPack".} =
  block:
    let version = json["minecraft:entity"]["format_version"]
    if not version.isNull and version.isString:
      if version.asString("") == "1.1.0":
        return
  if json["minecraft:entity"].isMember("do_not_upgrade"):
    return
  if json["minecraft:entity"]["components"].isNull:
    return

  template components: untyped = json["minecraft:entity"]["components"]
  template groups: untyped = json["minecraft:entity"]["component_groups"]
  template events: untyped = json["minecraft:entity"]["events"]
  self.removePre11Components(json, components, entityType)
  let t = int32(entityType)

  var stage = -1
  if t > 0x131b:
    if t > 0x40b26:
      if t <= 0x205316:
        if t == 0x110b22 or t == 0x110b2e or t == 0x110b30 or t == 0x40b27 or t == 0x40b37:
          stage = 7
        else:
          return
      elif t <= 0x205319:
        var saddled = ""
        var tamed = ""
        if t == 0x205317:
          saddled = "minecraft:horse_saddled"
          tamed = "minecraft:horse_tamed"
        elif t == 0x205319:
          saddled = "minecraft:mule_saddled"
          tamed = "minecraft:mule_tamed"
        else:
          saddled = "minecraft:donkey_saddled"
          tamed = "minecraft:donkey_tamed"
        if not groups[saddled].isNull:
          upgradeJSONObject(groups[saddled], newJsonObject(), "minecraft:input_ground_controlled")
          upgradeJSONObject(groups[saddled], newJsonObject(), "minecraft:can_power_jump")
        if t == 0x205317:
          self.fixHorseSlots(components["minecraft:equippable"]["slots"])
        else:
          self.fixHorseSlots(groups[tamed]["minecraft:equippable"]["slots"])
        stage = 0
      elif t == 0x215b1a or t == 0x215b1b:
        stage = 4
      else:
        return
    elif t <= 0x10b23:
      if t <= 0x530d:
        if t == 0x131c or t == 0x2311:
          stage = 7
        else:
          return
      elif t == 0x530e:
        stage = 7
      elif t == 0x5316:
        stage = 4
      elif t == 0x8113:
        var navigation = newJsonObject()
        navigation["can_float"] = toJson(true)
        upgradeJSONObject(components, navigation, "minecraft:navigation.float")
        upgradeJSONObject(components, newJsonObject(), "minecraft:can_fly")
        upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
        var wander = newJsonObject()
        wander["xz_dist"] = toJson(10'i32)
        wander["y_dist"] = toJson(7'i32)
        wander["y_offset"] = toJson(-2'i32)
        upgradeJSONObject(components, wander, "minecraft:behavior.float_wander")
        return
      else:
        return
    elif t <= 0x30b2b:
      if t == 0x10b24:
        stage = 7
      elif t == 0x10b34:
        stage = 1
      elif t == 0x30b20:
        stage = 6
      else:
        return
    else:
      if t == 0x30b2c:
        stage = 7
      elif t == 0x30b2f:
        stage = 6
      elif t == 0x40b23:
        var navigation = newJsonObject()
        navigation["can_float"] = toJson(true)
        upgradeJSONObject(components, navigation, "minecraft:navigation.climb")
        upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
        upgradeJSONObject(components, newJsonObject(), "minecraft:jump.static")
        upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")
        return
      else:
        return
  elif t <= 0x314:
    if t <= 0x30e:
      if t == 0x47:
        var explode = newJsonObject()
        explode["fuseLength"] = toJson(0'i32)
        explode["fuseLit"] = toJson(true)
        explode["power"] = toJson(6'i32)
        explode["causesFire"] = toJson(false)
        explode["destroyAffectedByGriefing"] = toJson(true)
        upgradeJSONObject(groups, newJsonObject(), "crystal_exploding")
        upgradeJSONObject(groups["crystal_exploding"], explode, "minecraft:explode")
        var health = newJsonObject()
        health["value"] = toJson(1'i32)
        health["max"] = toJson(1'i32)
        upgradeJSONObject(components, health, "minecraft:health")
        upgradeJSONObject(components, toJson(true), "minecraft:fire_immune")
        var trigger = newJsonObject()
        trigger["event"] = toJson("minecraft:crystal_explode")
        trigger["target"] = toJson("self")
        upgradeJSONObject(components, trigger, "minecraft:on_hurt")
        upgradeJSONObject(events, newJsonObject(), "minecraft:crystal_explode")
        upgradeJSONObject(events["minecraft:crystal_explode"], newJsonObject(), "remove")
        upgradeJSONObject(events["minecraft:crystal_explode"], newJsonObject(), "add")
        upgradeJSONObject(events["minecraft:crystal_explode"]["add"], newJsonArray(), "component_groups")
        events["minecraft:crystal_explode"]["add"]["component_groups"].append toJson("crystal_exploding")

        upgradeJSONObject(components, newJsonObject(), "minecraft:navigation.walk")
        upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
        return
      elif t == 0x13f:
        upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")
        return
      else:
        return
    elif t == 0x30f:
      stage = 2
    elif t == 0x314:
      stage = 5
    else:
      return
  else:
    case t
    of 0xb21, 0xb2b:
      stage = 7
    of 0xb26:
      stage = 5
    of 0xb29:
      var navigation = newJsonObject()
      navigation["can_float"] = toJson(true)
      upgradeJSONObject(components, navigation, "minecraft:navigation.float")
      upgradeJSONObject(components, newJsonObject(), "minecraft:behavior.float_wander")
      upgradeJSONObject(components, newJsonObject(), "minecraft:can_fly")
      return
    of 0xb2a, 0xb25:
      if t == 0xb2a:
        var jump = newJsonObject()
        var delay = newJsonArray()
        delay.resize(2)
        delay[0] = toJson(1.0'f64)
        delay[1] = toJson(3.0'f64)
        jump["jump_delay"] = delay
        upgradeJSONObject(components, jump, "minecraft:movement.jump")
        upgradeJSONObject(groups, newJsonObject(), "minecraft:slime_calm")
        upgradeJSONObject(groups["minecraft:slime_calm"], jump, "minecraft:movement.jump")
        delay[0] = toJson(cast[float64](0x3fd47ae140000000'u64))
        delay[1] = toJson(1.0'f64)
        jump["jump_delay"] = delay
        upgradeJSONObject(groups, newJsonObject(), "minecraft:slime_aggressive")
        upgradeJSONObject(groups["minecraft:slime_aggressive"], jump, "minecraft:movement.jump")

      block:
        var navigation = newJsonObject()
        navigation["can_float"] = toJson(true)
        navigation["avoid_water"] = toJson(true)
        upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
        upgradeJSONObject(components, newJsonObject(), "minecraft:jump.static")
        upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")
        var jump = newJsonObject()
        var delay = newJsonArray()
        delay.resize(2)
        delay[0] = toJson(0.5'f64)
        delay[1] = toJson(1.5'f64)
        jump["jump_delay"] = delay
        upgradeJSONObject(components, jump, "minecraft:movement.jump")
        var trigger = newJsonObject()
        trigger["event"] = toJson("minecraft:become_aggressive")
        trigger["target"] = toJson("self")
        upgradeJSONObject(components, trigger, "minecraft:on_target_acquired")
        trigger["event"] = toJson("minecraft:become_calm")
        trigger["target"] = toJson("self")
        upgradeJSONObject(components, trigger, "minecraft:on_target_escape")
        upgradeJSONObject(groups, newJsonObject(), "minecraft:slime_calm")
        upgradeJSONObject(groups["minecraft:slime_calm"], jump, "minecraft:movement.jump")
        delay[0] = toJson(cast[float64](0x3fc47ae140000000'u64))
        delay[1] = toJson(0.5'f64)
        jump["jump_delay"] = delay
        upgradeJSONObject(groups, newJsonObject(), "minecraft:slime_aggressive")
        upgradeJSONObject(groups["minecraft:slime_aggressive"], jump, "minecraft:movement.jump")
        upgradeJSONObject(json["minecraft:entity"], newJsonObject(), "events")
        upgradeJSONObject(events, newJsonObject(), "minecraft:entity_spawned")
        upgradeJSONObject(events["minecraft:entity_spawned"], newJsonObject(), "add")
        upgradeJSONObject(events["minecraft:entity_spawned"]["add"], newJsonArray(), "component_groups")
        events["minecraft:entity_spawned"]["add"]["component_groups"].append toJson("minecraft:slime_calm")
        upgradeJSONObject(events, newJsonObject(), "minecraft:become_calm")
        upgradeJSONObject(events["minecraft:become_calm"], newJsonObject(), "add")
        upgradeJSONObject(events["minecraft:become_calm"]["add"], newJsonArray(), "component_groups")
        events["minecraft:become_calm"]["add"]["component_groups"].append toJson("minecraft:slime_calm")
        upgradeJSONObject(events, newJsonObject(), "minecraft:become_aggressive")
        upgradeJSONObject(events["minecraft:become_aggressive"], newJsonObject(), "add")
        upgradeJSONObject(events["minecraft:become_aggressive"]["add"], newJsonArray(), "component_groups")
        events["minecraft:become_aggressive"]["add"]["component_groups"].append toJson("minecraft:slime_aggressive")
      return
    of 0xb2d:
      stage = 0
    of 0xb31, 0xb32:
      upgradeJSONObject(components, newJsonObject(), "minecraft:navigation.swim")
      upgradeJSONObject(components, newJsonObject(), "minecraft:movement.sway")
      upgradeJSONObject(components, newJsonObject(), "minecraft:jump.static")
      return
    of 0xb36:
      upgradeJSONObject(components, newJsonObject(), "minecraft:navigation.walk")
      upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
      return
    of 0x130a:
      var navigation = newJsonObject()
      navigation["can_float"] = toJson(true)
      var spawn = newJsonObject()
      spawn["min_wait_time"] = toJson(300'i32)
      spawn["max_wait_time"] = toJson(600'i32)
      spawn["spawn_sound"] = toJson("plop")
      spawn["spawn_item"] = toJson("egg")
      upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
      upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
      upgradeJSONObject(components, newJsonObject(), "minecraft:jump.static")
      upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")
      upgradeJSONObject(components, spawn, "minecraft:spawn_entity")
      return
    of 0x130b, 0x130c, 0x130d, 0x1310:
      stage = 4
    of 0x1312:
      var navigation = newJsonObject()
      navigation["can_float"] = toJson(true)
      navigation["avoid_water"] = toJson(true)
      upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
      upgradeJSONObject(components, newJsonObject(), "minecraft:movement.skip")
      upgradeJSONObject(components, newJsonObject(), "minecraft:jump.dynamic")
      upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")
      return
    of 0x315:
      stage = 3
    else:
      return

  if stage <= 0:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    navigation["avoid_water"] = toJson(false)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  if stage <= 1:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    navigation["avoid_water"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
    upgradeJSONObject(components, newJsonObject(), "minecraft:can_fly")
  if stage <= 2:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    navigation["avoid_water"] = toJson(true)
    navigation["can_pass_doors"] = toJson(true)
    navigation["can_open_doors"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  if stage <= 3:
    var navigation = newJsonObject()
    navigation["avoid_water"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  if stage <= 4:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    navigation["avoid_water"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  if stage <= 5:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(false)
    navigation["avoid_water"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  if stage <= 6:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    navigation["can_pass_doors"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
  block:
    var navigation = newJsonObject()
    navigation["can_float"] = toJson(true)
    upgradeJSONObject(components, navigation, "minecraft:navigation.walk")
    upgradeJSONObject(components, newJsonObject(), "minecraft:movement.basic")
    upgradeJSONObject(components, newJsonObject(), "minecraft:jump.static")
    upgradeJSONObject(components, newJsonObject(), "minecraft:can_climb")

proc removePre11Components(self: EntityDefinitionGroup, a0: var JsonValue, a1: var JsonValue, entityType: EntityType) {.impl: "entitydefinitiongroup_removePre11Components".} =
  if not a1.isNull and a1.isMember("minecraft:can_climb"):
    a1.removeMember("minecraft:can_climb")
  if not a1.isNull and a1.isMember("minecraft:can_fly"):
    a1.removeMember("minecraft:can_fly")
  if not a1.isNull and a1.isMember("minecraft:behavior.float_wander"):
    a1.removeMember("minecraft:behavior.float_wander")
  if not a1.isNull and a1.isMember("minecraft:jump.dynamic"):
    a1.removeMember("minecraft:jump.dynamic")
  if not a1.isNull and a1.isMember("minecraft:jump.static"):
    a1.removeMember("minecraft:jump.static")
  if not a1.isNull and a1.isMember("minecraft:movement.basic"):
    a1.removeMember("minecraft:movement.basic")
  if not a1.isNull and a1.isMember("minecraft:movement.jump"):
    a1.removeMember("minecraft:movement.jump")
  if not a1.isNull and a1.isMember("minecraft:movement.skip"):
    a1.removeMember("minecraft:movement.skip")
  if not a1.isNull and a1.isMember("minecraft:movement.sway"):
    a1.removeMember("minecraft:movement.sway")
  if not a1.isNull and a1.isMember("minecraft:navigation.climb"):
    a1.removeMember("minecraft:navigation.climb")
  if not a1.isNull and a1.isMember("minecraft:navigation.float"):
    a1.removeMember("minecraft:navigation.float")
  if not a1.isNull and a1.isMember("minecraft:navigation.swim"):
    a1.removeMember("minecraft:navigation.swim")
  if not a1.isNull and a1.isMember("minecraft:navigation.walk"):
    a1.removeMember("minecraft:navigation.walk")
  if not a1.isNull and a1.isMember("minecraft:spawn_entity"):
    a1.removeMember("minecraft:spawn_entity")
  let t = int32(entityType)
  if t < 0x205317:
    if t != 0xb25 and t != 0xb2a:
      return
    if not a1.isNull and a1.isMember("minecraft:on_target_acquired"):
      a1.removeMember("minecraft:on_target_acquired")
    if not a1.isNull and a1.isMember("minecraft:on_target_escape"):
      a1.removeMember("minecraft:on_target_escape")
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:slime_calm"]
      if not g[].isNull and g[].isMember("minecraft:movement.jump"):
        g[].removeMember("minecraft:movement.jump")
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:slime_aggressive"]
      if not g[].isNull and g[].isMember("minecraft:movement.jump"):
        g[].removeMember("minecraft:movement.jump")
  elif t == 0x205319:
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:mule_saddled"]
      if not g[].isNull and g[].isMember("minecraft:input_ground_controlled"):
        g[].removeMember("minecraft:input_ground_controlled")
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:mule_saddled"]
      if not g[].isNull and g[].isMember("minecraft:can_power_jump"):
        g[].removeMember("minecraft:can_power_jump")
  elif t == 0x205318:
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:donkey_saddled"]
      if not g[].isNull and g[].isMember("minecraft:input_ground_controlled"):
        g[].removeMember("minecraft:input_ground_controlled")
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:donkey_saddled"]
      if not g[].isNull and g[].isMember("minecraft:can_power_jump"):
        g[].removeMember("minecraft:can_power_jump")
  elif t == 0x205317:
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:horse_saddled"]
      if not g[].isNull and g[].isMember("minecraft:input_ground_controlled"):
        g[].removeMember("minecraft:input_ground_controlled")
    block:
      var g = addr a0["minecraft:entity"]["component_groups"]["minecraft:horse_saddled"]
      if not g[].isNull and g[].isMember("minecraft:can_power_jump"):
        g[].removeMember("minecraft:can_power_jump")

proc removeJSONObject(self: EntityDefinitionGroup, json: var JsonValue, name: string) {.impl: "entitydefinitiongroup_removeJSONObject".} =
  if not json.isNull:
    if json.isMember(name):
      json.removeMember(name)

proc fixHorseSlots(self: EntityDefinitionGroup, json: var JsonValue) {.impl: "entitydefinitiongroup_fixHorseSlots".} =
  if not json.isNull:
    if json.isArray:
      json[0]["slot"] = toJson(0'i32)
      var accepted = JsonValue(kind: jvArray)
      accepted.append toJson("saddle")
      json[0]["accepted_items"] = accepted

proc tryGetDefinition(self: EntityDefinitionGroup, name: string): EntityDefinitionPtr {.impl: "entitydefinitiongroup_tryGetDefinition".} =
  let d = self.definitions.getPtr(name)
  if d != nil:
    construct(result, self, d[])
    return
  result = EntityDefinitionPtr.NONE

proc tryGetDefinitionGroup(self: EntityDefinitionGroup, groupName: string, name: string): EntityDefinitionPtr {.impl: "entitydefinitiongroup_tryGetDefinitionGroup".} =
  let w = self.templates.getPtr(groupName)
  if w != nil:
    let d = w[].definitions.getPtr(name)
    if d != nil:
      construct(result, self, d[])
      return
  result = EntityDefinitionPtr.NONE

proc addRef(self: EntityDefinitionGroup, p: var EntityDefinitionPtr) {.impl: "entitydefinitiongroup_addRef".} =
  threadMutexLock(addr self.mutex)
  self.refs.incl(addr p)
  threadMutexUnlock(addr self.mutex)

proc removeRef(self: EntityDefinitionGroup, p: var EntityDefinitionPtr) {.impl: "entitydefinitiongroup_removeRef".} =
  threadMutexLock(addr self.mutex)
  self.refs.excl(addr p)
  threadMutexUnlock(addr self.mutex)
