import api
import ui/core/uicoretypes
import ui/controllers/screenproperties

proc construct(self: HotBarDropRenderer) {.impl: "hotbardroprenderer_construct".} = construct(HotBarWipeRenderer(self))

proc destruct(self: HotBarDropRenderer) {.impl: "hotbardroprenderer_destruct".} = discard

proc clone(self: HotBarDropRenderer): UICustomRenderer {.impl: "hotbardroprenderer_clone".} = newHotBarDropRenderer()

proc render(self: HotBarDropRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hotbardroprenderer_render".} =
  let sprite = owner.getChildren()[^1].getComponent(SpriteComponent)
  let width = ftoi(owner.getSize().x)
  let slots = client.getGuiData().getNumSlots()
  let offset = self.getHotBarIndex(owner) *% width
  let last = (slots - 1) *% width
  var u = 0'i32
  if -1 < offset:
    u = offset
  if last < offset:
    u = last
  u += 2
  var shown = 0'i32
  if -1 < u:
    shown = u
  if last + 2 < u:
    shown = last + 2
  sprite.setUV(GlmVec2(x: float32(shown), y: 0.0'f32))
  self.renderDropProgress(client, owner, renderAabb)

proc renderDropProgress(self: HotBarDropRenderer, client: ClientInstance, owner: UIControl, renderAabb: var RectangleArea) {.impl: "hotbardroprenderer_renderDropProgress".} =
  let gui = client.getGuiData()
  let supplies = client.getLocalPlayer().getSupplies()
  let dropSlot = gui.getCurrentDropSlot()
  if dropSlot.slot < 0:
    return
  let item = addr supplies.getItem(dropSlot.slot, dropSlot.containerId)
  if not item[].valid or item[].item == nil or item[].isNull():
    return
  let index = owner.getPropertyBag().getInt("#collection_index", -1)
  if index == dropSlot.slot and gui.getCurrentDropTicks() > 0.0'f32:
    let color = Color(r: 0.0'f32, g: 1.0'f32, b: 0.0'f32, a: cast[float32](0x3f008081'u32))
    self.drawRectangle(owner, gui.getCurrentDropTicks() / GuiData.DropTicks, color, renderAabb)
