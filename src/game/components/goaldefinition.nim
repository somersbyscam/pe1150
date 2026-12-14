import api
import game/components/componentstypes

proc destruct(self: var GoalDefinition) {.impl: "goaldefinition_destruct".} = discard

proc assign(self: var GoalDefinition, other: GoalDefinition): var GoalDefinition {.impl: "goaldefinition_assign".} =
  self = other
  self

proc construct(self: var GoalDefinition) {.impl: "goaldefinition_construct".} =
  self.withinDefault = 16.0
  self.sneakSpeedMultiplier = 1.0
  self.probability = 0.02
  self.filter.environment.every.unk4 = 1.0
  self.filter.environment.every.unk8 = 0x1000000
  self.filter.environment.any.unk4 = 1.0
  self.filter.environment.any.unk8 = 0x1000000
  self.onEat.filter.environment.every.unk4 = 1.0
  self.onEat.filter.environment.every.unk8 = 0x1000000
  self.onEat.filter.environment.any.unk4 = 1.0
  self.onEat.filter.environment.any.unk8 = 0x1000000
  self.goalRadius = 0.5
  self.xzDist = 10
  self.yDist = 7
  self.hurtOwner = false
  self.mustSeeForgetDuration = 60
  self.maxToEat = 6
  self.eatDelay = 2
  self.fullDelay = 100
  self.lookTime = [2'i32, 4]
  self.lookAroundTime = [1'i32, 2]
  self.floatOffset = 0.5
  self.duration = 1.0

proc construct(self: var GoalDefinition, other: GoalDefinition) {.impl: "goaldefinition_constructV2".} = self = other

proc construct2(self: var GoalDefinition, other: var GoalDefinition) {.impl: "goaldefinition_construct2".} =
  self = move(other)

proc assign2(self: var GoalDefinition, other: var GoalDefinition): var GoalDefinition {.impl: "goaldefinition_assign2".} =
  self = move(other)
  self

proc setFlag(self: var GoalDefinition, bit: int, v: bool) =
  let m = 1'u16 shl bit
  self.flags = (self.flags and not m) or (if v: m else: 0'u16)

proc initFilterDefaults(f: var DefinitionFilter) =
  f = DefinitionFilter()
  f.environment.every.unk4 = 1.0
  f.environment.every.unk8 = 0x1000000
  f.environment.any.unk4 = 1.0
  f.environment.any.unk8 = 0x1000000

proc parseEntityTypeEntry(self: var GoalDefinition, json: JsonValue) =
  var marker = initJsonUtilScopeMarker("entity_types")
  if not json.isObject:
    JsonUtil.warningMessage("Expected Object.")
  else:
    var d: MobDescriptor
    initFilterDefaults(d.filter)
    d.maxDist = 16.0
    d.unk6c = 1.0
    d.unk70 = 1.0
    var mustSee = false
    d.filter.kind = dfkAllOf
    if json.isMember("filters"):
      discard DefinitionFilter.parseFilters(json["filters"], d.filter.children)
    discard jsonParseObjectKey(json, "max_dist", d.maxDist, false)
    discard jsonParseObjectKey(json, "walk_speed_multiplier", d.unk6c, false)
    discard jsonParseObjectKey(json, "sprint_speed_multiplier", d.unk70, false)
    discard jsonParseObjectKey(json, "must_see", mustSee, false)
    d.unk74 = int32(ord(mustSee))
    self.entityTypes.add d
  destruct(marker)

proc parse(self: var GoalDefinition, json: var JsonValue, priority: int32): bool {.impl: "goaldefinition_parse".} =
  block:
    let v = addr json["priority"]
    self.priority = if not v[].isNull: v[].asInt(0) else: priority
  self.controlFlags = GlobalScope.controlFlagsFromArr(json["control_flags"])
  self.setFlag(0, json["must_see"].asBool(false))
  self.setFlag(1, json["must_reach"].asBool(false))
  self.withinDefault = json["within_default"].asFloat(16.0)
  self.setFlag(8, json["reselect_targets"].asBool(false))
  self.mustSeeForgetDuration = truncInt32(json["must_see_forget_duration"].asFloat(3.0) * 20'f32)
  self.maxDist = json["max_dist"].asFloat(0.0)
  self.walkSpeedMultiplier = json["walk_speed_multiplier"].asFloat(1.0)
  self.sprintSpeedMultiplier = json["sprint_speed_multiplier"].asFloat(1.0)
  self.probabilityPerStrength = json["probability_per_strength"].asFloat(1.0)
  self.sneakSpeedMultiplier = json["sneak_speed_multiplier"].asFloat(1.0)
  self.entityType = int32(GlobalScope.entityTypeFromString(json["entity_type"].asString("")))
  self.startDistance = json["start_distance"].asFloat(10.0)
  self.stopDistance = json["stop_distance"].asFloat(2.0)
  self.entityCount = json["entity_count"].asInt(1)
  discard Description.parseTrigger(json, self.onEat, "on_eat")
  self.yd = json["yd"].asFloat(0.0)
  self.setFlag(5, json["must_be_on_ground"].asBool(true))
  self.lookDistance = json["look_distance"].asFloat(8.0)
  self.probability = json["probability"].asFloat(0.02)
  self.angleOfViewVertical = json["angle_of_view_vertical"].asInt(360)
  self.angleOfViewHorizontal = json["angle_of_view_horizontal"].asInt(360)
  self.filter.kind = dfkAllOf
  if json.isMember("filters"):
    discard DefinitionFilter.parseFilters(json["filters"], self.filter.children)
  if not JsonUtil.parseRange(json["look_time"], self.lookTime[0], self.lookTime[1]):
    self.lookTime = [2'i32, 4]
  if not JsonUtil.parseRange(json["look_around_time"], self.lookAroundTime[0], self.lookAroundTime[1]):
    self.lookAroundTime = [1'i32, 2]
  self.setFlag(6, json["track_target"].asBool(false))
  self.attackTypes = GlobalScope.entityCategoriesFromString(json["attack_types"].asString(""))
  self.randomStopInterval = json["random_stop_interval"].asInt(0)
  self.reachMultiplier = json["reach_multiplier"].asFloat(2.0)
  self.targetDist = json["target_dist"].asFloat(0.0)
  self.setFlag(6, json["track_target"].asBool(false))
  self.speedMultiplier = json["speed_multiplier"].asFloat(1.0)
  self.setFlag(4, json["only_at_night"].asBool(false))
  self.searchRange = json["search_range"].asInt(0)
  self.goalRadius = json["goal_radius"].asFloat(0.5)
  self.withinRadius = json["within_radius"].asFloat(0.0)
  self.force = json["force"].asBool(false)
  self.xzDist = max(json["xz_dist"].asInt(10), 1)
  self.yDist = max(json["y_dist"].asInt(7), 1)
  self.yOffset = json["y_offset"].asFloat(0.0)
  self.speedMultiplier = json["speed_multiplier"].asFloat(1.0)
  self.burstShots = json["burst_shots"].asInt(1)
  self.burstInterval = json["burst_interval"].asFloat(0.0)
  self.attackIntervalMin = json["attack_interval_min"].asInt(0)
  self.attackIntervalMax = json["attack_interval_max"].asInt(0)
  block:
    let v = addr json["attack_interval"]
    if v[].isNumeric:
      let n = v[].asInt(0)
      self.attackIntervalMax = n
      self.attackIntervalMin = n
  self.attackRadius = json["attack_radius"].asFloat(0.0)
  self.chargeChargedTrigger = json["charge_charged_trigger"].asFloat(0.0)
  self.chargeShootTrigger = json["charge_shoot_trigger"].asFloat(0.0)
  self.duration = json["duration"].asFloat(self.duration)
  self.setFlag(2, json["close_door_after"].asBool(true))
  block:
    let items = addr json["items"]
    if items[].isArray:
      for it in items[]:
        let item = Item.lookupByName(it.asString(""), true)
        if item != nil:
          self.items.add item.id
  BlockListSerializer.loadJSONSet("blocks", self.blocks, json)
  self.setFlag(3, json["can_get_scared"].asBool(false))
  self.setFlag(7, json["alert_same_type"].asBool(false))
  self.hurtOwner = json["hurt_owner"].asBool(false)
  self.maxToEat = json["max_to_eat"].asInt(self.maxToEat)
  self.eatDelay = json["eat_delay"].asInt(self.eatDelay)
  self.fullDelay = json["full_delay"].asInt(self.fullDelay)
  self.floatOffset = json["float_offset"].asFloat(self.floatOffset)
  block:
    let types = json["entity_types"]
    if not types.isNull:
      if types.isArray:
        for v in types:
          self.parseEntityTypeEntry(v)
      elif not types.isNull:
        self.parseEntityTypeEntry(types)
  block:
    let choices = json["summon_choices"]
    if choices.isArray:
      for choice in choices:
        var data: SummonSpellData
        data.maxActivationRange = -1.0
        initFilterDefaults(data.filter)
        data.castDuration = -1.0
        data.particleColor = -1
        data.minActivationRange = choice["min_activation_range"].asFloat(1.0)
        data.maxActivationRange = choice["max_activation_range"].asFloat(-1.0)
        data.cooldownTime = truncInt32(choice["cooldown_time"].asFloat(0.0) * 20'f32)
        data.weight = choice["weight"].asFloat(data.weight)
        var color = Color.WHITE
        discard jsonParseColor(choice["particle_color"], color)
        data.particleColor = color.toARGB()
        data.filter.kind = dfkAllOf
        if choice.isMember("filters"):
          discard DefinitionFilter.parseFilters(choice["filters"], data.filter.children)
        var total = 0'f32
        for step in choice["sequence"]:
          var stage: SummonSpellStage
          stage.entityLifespan = -1
          stage.numEntitiesSpawned = 1
          stage.shape = GlobalScope.spellShapeFromString(step["shape"].asString("line"))
          stage.baseDelay = truncInt32(step["base_delay"].asFloat(0.0) * 20'f32)
          stage.delayPerSummon = truncInt32(step["delay_per_summon"].asFloat(0.0) * 20'f32)
          stage.numEntitiesSpawned = step["num_entities_spawned"].asInt(1)
          stage.entityId = initEntityDefinitionIdentifier(step["entity_type"].asString(""))
          stage.entityType = int32(EntityFactory.lookupEntityType(stage.entityId))
          stage.entityLifespan = truncInt32(step["entity_lifespan"].asFloat(-1.0) * 20'f32)
          stage.size = step["size"].asFloat(1.0)
          stage.target = GlobalScope.spellTargetFromString(step["target"].asString("self"))
          stage.summonCap = step["summon_cap"].asInt(0)
          stage.summonCapRadius = step["summon_cap_radius"].asFloat(0.0)
          total = total + float32(stage.baseDelay)
          if stage.numEntitiesSpawned > 1:
            total = total + float32((stage.numEntitiesSpawned - 1) *% stage.delayPerSummon)
          if stage.shape != 2 and stage.target != 2:
            data.stages.add stage
        data.castDuration = float32(truncInt32(choice["cast_duration"].asFloat(total * 0.05'f32) * 20'f32))
        if data.stages.len != 0:
          self.summonChoices.add data
  block:
    let choices = json["event_choices"]
    if choices.isArray:
      for choice in choices:
        var data: SendEventData
        data.maxActivationRange = -1.0
        data.particleColor = -1
        initFilterDefaults(data.filter)
        data.minActivationRange = choice["min_activation_range"].asFloat(1.0)
        data.maxActivationRange = choice["max_activation_range"].asFloat(-1.0)
        data.cooldownTime = truncInt32(choice["cooldown_time"].asFloat(0.0) * 20'f32)
        data.weight = choice["weight"].asFloat(data.weight)
        var color = Color.WHITE
        discard jsonParseColor(choice["particle_color"], color)
        data.particleColor = color.toARGB()
        data.filter.kind = dfkAllOf
        if choice.isMember("filters"):
          discard DefinitionFilter.parseFilters(choice["filters"], data.filter.children)
        var total = 0'f32
        for step in choice["sequence"]:
          var stage: SendEventStage
          stage.delay = truncInt32(step["base_delay"].asFloat(0.0) * 20'f32)
          stage.eventName = step["event"].asString("")
          data.stages.add stage
          total = total + float32(stage.delay)
        data.castDuration = truncInt32(choice["cast_duration"].asFloat(total * 0.05'f32) * 20'f32)
        self.sendEvents.add data
  true

proc CreateGoal(T: typedesc[GoalDefinition], mob: Mob, def: GoalDefinition): Goal {.impl: "goaldefinition_CreateGoal".} =
  GoalDefinition.initMap()
  result = nil
  if def.name in GoalDefinition.mGoalMap:
    let maker = GoalDefinition.mGoalMap.getOrDefault(def.name)
    if maker == nil:
      raiseAssert("bad_function_call")
    result = maker(mob, def)

func flag(def: GoalDefinition, bit: int): bool {.inline.} = (def.flags and (1'u16 shl bit)) != 0

proc withFlags(goal: Goal, def: GoalDefinition): Goal =
  if def.controlFlags != 0:
    goal.setRequiredControlFlags(def.controlFlags)
  goal

proc initMap(T: typedesc[GoalDefinition]) {.impl: "goaldefinition_initMap".} =
  if GoalDefinition.mGoalMap.len != 0:
    return
  GoalDefinition.mGoalMap["minecraft:behavior.avoid_mob_type"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newAvoidMobTypeGoal(mob, def.entityTypes, def.maxDist, def.walkSpeedMultiplier, def.sprintSpeedMultiplier, def.probabilityPerStrength), def)
  GoalDefinition.mGoalMap["minecraft:behavior.beg"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newBegGoal(mob, def.items, def.lookDistance, def.lookTime[0] *% 20, def.lookTime[1] *% 20), def)
  GoalDefinition.mGoalMap["minecraft:behavior.break_door"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newBreakDoorGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.breed"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newBreedGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.defend_village_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDefendVillageTargetGoal(mob, def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.door_interact"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDoorInteractGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.eat_block"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newEatBlockGoal(mob, def.onEat), def)
  GoalDefinition.mGoalMap["minecraft:behavior.flee_sun"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFleeSunGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.float"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFloatGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.follow_owner"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFollowOwnerGoal(mob, def.speedMultiplier, def.startDistance, def.stopDistance), def)
  GoalDefinition.mGoalMap["minecraft:behavior.follow_parent"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFollowParentGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.follow_caravan"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFollowCaravanGoal(mob, def.speedMultiplier, def.entityCount, def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.nearest_attackable_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newNearestAttackableTargetGoal(mob, def.entityTypes, def.withinRadius, def.attackIntervalMin *% 20, def.flag(0), def.mustSeeForgetDuration, def.flag(1), def.flag(8)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.hurt_by_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newHurtByTargetGoal(mob, def.entityTypes, def.flag(7), def.hurtOwner), def)
  GoalDefinition.mGoalMap["minecraft:behavior.owner_hurt_by_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOwnerHurtByTargetGoal(mob, def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.owner_hurt_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOwnerHurtTargetGoal(mob, def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.look_at_player"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    let filter = initDefinitionFilter("other_with_families", "player")
    withFlags(newLookAtEntityGoal(mob, filter, def.lookDistance, def.probability, def.lookTime[0] *% 20, def.lookTime[1] *% 20, def.angleOfViewVertical, def.angleOfViewHorizontal), def)
  GoalDefinition.mGoalMap["minecraft:behavior.look_at_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    let filter = initDefinitionFilter("other_is_target", true)
    withFlags(newLookAtEntityGoal(mob, filter, def.lookDistance, def.probability, def.lookTime[0] *% 20, def.lookTime[1] *% 20, def.angleOfViewVertical, def.angleOfViewHorizontal), def)
  GoalDefinition.mGoalMap["minecraft:behavior.look_at_entity"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newLookAtEntityGoal(mob, def.filter, def.lookDistance, def.probability, def.lookTime[0] *% 20, def.lookTime[1] *% 20, def.angleOfViewVertical, def.angleOfViewHorizontal), def)
  GoalDefinition.mGoalMap["minecraft:behavior.execute_command"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newAgentCommandExecutionGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.mount_pathing"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newMountPathingGoal(mob, def.speedMultiplier, def.targetDist, def.flag(6)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.move_indoors"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if not mob.hasCategory(EntityCategory(0x1000)):
      return nil
    withFlags(newMoveIndoorsGoal(Villager(mob), def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.move_through_village"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newMoveThroughVillageGoal(mob, def.speedMultiplier, def.flag(4)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.move_towards_restriction"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newMoveTowardsRestrictionGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.move_towards_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newMoveTowardsTargetGoal(mob, def.speedMultiplier, def.withinRadius), def)
  GoalDefinition.mGoalMap["minecraft:behavior.ocelotattack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOcelotAttackGoal(mob, def.walkSpeedMultiplier, def.sprintSpeedMultiplier, def.sneakSpeedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.ocelot_sit_on_block"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOcelotSitOnBlockGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.offer_flower"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOfferFlowerGoal(IronGolem(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.open_door"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newOpenDoorGoal(mob, def.flag(2)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.panic"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newPanicGoal(mob, def.speedMultiplier, def.force), def)
  GoalDefinition.mGoalMap["minecraft:behavior.rabbit_panic"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    let maker = GoalDefinition.mGoalMap.mgetOrPut("minecraft:behavior.panic", nil)
    if maker == nil:
      raiseAssert("bad_function_call")
    maker(mob, def)
  GoalDefinition.mGoalMap["minecraft:behavior.run_around_like_crazy"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newRunAroundLikeCrazyGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.restrict_sun"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newRestrictSunGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.restrict_open_door"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newRestrictOpenDoorGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.random_look_around"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newRandomLookAroundGoal(mob, def.lookAroundTime[0] *% 20, def.lookAroundTime[1] *% 20), def)
  GoalDefinition.mGoalMap["minecraft:behavior.silverfish_merge_with_stone"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSilverfishMergeWithStoneGoal(Silverfish(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.silverfish_wake_up_friends"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSilverfishWakeUpFriendsGoal(Silverfish(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.stay_while_sitting"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSitGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.make_love"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if not mob.hasCategory(EntityCategory(0x1000)):
      return nil
    withFlags(newMakeLoveGoal(Villager(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.melee_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newMeleeAttackGoal(mob, def.speedMultiplier, def.flag(6), EntityCategory(def.attackTypes), def.randomStopInterval, def.reachMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.stomp_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newStompAttackGoal(mob, def.speedMultiplier, def.flag(6), EntityCategory(def.attackTypes), def.randomStopInterval, def.reachMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.ranged_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    let chargeShoot = truncInt32(def.chargeShootTrigger * 20'f32)
    let chargeCharged = truncInt32(def.chargeChargedTrigger * 20'f32)
    let burstInterval = truncInt32(20'f32 * def.burstInterval)
    withFlags(newRangedAttackGoal(mob, def.speedMultiplier, def.attackIntervalMin *% 20, def.attackIntervalMax *% 20, def.attackRadius, chargeShoot, chargeCharged, def.burstShots, burstInterval), def)
  GoalDefinition.mGoalMap["minecraft:behavior.random_stroll"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newRandomStrollGoal(mob, def.speedMultiplier, def.xzDist, def.yDist), def)
  GoalDefinition.mGoalMap["minecraft:behavior.tempt"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newTemptGoal(mob, def.speedMultiplier, def.items, def.flag(3), def.withinRadius), def)
  GoalDefinition.mGoalMap["minecraft:behavior.peek"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newShulkerPeekGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.play"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if not mob.hasCategory(EntityCategory(0x1000)):
      return nil
    withFlags(newPlayGoal(Villager(mob), def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.receive_love"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if not mob.hasCategory(EntityCategory(0x1000)):
      return nil
    withFlags(newReceiveLoveGoal(Villager(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.take_flower"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newTakeFlowerGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.harvest_farm_block"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if not mob.hasCategory(EntityCategory(0x1000)):
      return nil
    withFlags(newHarvestFarmBlockGoal(mob, def.speedMultiplier), def)
  GoalDefinition.mGoalMap["minecraft:behavior.squid_idle"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0x2311:
      return nil
    let goal = SquidIdleGoal(squid: Squid(mob), unkc: 0)
    construct(Goal(goal))
    withFlags(goal, def)
  GoalDefinition.mGoalMap["minecraft:behavior.squid_flee"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0x2311:
      return nil
    let goal = SquidFleeGoal(squid: Squid(mob), unkc: 0)
    construct(Goal(goal))
    withFlags(goal, def)
  GoalDefinition.mGoalMap["minecraft:behavior.squid_move_away_from_ground"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0x2311:
      return nil
    let goal = SquidMoveAwayFromGroundGoal(squid: Squid(mob))
    construct(Goal(goal))
    withFlags(goal, def)
  GoalDefinition.mGoalMap["minecraft:behavior.squid_out_of_water"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0x2311:
      return nil
    let goal = SquidOutOfWaterGoal(squid: Squid(mob))
    construct(Goal(goal))
    withFlags(goal, def)
  GoalDefinition.mGoalMap["minecraft:behavior.squid_dive"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0x2311:
      return nil
    let goal = SquidDiveGoal(squid: Squid(mob))
    construct(Goal(goal))
    withFlags(goal, def)
  GoalDefinition.mGoalMap["minecraft:behavior.skeleton_horse_trap"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if EntityClassTree.isOfType(EntityType(mob.getEntityTypeId()), EntityType(0x205300)):
      return nil
    let duration = def.duration * 20'f32
    withFlags(newSkeletonHorseTrapGoal(Horse(mob), truncInt32(duration), def.withinRadius), def)
  GoalDefinition.mGoalMap["minecraft:behavior.swell"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0xb21:
      return nil
    withFlags(newSwellGoal(Creeper(mob), def.startDistance, def.stopDistance), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonholdingpattern"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonHoldingPatternGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonlanding"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonLandingGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonscanning"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonScanningGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonflaming"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonFlamingGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragontakeoff"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonTakeoffGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonchargeplayer"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonChargePlayerGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragonstrafeplayer"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonStrafePlayerGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.dragondeath"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newDragonDeathGoal(EnderDragon(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.enderman_leave_block"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0xb26:
      return nil
    withFlags(newEndermanLeaveBlockGoal(EnderMan(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.enderman_take_block"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0xb26:
      return nil
    withFlags(newEndermanTakeBlockGoal(EnderMan(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.leap_at_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newLeapAtTargetGoal(mob, def.yd, def.flag(5)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.guardian_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    if mob.getEntityTypeId() != 0xb31 and mob.getEntityTypeId() != 0xb32:
      return nil
    withFlags(newGuardianAttackGoal(Guardian(mob)), def)
  GoalDefinition.mGoalMap["minecraft:behavior.slime_float"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSlimeFloatGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.slime_keep_on_jumping"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSlimeKeepOnJumpingGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.slime_random_direction"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSlimeRandomDirectionGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.slime_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSlimeAttackGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.raid_garden"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    var blocks: seq[Block]
    for b in def.blocks:
      blocks.add b
    withFlags(newRaidGardenGoal(mob, def.speedMultiplier, def.searchRange, def.goalRadius, def.maxToEat, def.fullDelay *% 20, def.eatDelay *% 20, blocks), def)
  GoalDefinition.mGoalMap["minecraft:behavior.player_ride_tamed"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newPlayerRideTamedGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.find_mount"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFindMountGoal(mob, def.withinRadius), def)
  GoalDefinition.mGoalMap["minecraft:behavior.controlled_by_player"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newControlledByPlayerGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.wither_random_attack_pos_goal"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newWitherRandomAttackPosGoal(mob, 1'f32, 10, 7), def)
  GoalDefinition.mGoalMap["minecraft:wither_target_highest_damage"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newWitherTargetHighestDamage(WitherBoss(mob), def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.float_wander"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newFloatWanderGoal(mob, float32(def.xzDist), float32(def.yDist), def.yOffset), def)
  GoalDefinition.mGoalMap["minecraft:behavior.trade_with_player"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newTradeWithPlayerGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.look_at_trading_player"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    let filter = initDefinitionFilter("other_with_families", "player")
    withFlags(newLookAtTradingPlayerGoal(mob, filter, def.lookDistance, def.probability, def.lookTime[0] *% 20, def.lookTime[1] *% 20, def.angleOfViewVertical, def.angleOfViewHorizontal), def)
  GoalDefinition.mGoalMap["minecraft:behavior.summon_entity"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSummonEntityGoal(mob, def.summonChoices), def)
  GoalDefinition.mGoalMap["minecraft:behavior.send_event"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newSendEventGoal(mob, def.sendEvents), def)
  GoalDefinition.mGoalMap["minecraft:behavior.charge_attack"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newChargeAttackGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.vex_random_move"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newVexRandomMoveGoal(mob), def)
  GoalDefinition.mGoalMap["minecraft:behavior.vex_copy_owner_target"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newVexCopyOwnerTargetGoal(mob, def.entityTypes), def)
  GoalDefinition.mGoalMap["minecraft:behavior.pickup_items"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newPickupItemsGoal(mob, def.speedMultiplier, def.flag(6), truncInt32(def.maxDist), def.goalRadius), def)
  GoalDefinition.mGoalMap["minecraft:behavior.share_items"] = proc (mob: Mob, def: GoalDefinition): Goal {.closure, raises: [].} =
    withFlags(newShareItemsGoal(mob, def.entityTypes, def.speedMultiplier, truncInt32(def.maxDist), def.goalRadius), def)

proc GoalExists(T: typedesc[GoalDefinition], name: string): bool {.impl: "goaldefinition_GoalExists".} =
  GoalDefinition.initMap()
  Util.toLower(name) in GoalDefinition.mGoalMap
