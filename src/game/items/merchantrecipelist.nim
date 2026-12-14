import api

proc construct(self: MerchantRecipeList) {.impl: "merchantrecipelist_construct".} =
  self.recipes = @[]

proc construct(self: MerchantRecipeList, tag: CompoundTag) {.impl: "merchantrecipelist_constructV2".} =
  self.recipes = @[]
  MerchantRecipeList_load(self, tag)

proc getRecipeFor(self: MerchantRecipeList, buyA: ptr ItemInstance, buyB: ptr ItemInstance, index: int32): ptr MerchantRecipe {.impl: "merchantrecipelist_getRecipeFor".} =
  if index >= 0 and index < int32(self.recipes.len):
    let r = addr self.recipes[index]
    let a = r[].getBuyAItem()
    if buyA.item == a.item and
        (not a[].hasUserData() or (buyA[].hasUserData() and buyA[].hasSameUserData(a[]))) and
        (((buyB == nil or buyB[].isNull()) and not r[].hasSecondaryBuyItem()) or
          (r[].hasSecondaryBuyItem() and buyB.item == r[].getBuyBItem().item and
            (not r[].getBuyBItem()[].hasUserData() or
              (buyB[].hasUserData() and buyB[].hasSameUserData(r[].getBuyBItem()[]))))) and
        a.count <= buyA.count:
      if not r[].hasSecondaryBuyItem():
        return r
      if r[].getBuyBItem().count <= buyB.count:
        return r
    return nil
  var i = 0
  while i < self.recipes.len:
    let r = addr self.recipes[i]
    let a = r[].getBuyAItem()

    if buyB.item == a.item and
        (not a[].hasUserData() or (buyB[].hasUserData() and buyB[].hasSameUserData(a[]))) and
        a.count <= buyA.count and
        not r[].hasSecondaryBuyItem() and buyB.item == r[].getBuyBItem().item and
        (not r[].getBuyBItem()[].hasUserData() or
          (buyB[].hasUserData() and buyB[].hasSameUserData(r[].getBuyBItem()[]))) and
        r[].getBuyBItem().count <= buyB.count:
      return r
    inc i
  nil

proc isRequiredItem(self: MerchantRecipeList, a: ItemInstance, b: ItemInstance): bool {.impl: "merchantrecipelist_isRequiredItem".} =
  if a.item == b.item:
    if not b.hasUserData():
      return true
    if not a.hasUserData():
      return false
    return a.hasSameUserData(b)
  false

proc addIfNewOrBetter(self: MerchantRecipeList, recipe: var MerchantRecipe) {.impl: "merchantrecipelist_addIfNewOrBetter".} =
  var i = 0
  while i < self.recipes.len:
    if recipe.isSameButBetter(self.recipes[i]):
      discard self.recipes[i].buyA.assign(recipe.buyA)
      discard self.recipes[i].buyB.assign(recipe.buyB)
      discard self.recipes[i].sell.assign(recipe.sell)
      self.recipes[i].rewardExp = recipe.rewardExp
      self.recipes[i].uses = recipe.uses
      self.recipes[i].maxUses = recipe.maxUses
    inc i

  self.recipes.add(initMerchantRecipe(recipe))

proc getMatchingRecipeFor(self: MerchantRecipeList, buyA: ptr ItemInstance, buyB: ptr ItemInstance, sell: ptr ItemInstance): ptr MerchantRecipe {.impl: "merchantrecipelist_getMatchingRecipeFor".} =
  var i = 0
  while i < self.recipes.len:
    let r = addr self.recipes[i]
    if buyA.item == r[].getBuyAItem().item and r[].getBuyAItem().count <= buyA.count and
        sell.item == r[].getSellItem().item:
      if not r[].hasSecondaryBuyItem():
        return r
      if buyB != nil and buyB.item == r[].getBuyBItem().item and r[].getBuyBItem().count <= buyB.count:
        return r
    inc i
  nil

proc load(self: MerchantRecipeList, tag: CompoundTag) {.impl: "merchantrecipelist_load".} =
  self.recipes.setLen(0)
  let list = tag.getList("Recipes")
  if list != nil:
    var i = 0'i32
    while i < list.size():
      self.recipes.add(initMerchantRecipe(list.getCompound(cast[uint32](i))))
      inc i

proc createTag(self: MerchantRecipeList): CompoundTag {.impl: "merchantrecipelist_createTag".} =
  result = newCompoundTag()
  let list = newListTag()
  for i in 0 ..< self.recipes.len:
    list.add(self.recipes[i].createTag())
  result.put("Recipes", list)

proc destruct(self: MerchantRecipeList) {.impl: "merchantrecipelist_destruct".} =
  self.recipes = @[]
