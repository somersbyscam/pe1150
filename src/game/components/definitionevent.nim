import api
import game/components/componentstypes

proc destruct(self: var DefinitionEvent) {.impl: "definitionevent_destruct".} = discard

proc construct(self: var DefinitionEvent, other: DefinitionEvent) {.impl: "definitionevent_construct".} = self = other

proc assign(self: var DefinitionEvent, other: var DefinitionEvent) {.impl: "definitionevent_assign".} =
  self = move(other)

proc construct(self: var DefinitionEvent) {.impl: "definitionevent_constructV2".} =
  self.probability = 1.0
  self.filter.environment.every.unk4 = 1.0
  self.filter.environment.every.unk8 = 0x1000000
  self.filter.environment.any.unk4 = 1.0
  self.filter.environment.any.unk8 = 0x1000000
  self.trigger = ""
  self.unk70 = 3

proc evaluateGroups(self: var DefinitionEvent, entity: Entity, modifiers: var seq[DefinitionModifier], params: VariantParameterList) {.impl: "definitionevent_evaluateGroups".} =
  if self.unk70 == 2:
    var passed: seq[int]
    for i in 0 ..< self.children.len:
      if self.children[i].filter.evaluate(entity, params):
        passed.add i
    if passed.len != 0:
      var total = 0'f32
      for i in passed:
        total = total + self.children[i].probability
      var roll = float32(float64(entity.random.genrand_int32()) * 2.3283064365386963e-10) * total
      for i in passed:
        let w = self.children[i].probability
        if not (roll > w):
          self.children[i].evaluateGroups(entity, modifiers, params)
          break
        roll = roll - w
  elif self.unk70 == 1:
    var passed: seq[int]
    for i in 0 ..< self.children.len:
      if self.children[i].filter.evaluate(entity, params):
        passed.add i
    for i in passed:
      self.children[i].evaluateGroups(entity, modifiers, params)
  elif self.unk70 == 0:
    modifiers.add DefinitionModifier(addGroups: self.modifier.addGroups, removeGroups: self.modifier.removeGroups)

proc predAnyOf(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for child in filter.children:
    if child.evaluate(self, params):
      return true
  false

proc predAllOf(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for child in filter.children:
    if not child.evaluate(self, params):
      return false
  true

proc predPlayerWithInstabuild(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not params.hasParameter("player"):
    return false
  let player = if params.hasParameter("player"): params.getEntityParameter("player") else: nil
  if player == nil:
    return false
  if not player.hasCategory(EntityCategory(1)):
    return false
  Player(player).abilities.getBool(Abilities.INSTABUILD) == filter.boolValue

proc itemListed(filter: DefinitionFilter, items: seq[ptr ItemInstance]): bool =
  for value in filter.values:
    var id, aux: int32
    if JsonUtil.parseItem(id, aux, value, -1):
      for item in items:
        if item[].getId() == id:
          let itemAux = item[].getAuxValue()
          if aux == -1 or cast[int16](uint16(cast[uint32](itemAux) and 0xffff'u32)) ==
              cast[int16](uint16(cast[uint32](aux) and 0xffff'u32)):
            return true
  false

proc predWithItem(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return false
  itemListed(filter, Mob(other).getAllHand())

proc predWithoutItem(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return true
  itemListed(filter, Mob(other).getAllHand())

proc predWithArmor(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return false
  itemListed(filter, Mob(other).getAllArmor())

proc predWithoutArmor(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return true
  not itemListed(filter, Mob(other).getAllArmor())

proc predWithEquipment(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return false
  itemListed(filter, Mob(other).getAllEquipment())

proc predWithoutEquipment(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if not other.hasCategory(EntityCategory(2)):
    return true
  not itemListed(filter, Mob(other).getAllEquipment())

proc predWithComponents(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for value in filter.values:
    if not other.hasComponent(value):
      return false
  true

proc predWithoutComponents(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for value in filter.values:
    if other.hasComponent(value):
      return false
  true

proc familyListed(filter: DefinitionFilter, families: seq[string]): bool =
  for value in filter.values:
    if value in families:
      return true
  false

proc predWithFamilies(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  let family = other.description.typeFamily
  if family == nil or family.family.len == 0:
    return false
  familyListed(filter, family.family)

proc predWithoutFamilies(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  let family = other.description.typeFamily
  if family == nil or family.family.len == 0:
    return true
  not familyListed(filter, family.family)

proc predInCaravan(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  other.inCaravan()

proc predNotInCaravan(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  not other.inCaravan()

proc predWithVariant(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  other.getVariant() == filter.intValue

proc predWithoutVariant(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  other.getVariant() != filter.intValue

proc predWithColor(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  uint32(ord(other.getColor())) == (cast[uint32](filter.intValue) and 0xff'u32)

proc predWithoutColor(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  uint32(ord(other.getColor())) != (cast[uint32](filter.intValue) and 0xff'u32)

proc predWithDamageCause(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  let sensor = other.getDamageSensorComponent()
  if sensor == nil:
    return false
  int32(EntityDamageSource.lookupCause(filter.values[0])) == int32(sensor[].getCause())

proc predWithDamageFatal(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  let sensor = other.getDamageSensorComponent()
  if sensor == nil:
    return false
  filter.boolValue == sensor[].isFatal()

proc predWithEnvironmentAny(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  filter.environment.matchCriteria(other)

proc predWithEnvironmentEvery(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  filter.environment.matchCriteria(other)

proc predWithoutEnvironmentAny(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  not filter.environment.matchCriteria(other)

proc predWithoutEnvironmentEvery(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  not filter.environment.matchCriteria(other)

proc predOtherIsOwner(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if self.getPlayerOwner() == nil:
    return true
  (self.getPlayerOwner().getUniqueID().id == other.getUniqueID().id) == filter.boolValue

proc predOtherIsTarget(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  if self.getTarget() == nil:
    return true
  (self.getTarget().getUniqueID().id == other.getUniqueID().id) == filter.boolValue

proc predIsWorldDifficulty(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  let name = case int32(self.getLevel().getDifficulty())
    of 0: "PEACEFUL"
    of 1: "EASY"
    of 2: "NORMAL"
    of 3: "HARD"
    else: "UNKNOWN"
  let lowered = Util.toLower(name)
  for value in filter.values:
    if Util.toLower(value) == lowered:
      return true
  false

proc predIsNotWorldDifficulty(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  not predIsWorldDifficulty(filter, self, other, params)

proc predIsGameRuleTrue(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for value in filter.values:
    let rule = self.getLevel().getGameRules().getRule(Util.toLower(value))
    if rule == nil:
      return false
    if ord(rule[].getType()) != 1:
      return false
    if not rule[].getBool():
      return false
  true

proc predIsGameRuleFalse(filter: DefinitionFilter, self: Entity, other: Entity, params: VariantParameterList): bool {.nimcall, raises: [].} =
  for value in filter.values:
    let rule = self.getLevel().getGameRules().getRule(Util.toLower(value))
    if rule == nil:
      return false
    if ord(rule[].getType()) != 1:
      return false
    if rule[].getBool():
      return false
  true

proc initConditionPredicates(T: typedesc[DefinitionEvent], parser: ParserInterface) {.impl: "definitionevent_initConditionPredicates".} =
  definitionFilterPredicates["any_of"] = ("", cast[pointer](DefinitionFilterPredicate(predAnyOf)))
  definitionFilterPredicates["all_of"] = ("", cast[pointer](DefinitionFilterPredicate(predAllOf)))
  parser.addFilter(definitionFilterPredicates, "player_with_instabuild", "", cast[pointer](DefinitionFilterPredicate(predPlayerWithInstabuild)), "Checks if the player is in creative mode.")
  parser.addFilter(definitionFilterPredicates, "with_item", "self", cast[pointer](DefinitionFilterPredicate(predWithItem)), "Return true if any of the items listed is in the owning entity's hands.")
  parser.addFilter(definitionFilterPredicates, "without_item", "self", cast[pointer](DefinitionFilterPredicate(predWithoutItem)), "Return true if all of the items listed aren't in the owning entity's hands.")
  parser.addFilter(definitionFilterPredicates, "with_armor", "self", cast[pointer](DefinitionFilterPredicate(predWithArmor)), "Return true if any of the items listed are being worn by the owning entity.")
  parser.addFilter(definitionFilterPredicates, "without_armor", "self", cast[pointer](DefinitionFilterPredicate(predWithoutArmor)), "Return true if all of the items listed aren't being worn by the owning entity.")
  parser.addFilter(definitionFilterPredicates, "with_equipment", "self", cast[pointer](DefinitionFilterPredicate(predWithEquipment)), "Return true if all of the items listed are either in the hands or being worn by the owning entity.")
  parser.addFilter(definitionFilterPredicates, "without_equipment", "self", cast[pointer](DefinitionFilterPredicate(predWithoutEquipment)), "Return true if all of the items listed aren't in the hands or being worn by the owning entity.")
  parser.addFilter(definitionFilterPredicates, "with_components", "self", cast[pointer](DefinitionFilterPredicate(predWithComponents)), "Returns true if the owning entity has all the components listed.")
  parser.addFilter(definitionFilterPredicates, "without_components", "self", cast[pointer](DefinitionFilterPredicate(predWithoutComponents)), "Returns true if the owning entity has none of the components listed.")
  parser.addFilter(definitionFilterPredicates, "with_families", "self", cast[pointer](DefinitionFilterPredicate(predWithFamilies)), "Returns true if the owning entity has any of the families listed.")
  parser.addFilter(definitionFilterPredicates, "without_families", "self", cast[pointer](DefinitionFilterPredicate(predWithoutFamilies)), "Returns true if the owning entity has none of the families listed.")
  parser.addFilter(definitionFilterPredicates, "is_in_caravan", "self", cast[pointer](DefinitionFilterPredicate(predInCaravan)), "Returns true if the owning entity is part of a caravan.")
  parser.addFilter(definitionFilterPredicates, "is_not_in_caravan", "self", cast[pointer](DefinitionFilterPredicate(predNotInCaravan)), "Returns true if the owning entity is not part of a caravan.")
  parser.addFilter(definitionFilterPredicates, "with_variant", "self", cast[pointer](DefinitionFilterPredicate(predWithVariant)), "Returns true if the owning entity is a variant.")
  parser.addFilter(definitionFilterPredicates, "without_variant", "self", cast[pointer](DefinitionFilterPredicate(predWithoutVariant)), "Returns true if the owning entity is not a variant.")
  parser.addFilter(definitionFilterPredicates, "with_color", "self", cast[pointer](DefinitionFilterPredicate(predWithColor)), "Returns true if the owning entity is a special color.")
  parser.addFilter(definitionFilterPredicates, "without_color", "self", cast[pointer](DefinitionFilterPredicate(predWithoutColor)), "Returns true if the owning entity is not a special color.")
  parser.addFilter(definitionFilterPredicates, "with_damage_cause", "self", cast[pointer](DefinitionFilterPredicate(predWithDamageCause)), "Only valid in damage sensor trigger. Return true if damage is of type listed.")
  parser.addFilter(definitionFilterPredicates, "with_damage_fatal", "self", cast[pointer](DefinitionFilterPredicate(predWithDamageFatal)), "Only valid in damage sensor trigger. Return true if damage taken is fatal.")
  parser.addFilter(definitionFilterPredicates, "with_environment_any", "self", cast[pointer](DefinitionFilterPredicate(predWithEnvironmentAny)), "Return true if any of the environmental conditions listed exist in the owning entity's surroundings.")
  parser.addFilter(definitionFilterPredicates, "with_environment_every", "self", cast[pointer](DefinitionFilterPredicate(predWithEnvironmentEvery)), "Return true if all of the environmental conditions listed exist in the owning entity's surroundings.")
  parser.addFilter(definitionFilterPredicates, "without_environment_any", "self", cast[pointer](DefinitionFilterPredicate(predWithoutEnvironmentAny)), "Return true if any of the environmental conditions listed do not exist in the owning entity's surroundings.")
  parser.addFilter(definitionFilterPredicates, "without_environment_every", "self", cast[pointer](DefinitionFilterPredicate(predWithoutEnvironmentEvery)), "Return true if all of the environmental conditions listed do not exist in the owning entity's surroundings.")
  parser.addFilter(definitionFilterPredicates, "target_with_item", "target", cast[pointer](DefinitionFilterPredicate(predWithItem)), "Returns true if any of the items listed is in the owning entity's targets hands.")
  parser.addFilter(definitionFilterPredicates, "target_without_item", "target", cast[pointer](DefinitionFilterPredicate(predWithoutItem)), "Returns true if all of the items listed aren't in the owning entity's targets hands.")
  parser.addFilter(definitionFilterPredicates, "target_with_armor", "target", cast[pointer](DefinitionFilterPredicate(predWithArmor)), "Returns true if any of the items listed are being worn by the owning entity's target.")
  parser.addFilter(definitionFilterPredicates, "target_without_armor", "target", cast[pointer](DefinitionFilterPredicate(predWithoutArmor)), "Returns true if all of the items listed aren't being worn by the owning entity's target.")
  parser.addFilter(definitionFilterPredicates, "target_with_equipment", "target", cast[pointer](DefinitionFilterPredicate(predWithEquipment)), "Returns true if all of the items listed are either in the hands or being worn by the owning entity's target.")
  parser.addFilter(definitionFilterPredicates, "target_without_equipment", "target", cast[pointer](DefinitionFilterPredicate(predWithoutEquipment)), "Returns true if all of the items listed aren't in the hands or being worn by the owning entity's target.")
  parser.addFilter(definitionFilterPredicates, "target_with_components", "target", cast[pointer](DefinitionFilterPredicate(predWithComponents)), "Returns true if the owning entity's target has all the components listed.")
  parser.addFilter(definitionFilterPredicates, "target_without_components", "target", cast[pointer](DefinitionFilterPredicate(predWithoutComponents)), "Returns true if the owning entity's target has none of the components listed.")
  parser.addFilter(definitionFilterPredicates, "target_with_families", "target", cast[pointer](DefinitionFilterPredicate(predWithFamilies)), "Returns true if the owning entity's target has any of the families listed.")
  parser.addFilter(definitionFilterPredicates, "target_without_families", "target", cast[pointer](DefinitionFilterPredicate(predWithoutFamilies)), "Returns true if the owning entity's target has none of the families listed.")
  parser.addFilter(definitionFilterPredicates, "target_with_variant", "target", cast[pointer](DefinitionFilterPredicate(predWithVariant)), "Returns true if the owning entity's target is a variant.")
  parser.addFilter(definitionFilterPredicates, "target_without_variant", "target", cast[pointer](DefinitionFilterPredicate(predWithoutVariant)), "Returns true if the owning entity's target is not a variant.")
  parser.addFilter(definitionFilterPredicates, "target_with_color", "target", cast[pointer](DefinitionFilterPredicate(predWithColor)), "Returns true if the owning entity's target is of a specific color.")
  parser.addFilter(definitionFilterPredicates, "target_without_color", "target", cast[pointer](DefinitionFilterPredicate(predWithoutColor)), "Returns true if the owning entity's target is not of a specific color.")
  parser.addFilter(definitionFilterPredicates, "other_with_item", "other", cast[pointer](DefinitionFilterPredicate(predWithItem)), "Return true if any of the items listed is in the hands of the entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_without_item", "other", cast[pointer](DefinitionFilterPredicate(predWithoutItem)), "Return true if all of the items listed aren't in the hands of the entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_with_armor", "other", cast[pointer](DefinitionFilterPredicate(predWithArmor)), "Return true if any of the items listed are being worn by entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_without_armor", "other", cast[pointer](DefinitionFilterPredicate(predWithoutArmor)), "Return true if all of the items listed aren't being worn by the entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_with_equipment", "other", cast[pointer](DefinitionFilterPredicate(predWithEquipment)), "Return true if all of the items listed are either in the hands or being worn by the entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_without_equipment", "other", cast[pointer](DefinitionFilterPredicate(predWithoutEquipment)), "Return true if all of the items listed aren't in the hands or being worn by the entity being filtered.")
  parser.addFilter(definitionFilterPredicates, "other_with_components", "other", cast[pointer](DefinitionFilterPredicate(predWithComponents)), "Returns true if the entity being filtered has all the components listed.")
  parser.addFilter(definitionFilterPredicates, "other_without_components", "other", cast[pointer](DefinitionFilterPredicate(predWithoutComponents)), "Returns true if the entity being filtered has none of the components listed.")
  parser.addFilter(definitionFilterPredicates, "other_with_families", "other", cast[pointer](DefinitionFilterPredicate(predWithFamilies)), "Returns true if the entity being filtered has any of the families listed.")
  parser.addFilter(definitionFilterPredicates, "other_without_families", "other", cast[pointer](DefinitionFilterPredicate(predWithoutFamilies)), "Returns true if the entity being filtered has none of the families listed.")
  parser.addFilter(definitionFilterPredicates, "other_is_owner", "other", cast[pointer](DefinitionFilterPredicate(predOtherIsOwner)), "Returns true if the entity being filtered is owned by this entity.")
  parser.addFilter(definitionFilterPredicates, "other_is_target", "other", cast[pointer](DefinitionFilterPredicate(predOtherIsTarget)), "Returns true if the entity being filtered is this entity's current target.")
  parser.addFilter(definitionFilterPredicates, "other_is_in_caravan", "other", cast[pointer](DefinitionFilterPredicate(predInCaravan)), "Returns true if the entity being filtered is in a caravan.")
  parser.addFilter(definitionFilterPredicates, "other_is_not_in_caravan", "other", cast[pointer](DefinitionFilterPredicate(predNotInCaravan)), "Returns true if the entity being filtered is not in a caravan.")
  parser.addFilter(definitionFilterPredicates, "other_with_variant", "other", cast[pointer](DefinitionFilterPredicate(predWithVariant)), "Returns true if the entity being filtered is a variant.")
  parser.addFilter(definitionFilterPredicates, "other_without_variant", "other", cast[pointer](DefinitionFilterPredicate(predWithoutVariant)), "Returns true if the entity being filtered is not a variant.")
  parser.addFilter(definitionFilterPredicates, "other_with_color", "other", cast[pointer](DefinitionFilterPredicate(predWithColor)), "Returns true if the entity being filtered is of a specific color.")
  parser.addFilter(definitionFilterPredicates, "other_without_color", "other", cast[pointer](DefinitionFilterPredicate(predWithoutColor)), "Returns true if the entity being filtered is not of a specific color.")
  parser.addFilter(definitionFilterPredicates, "is_world_difficulty", "", cast[pointer](DefinitionFilterPredicate(predIsWorldDifficulty)), "Returns true if the world has the specified difficulty set.")
  parser.addFilter(definitionFilterPredicates, "is_not_world_difficulty", "", cast[pointer](DefinitionFilterPredicate(predIsNotWorldDifficulty)), "Returns true if the world does not have the specified difficulty set.")
  parser.addFilter(definitionFilterPredicates, "is_game_rule_true", "", cast[pointer](DefinitionFilterPredicate(predIsGameRuleTrue)), "Returns true if the specified game rule is active.")
  parser.addFilter(definitionFilterPredicates, "is_game_rule_false", "", cast[pointer](DefinitionFilterPredicate(predIsGameRuleFalse)), "Returns true if the specified game rule is not active.")
