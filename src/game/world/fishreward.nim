import api

proc destruct(self: FishReward) {.impl: "fishreward_destruct".} =
  discard

proc setDamage(self: FishReward, damage: float32) {.impl: "fishreward_setDamage".} =
  self.damage = damage

proc setEnchanted(self: FishReward) {.impl: "fishreward_setEnchanted".} =
  self.enchanted = true

proc construct(self: FishReward, item: ItemInstance, weight: int32) {.impl: "fishreward_construct".} =
  self.weight = weight
  construct(self.item, item)
  self.damage = 0
  self.enchanted = false

proc getItem(self: FishReward, random: var Random): ItemInstance {.impl: "fishreward_getItem".} =
  construct(result, self.item)
  if not (0.0'f32 >= self.damage):
    let maxDamage = self.item.getMaxDamage()
    let limit = cast[uint32](ftoi(float32(maxDamage) * self.damage))
    var spread = 1'u32
    if limit != 0:
      spread = random.genrand_int32() mod limit + 1
    let itemMax = result.getMaxDamage()
    var loss = 0'u32
    if spread != 0:
      loss = random.genrand_int32() mod spread
    let aux = cast[uint32](itemMax) - loss
    var value = 1'u32
    if aux != 0 and cast[int32](loss) <= itemMax:
      value = aux
    if cast[int32](limit) < cast[int32](aux):
      value = limit
    result.setAuxValue(cast[int16](value))
  if self.enchanted:
    EnchantUtils.randomlyEnchant(result, 30, 0, false)
