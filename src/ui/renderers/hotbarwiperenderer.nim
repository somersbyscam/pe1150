import api
import ui/components/controlhelpers
import ui/core/uicoretypes

proc construct(self: HotBarWipeRenderer) {.impl: "hotbarwiperenderer_construct".} = discard

proc destruct(self: HotBarWipeRenderer) {.impl: "hotbarwiperenderer_destruct".} = discard

proc getHotBarIndex(self: HotBarWipeRenderer, owner: UIControl): int32 {.impl: "hotbarwiperenderer_getHotBarIndex".} =
  owner.getParent().getComponent(GridItemComponent).getCollectionIndex()

proc getHotBarContainerID(self: HotBarWipeRenderer, owner: UIControl): int8 {.impl: "hotbarwiperenderer_getHotBarContainerID".} =
  if bagGetBool(owner.getParent().getPropertyBagConst().bag.json, "is_fixed_inventory", false):
    return 0x7b
  0

proc drawRectangle(self: HotBarWipeRenderer, owner: UIControl, progress: float32, color: Color, renderAabb: var RectangleArea) {.impl: "hotbarwiperenderer_drawRectangle".} =
  let x = ftoi(owner.getPosition().x + 2.0'f32)
  let bottom = ftoi(owner.getPosition().y + -2.0'f32 + owner.getSize().y)
  let top = bottom -% ftoi(progress * 17.0'f32)
  ScreenRenderer.singleton()[].fill(x, top, x +% 0x10, bottom, color)
  renderAabb = renderAabb.unionRects(initRectangleArea(float32(x), float32(top), float32(x +% 0x10), float32(bottom), true))
