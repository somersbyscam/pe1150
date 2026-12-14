import api

proc construct(self: HotBarCooldownRenderer) {.impl: "hotbarcooldownrenderer_construct".} = construct(HotBarWipeRenderer(self))

proc destruct(self: HotBarCooldownRenderer) {.impl: "hotbarcooldownrenderer_destruct".} = discard

proc clone(self: HotBarCooldownRenderer): UICustomRenderer {.impl: "hotbarcooldownrenderer_clone".} = newHotBarCooldownRenderer()

proc render(self: HotBarCooldownRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hotbarcooldownrenderer_render".} = self.renderCooldownProgress(client, owner, renderAabb)

proc renderCooldownProgress(self: HotBarCooldownRenderer, client: ClientInstance, owner: UIControl, renderAabb: var RectangleArea) {.impl: "hotbarcooldownrenderer_renderCooldownProgress".} =
  let player = client.getLocalPlayer()
  let item = addr player.getSupplies().getItem(self.getHotBarIndex(owner), ContainerID(0))
  if not item[].valid or item[].item == nil or item[].isNull():
    return
  let kind = item[].item.getCooldownType()
  if kind == -1:
    return
  let left = player.getItemCooldownLeft(CooldownType(kind))
  if left > 0:
    let total = item[].item.getCooldownTime()
    self.drawRectangle(owner, float32(left) / float32(total), Color(r: 1.0'f32, g: 1.0'f32, b: 1.0'f32, a: 1.0'f32), renderAabb)
