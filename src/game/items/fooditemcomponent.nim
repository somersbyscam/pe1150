import api
import game/components/componentstypes

proc construct(self: var FoodItemComponent, item: Item) {.impl: "fooditemcomponent_construct".} =
  self.item = item
  self.nutrition = 0
  self.saturationModifier = 1.0
  self.isMeat = false
  self.eatSound = "random.burp"
  self.usingConvertsTo = ""
  self.effects = @[]

proc init(self: var FoodItemComponent, data: var JsonValue): bool {.impl: "fooditemcomponent_init".} =
  self.nutrition = data["nutrition"].asInt(0)
  if data["saturation_modifier"].isString():
    self.saturationModifier = GlobalScope.foodSaturationFromString(data["saturation_modifier"].asString(""))
  else:
    self.saturationModifier = data["saturation_modifier"].asFloat(FoodConstants.FOOD_SATURATION_NORMAL)
  self.isMeat = data["is_meat"].asBool(false)
  self.usingConvertsTo = data["using_converts_to"].asString("")
  self.eatSound = data["eat_sound"].asString("random.burp")
  FoodItemComponent.loadEffects(self.effects, data["effects"])
  true

proc loadEffects(T: typedesc[FoodItemComponent], effects: var seq[FoodItemComponentEffect], data: var JsonValue) {.impl: "fooditemcomponent_loadEffects".} =
  for entry in data.mitems:
    let name = Util.toLower(entry["name"].asString(""))
    let effect = MobEffect.getByName(name)
    if effect != nil:
      let id = effect.getId()
      let description = effect.getDescriptionId()
      let duration = entry["duration"].asInt(1)
      let amplifier = entry["amplifier"].asInt(1)
      let chance = entry["chance"].asFloat(1.0'f32)
      effects.add(FoodItemComponentEffect(descriptionId: description, id: id, duration: duration *% 0x14, amplifier: amplifier, chance: chance))

proc getNutrition(self: FoodItemComponent): int32 {.impl: "fooditemcomponent_getNutrition".} = self.nutrition

proc getSaturationModifier(self: FoodItemComponent): float32 {.impl: "fooditemcomponent_getSaturationModifier".} = self.saturationModifier

proc use(self: var FoodItemComponent, inst: var ItemInstance, player: Player) {.impl: "fooditemcomponent_use".} =
  if not player.abilities.getBool(Abilities.INVULNERABLE):
    if not player.isHungry() and inst.getId() != int32(Item.mApple_gold.id) and inst.getId() != int32(Item.mApple_enchanted.id):
      return
    player.startUsingItem(inst, inst.getMaxUseDuration())

proc useOn(self: var FoodItemComponent, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickPos: Vec3): bool {.impl: "fooditemcomponent_useOn".} = false

proc useTimeDepleted(self: var FoodItemComponent, inst: var ItemInstance, player: Player, level: Level): Item {.impl: "fooditemcomponent_useTimeDepleted".} =
  self.applyEatEffects(inst, player, level)
  player.eat(inst)
  player.useItem(inst)
  level.broadcastSoundEvent(player.getRegion(), LevelSoundEvent(0x50), player.getAttachPos(EntityLocation(3)), -1, EntityType(1), false, false)
  if self.usingConvertsTo.len != 0:
    return Item.lookupByName(self.usingConvertsTo, true)
  nil

proc applyEatEffects(self: var FoodItemComponent, inst: var ItemInstance, player: Player, level: Level) {.impl: "fooditemcomponent_applyEatEffects".} =
  if level.isClientSide():
    return
  for effect in self.effects:
    var apply = zfEq(effect.chance, 1.0'f32)
    if not apply:
      let roll = float32(float64(level.getRandom().genrand_int32()) * 2.3283064365386963e-10)
      apply = not (roll > effect.chance)
    if apply:
      player.addEffect(initMobEffectInstance(effect.id, effect.duration, effect.amplifier))
