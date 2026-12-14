import api

proc construct(self: ChorusFruit, name: string, id: int32) {.impl: "chorusfruit_construct".} =
  construct(Item(self), name, cast[int16](uint16(id and 0xffff)))
  self.useAnimation = UseAnimation(1)
  self.maxUseDuration = 0x20

proc use(self: ChorusFruit, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "chorusfruit_use".} =
  player.startUsingItem(inst, inst.getMaxUseDuration())
  addr inst

proc useTimeDepleted(self: ChorusFruit, inst: var ItemInstance, level: Level, player: Player) {.impl: "chorusfruit_useTimeDepleted".} =
  player.eat(4, FoodConstants.FOOD_SATURATION_LOW)
  player.useItem(inst)
  player.chorusFruitTeleport()

proc getCooldownType(self: ChorusFruit): int32 {.impl: "chorusfruit_getCooldownType".} = 0

proc getCooldownTime(self: ChorusFruit): int32 {.impl: "chorusfruit_getCooldownTime".} = 0x14

proc destruct(self: ChorusFruit) {.impl: "chorusfruit_destruct".} = Item_destruct(self)
