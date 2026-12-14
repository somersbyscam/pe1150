import api
import gfx/entity/gfxentitytypes
import gamemath

proc construct(self: HudBubblesRenderer) {.impl: "hudbubblesrenderer_construct".} = self.bubbles = @[]

proc destruct(self: HudBubblesRenderer) {.impl: "hudbubblesrenderer_destruct".} = discard

proc clone(self: HudBubblesRenderer): UICustomRenderer {.impl: "hudbubblesrenderer_clone".} = newHudBubblesRenderer()

proc render(self: HudBubblesRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudbubblesrenderer_render".} =
  let player = client.getLocalPlayer()
  if player.isCreative() or player.getStatusFlag(EntityFlags(0x21)):
    return
  var area = initRectangleArea()
  let top = owner.getPosition().y
  let full = ftoi(ceil(float32(int32(player.entityData.getShort(7'u16)) - 2) * 10.0'f32 /
    float32(player.entityData.getShort(0x2b'u16))))
  let scaled = float32(player.entityData.getShort(7'u16)) * 10.0'f32
  let popping = ftoi(ceil(scaled / float32(player.entityData.getShort(0x2b'u16)) - float32(full)))
  self.bubbles.setLen(0)
  let total = popping +% full
  if total > 0:
    let y = ftoi(top)
    var offset = -8'i32
    for i in 0'i32 ..< total:
      let origin = ftoi(owner.getPosition().x)
      let x = offset +% origin
      self.bubbles.add BlitParams(x: x, y: y, u: (if i < full: 0x10'i32 else: 0x19'i32), v: 0x12, width: 9, height: 9)
      area = area.unionRects(initRectangleArea(float32(x), float32(y), float32(offset +% 9 +% origin), float32(y +% 9), true))
      offset = offset -% 8
  renderAabb = area
  ScreenRenderer.singleton()[].blit(client.getGuiData().getIconTex(), self.bubbles)
