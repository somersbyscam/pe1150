import api

proc destruct(self: var MerchantRecipe) {.impl: "merchantrecipe_destruct".} =
  destruct(self.sell)
  destruct(self.buyB)
  destruct(self.buyA)

proc construct(self: var MerchantRecipe, other: MerchantRecipe) {.impl: "merchantrecipe_construct".} =
  construct(self.buyA, other.buyA)
  construct(self.buyB, other.buyB)
  construct(self.sell, other.sell)
  self.rewardExp = other.rewardExp
  self.uses = other.uses
  self.maxUses = other.maxUses

proc construct(self: var MerchantRecipe, tag: CompoundTag) {.impl: "merchantrecipe_constructV2".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  self.uses = 0
  self.maxUses = 0
  self.rewardExp = false
  self.load(tag)

proc load(self: var MerchantRecipe, tag: CompoundTag) {.impl: "merchantrecipe_load".} =
  discard self.buyA.assign(ItemInstance.fromTag(tag.getCompound("buyA")))
  discard self.sell.assign(ItemInstance.fromTag(tag.getCompound("sell")))
  if tag.contains("buyB", TagType(10)):
    discard self.buyB.assign(ItemInstance.fromTag(tag.getCompound("buyB")))
  if tag.contains("uses", TagType(3)):
    self.uses = tag.getInt("uses")
  if tag.contains("maxUses", TagType(3)):
    self.maxUses = tag.getInt("maxUses")
  else:
    self.maxUses = 7
  if tag.contains("rewardExp", TagType(1)):
    self.rewardExp = tag.getBoolean("rewardExp")
  else:
    self.rewardExp = true

proc construct(self: var MerchantRecipe, buyA: ItemInstance, buyB: ItemInstance, sell: ItemInstance) {.impl: "merchantrecipe_constructV3".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(buyB)
  discard self.sell.assign(sell)
  self.uses = 0
  self.maxUses = 7
  self.rewardExp = true

proc init(self: var MerchantRecipe, buyA: ItemInstance, buyB: ItemInstance, sell: ItemInstance, uses: int32, maxUses: int32) {.impl: "merchantrecipe_init".} =
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(buyB)
  discard self.sell.assign(sell)
  self.uses = uses
  self.maxUses = maxUses
  self.rewardExp = true

proc construct(self: var MerchantRecipe, buyA: ItemInstance, buyB: ItemInstance, sell: ItemInstance, uses: int32, maxUses: int32) {.impl: "merchantrecipe_constructV4".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(buyB)
  discard self.sell.assign(sell)
  self.uses = uses
  self.maxUses = maxUses
  self.rewardExp = true

proc construct(self: var MerchantRecipe, buyA: ItemInstance, sell: ItemInstance) {.impl: "merchantrecipe_constructV5".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  self.uses = 0
  self.maxUses = 0
  self.rewardExp = false
  let none = initItemInstance()
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(none)
  discard self.sell.assign(sell)
  self.uses = 0
  self.maxUses = 7
  self.rewardExp = true

proc construct(self: var MerchantRecipe, buyA: ItemInstance, sell: Item) {.impl: "merchantrecipe_constructV6".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  self.uses = 0
  self.maxUses = 0
  self.rewardExp = false
  let none = initItemInstance()
  let sold = initItemInstance(sell)
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(none)
  discard self.sell.assign(sold)
  self.uses = 0
  self.maxUses = 7
  self.rewardExp = true

proc construct(self: var MerchantRecipe, buyA: ItemInstance, sell: Block) {.impl: "merchantrecipe_constructV7".} =
  construct(self.buyA)
  construct(self.buyB)
  construct(self.sell)
  self.uses = 0
  self.maxUses = 0
  self.rewardExp = false
  let none = initItemInstance()
  let sold = initItemInstance(sell)
  discard self.buyA.assign(buyA)
  discard self.buyB.assign(none)
  discard self.sell.assign(sold)
  self.uses = 0
  self.maxUses = 7
  self.rewardExp = true

proc getBuyAItem(self: var MerchantRecipe): ptr ItemInstance {.impl: "merchantrecipe_getBuyAItem".} =
  addr self.buyA

proc getBuyBItem(self: var MerchantRecipe): ptr ItemInstance {.impl: "merchantrecipe_getBuyBItem".} =
  addr self.buyB

proc getSellItem(self: var MerchantRecipe): ptr ItemInstance {.impl: "merchantrecipe_getSellItem".} =
  addr self.sell

proc hasSecondaryBuyItem(self: MerchantRecipe): bool {.impl: "merchantrecipe_hasSecondaryBuyItem".} =
  not self.buyB.isNull()

proc isSame(self: MerchantRecipe, other: MerchantRecipe): bool {.impl: "merchantrecipe_isSame".} =
  if self.buyA.item == nil or other.buyA.item != self.buyA.item:
    return false
  if not (MapItem.getMapId(other.buyA) == MapItem.getMapId(self.buyA)):
    return false
  if self.sell.item == nil or other.sell.item != self.sell.item:
    return false
  if not (MapItem.getMapId(other.sell) == MapItem.getMapId(self.sell)):
    return false
  if self.buyB.isNull() and other.buyB.isNull():
    return true
  if self.buyB.isNull():
    return false
  if other.buyB.isNull():
    return false
  if self.buyB.item == nil:
    return false
  if other.buyB.item != self.buyB.item:
    return false
  MapItem.getMapId(other.buyB) == MapItem.getMapId(self.buyB)

proc isSameButBetter(self: MerchantRecipe, other: MerchantRecipe): bool {.impl: "merchantrecipe_isSameButBetter".} =
  if not self.isSame(other):
    return false
  result = true
  if other.buyA.count <= self.buyA.count:
    if not self.buyB.isNull():
      result = self.buyB.count < other.buyB.count
    else:
      result = false

proc getUses(self: MerchantRecipe): int32 {.impl: "merchantrecipe_getUses".} = self.uses

proc getMaxUses(self: MerchantRecipe): int32 {.impl: "merchantrecipe_getMaxUses".} = self.maxUses

proc increaseUses(self: var MerchantRecipe) {.impl: "merchantrecipe_increaseUses".} =
  self.uses = self.uses +% 1

proc increaseMaxUses(self: var MerchantRecipe, amount: int32) {.impl: "merchantrecipe_increaseMaxUses".} =
  self.maxUses = self.maxUses +% amount

proc isDeprecated(self: MerchantRecipe): bool {.impl: "merchantrecipe_isDeprecated".} =
  if self.maxUses < 0:
    return false
  self.maxUses <= self.uses

proc shouldRewardExp(self: MerchantRecipe): bool {.impl: "merchantrecipe_shouldRewardExp".} = self.rewardExp

proc setUses(self: var MerchantRecipe, uses: int32) {.impl: "merchantrecipe_setUses".} =
  self.uses = uses

proc setMaxUses(self: var MerchantRecipe, maxUses: int32) {.impl: "merchantrecipe_setMaxUses".} =
  self.maxUses = maxUses

proc setRewardExp(self: var MerchantRecipe, v: bool) {.impl: "merchantrecipe_setRewardExp".} =
  self.rewardExp = v

proc createTag(self: MerchantRecipe): CompoundTag {.impl: "merchantrecipe_createTag".} =
  result = newCompoundTag()
  result.put("buyA", self.buyA.save())
  result.put("sell", self.sell.save())
  if not self.buyB.isNull():
    result.put("buyB", self.buyB.save())
  result.putInt("uses", self.uses)
  result.putInt("maxUses", self.maxUses)
  result.putBoolean("rewardExp", self.rewardExp)

proc construct2(self: var MerchantRecipe, other: var MerchantRecipe) {.impl: "merchantrecipe_construct2".} =
  construct(self.buyA, other.buyA)
  construct(self.buyB, other.buyB)
  construct(self.sell, other.sell)
  self.rewardExp = other.rewardExp
  self.uses = other.uses
  self.maxUses = other.maxUses
