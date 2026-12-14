import api
import gfx/entity/gfxentitytypes

proc construct(self: HudHungerRenderer) {.impl: "hudhungerrenderer_construct".} = self.icons = @[]

proc destruct(self: HudHungerRenderer) {.impl: "hudhungerrenderer_destruct".} = discard

proc clone(self: HudHungerRenderer): UICustomRenderer {.impl: "hudhungerrenderer_clone".} = newHudHungerRenderer()

proc update(self: HudHungerRenderer, client: ClientInstance, owner: UIControl): bool {.impl: "hudhungerrenderer_update".} =
  inc self.tickCount
  true

proc render(self: HudHungerRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudhungerrenderer_render".} =
  let player = client.getLocalPlayer()
  if player.isCreative():
    return
  var area = initRectangleArea()
  let food = ftoi(player.getAttribute(Player.HUNGER).getCurrentValue())
  let saturation = ftoi(player.getAttribute(Player.SATURATION).getCurrentValue())
  var random: Random
  construct(random)
  let count = FoodConstants.MAX_FOOD div 2
  let position = owner.getPosition()
  let originX = ftoi(position.x)
  let originY = ftoi(position.y)
  let starving = player.hasEffect(MobEffect.HUNGER)
  self.icons.setLen(0)
  if count > 0:
    let fill = if starving: 0x34'i32 else: 0x10'i32
    let back = if starving: 0x85'i32 else: 0x10'i32
    var edge = originX
    var step = 1'i32
    for i in 0'i32 ..< count:
      let x = edge -% 8
      var y = originY
      if saturation <= 0 and self.tickCount mod (food *% 3 +% 1) == 0:
        y = int32(random.genrand_int32() and 1'u32) +% (originY -% 1)
      self.icons.add BlitParams(x: x, y: y, u: back, v: 0x1b, width: 9, height: 9)
      if step < food:
        self.icons.add BlitParams(x: x, y: y, u: fill +% 0x24, v: 0x1b, width: 9, height: 9)
      elif food == step:
        self.icons.add BlitParams(x: x, y: y, u: fill +% 0x2d, v: 0x1b, width: 9, height: 9)
      area = area.unionRects(initRectangleArea(float32(x), float32(y), float32(edge +% 1), float32(y +% 9), true))
      step = step +% 2
      edge = x
  renderAabb = area
  ScreenRenderer.singleton()[].blit(client.getGuiData().getIconTex(), self.icons)
