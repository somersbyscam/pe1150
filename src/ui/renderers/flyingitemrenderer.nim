import api
import uirendererstypes
import ui/components/controlhelpers

proc construct(self: FlyingItemRenderer) {.impl: "flyingitemrenderer_construct".} = self.flyingItems = @[]

proc destruct(self: FlyingItemRenderer) {.impl: "flyingitemrenderer_destruct".} = discard

proc clone(self: FlyingItemRenderer): UICustomRenderer {.impl: "flyingitemrenderer_clone".} = newFlyingItemRenderer()

proc update(self: FlyingItemRenderer, client: ClientInstance, owner: UIControl): bool {.impl: "flyingitemrenderer_update".} =
  var bag = owner.getPropertyBag()
  if bagInt(bag, "flying_item_count") != 0:
    self.addNewFlyingItems(bag)
  self.flyingItems.len != 0

proc addNewFlyingItems(self: FlyingItemRenderer, bag: var UIPropertyBag) {.impl: "flyingitemrenderer_addNewFlyingItems".} =
  let count = bagInt(bag, "flying_item_count")
  let idAux = cast[uint32](bagInt(bag, "flying_item_id_aux"))
  let originX = bagFloat(bag, "flying_item_origin_position_x")
  let originY = bagFloat(bag, "flying_item_origin_position_y")
  let customColor = bagInt(bag, "flying_item_custom_color", -1'i32)
  var item = initItemInstance(int32(idAux shr 16), 1'i32, int32(idAux and 0x7fff'u32))
  if customColor != -1:
    let tag = newCompoundTag()
    tag.putInt("customColor", customColor)
    item.setUserData(tag)
  var flying: UiFlyingItem
  flying.startTime = getTimeS()
  flying.item = initItemInstance()
  discard flying.item.assign(item)
  flying.glint = true
  if (idAux and 0x8000'u32) == 0'u32:
    flying.glint = item.isGlint()
  flying.originX = originX
  flying.originY = originY
  for i in 0'i32 ..< count:
    flying.destinationX = bagFloat(bag, "flying_item_destination_position_x" & $i)
    flying.destinationY = bagFloat(bag, "flying_item_destination_position_y" & $i)
    var entry: UiFlyingItem
    entry.item = initItemInstance(flying.item)
    entry.startTime = flying.startTime
    entry.originX = flying.originX
    entry.originY = flying.originY
    entry.destinationX = flying.destinationX
    entry.destinationY = flying.destinationY
    entry.glint = flying.glint
    self.flyingItems.add entry
  setBagInt(bag, "flying_item_count", 0'i32)

proc render(self: FlyingItemRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "flyingitemrenderer_render".} =
  let now = getTimeS()
  var index = 0
  while index != self.flyingItems.len:
    let elapsed = float32(now - self.flyingItems[index].startTime)
    if not (elapsed > cast[float32](0x3e99999a'u32)):
      var progress = elapsed * cast[float32](0x40555555'u32)
      progress = progress * progress
      let originX = self.flyingItems[index].originX
      let originY = self.flyingItems[index].originY
      let moveX = (self.flyingItems[index].destinationX - originX) * progress
      let moveY = (self.flyingItems[index].destinationY - originY) * progress
      let renderer = ItemRenderer.getInstance()
      renderer.renderGuiItemNew(self.flyingItems[index].item, 0'i32, originX + 7'f32 + moveX, originY + 8'f32 + moveY,
        1'f32, 1'f32, 1'f32, self.flyingItems[index].glint)
      inc index
    else:
      self.flyingItems.delete(index)

proc getBatchType(self: FlyingItemRenderer): int32 {.impl: "flyingitemrenderer_getBatchType".} = 0
