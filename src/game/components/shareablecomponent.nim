import api
import game/components/componentstypes

proc construct(self: var ShareableComponent, entity: Entity) {.impl: "shareablecomponent_construct".} = self.entity = entity

proc initFromDefinition(T: typedesc[ShareableComponent]) {.impl: "shareablecomponent_initFromDefinition".} = discard

proc matchesData(item: ItemInstance): bool =
  var flag = true
  if item.isStackedByData():
    flag = item.isDamageableItem()
  flag

proc willPickup(self: ShareableComponent, item: ItemInstance): bool {.impl: "shareablecomponent_willPickup".} =
  let list = self.entity.description.shareables
  if list != nil:
    for s in list.items:
      let flag = matchesData(item)
      let id = item.getId()
      if not flag and id == s.itemId:
        if item.getAuxValue() == s.itemAux:
          return true
      elif id == s.itemId:
        return true
  false

proc wantsMore(self: ShareableComponent, item: ItemInstance): int32 {.impl: "shareablecomponent_wantsMore".} =
  if self.entity.description.shareables == nil or self.entity.getContainerComponent() == nil:
    return 0
  var want = 0'i32
  for s in self.entity.description.shareables.items:
    let flag = matchesData(item)
    let id = item.getId()
    if (not flag and id == s.itemId and item.getAuxValue() == s.itemAux) or (flag and id == s.itemId):
      want = s.wantAmount
      break
  if want <= 0:
    return 0
  let left = want - self.entity.getContainerComponent().countItemsOfType(item)
  if left < 0: 0 else: left

proc hasSurplus(self: ShareableComponent, item: ItemInstance, a1: bool): uint32 {.impl: "shareablecomponent_hasSurplus".} =
  var scratch = initItemInstance()
  self.hasSurplus(item, scratch, a1)

proc hasSurplus(self: ShareableComponent, item: ItemInstance, outItem: var ItemInstance, a2: bool): uint32 {.impl: "shareablecomponent_hasSurplusV2".} =
  var keep = if a2: int32(item.count) else: 0'i32
  if self.entity.description.shareables == nil or self.entity.getContainerComponent() == nil:
    return 0
  var craftId = -1'i32
  var craftAux = -1'i32
  for s in self.entity.description.shareables.items:
    var found = false
    if not item.isStackedByData():
      found = item.getId() == s.itemId
    else:
      let damageable = item.isDamageableItem()
      let id = item.getId()
      if damageable or id != s.itemId:
        found = id == s.itemId
      else:
        found = item.getAuxValue() == s.itemAux
    if found:
      keep = s.surplusAmount
      craftId = s.craftIntoId
      craftAux = s.craftIntoAux
      break
  if keep < 1:
    return 0
  let have = self.entity.getContainerComponent().countItemsOfType(item)
  if have - keep == 0 or keep > have:
    return 0
  let half = have shr 1
  if craftId < 0:
    discard outItem.assign(item)
    var count = if half >= int32(item.getMaxStackSize()): item.getMaxStackSize() else: uint8(half and 0xff)
    if count > outItem.getMaxStackSize():
      count = outItem.getMaxStackSize()
    outItem.count = count
  else:
    var made = initItemInstance(craftId, 1, craftAux)
    discard outItem.assign(made)
    let recipe = Recipes.getInstance().getRecipeFor(outItem)
    if recipe != nil and not recipe.isMultiRecipe():
      let qty = recipe.countQuantityOfIngredient(item)
      if 0 < qty:
        let q = half div qty
        var count = uint8(cast[uint32](q) and 0xff)
        if count > outItem.getMaxStackSize():
          count = outItem.getMaxStackSize()
        outItem.count = count
        return cast[uint32](q)
  cast[uint32](have - keep)
