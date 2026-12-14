import api
import gfx/entity/gfxentitytypes
import gfx/render/gfxrendertypes

proc construct(self: HudHeartRenderer) {.impl: "hudheartrenderer_construct".} = self.icons = @[]

proc destruct(self: HudHeartRenderer) {.impl: "hudheartrenderer_destruct".} = discard

proc clone(self: HudHeartRenderer): UICustomRenderer {.impl: "hudheartrenderer_clone".} = newHudHeartRenderer()

proc render(self: HudHeartRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudheartrenderer_render".} =
  let now = getTimeS()
  let player = client.getLocalPlayer()
  if player.isCreative():
    return
  let ticks = ftoi(now * 20.0)
  var area = initRectangleArea()
  let invulnerable = player.invulnerableTime
  let health = player.getHealth()
  let lastHealth = player.unkcf4
  var random = seededRandom(cast[uint32](ticks *% 0x4c627'i32))
  let absorption = player.getAttribute(SharedAttributes.ABSORPTION).getCurrentValue()
  let maxHealth = cvttss2si32(player.getAttribute(SharedAttributes.HEALTH).getMaxValue())
  var regenIndex = -1'i32
  if player.hasEffect(MobEffect.REGENERATION):
    regenIndex = ticks mod int32(float64(maxHealth +% 5))
  var u = 0x34'i32
  if not player.hasEffect(MobEffect.POISON):
    u = if player.hasEffect(MobEffect.WITHER): 0x58'i32 else: 0x10'i32
  let sum = float32(maxHealth) + absorption
  var total = cvttss2si32(sum)
  if fne(float32(total), sum):
    total = total + 1
  var count = total div 2
  self.icons.setLen(0)
  if total >= 2:
    let flash = invulnerable > 9 and (invulnerable div 3) mod 2 == 1
    let container = int32(ord(flash)) * 9 + 0x10
    let absorptionOdd = cvttss2si32(absorption) mod 2
    var absorptionLeft = absorption
    var threshold = count * 2 - 1
    while true:
      let rowsExact = float32(count) * cast[float32](0x3dcccccd'u32)
      var rows = cvttss2si32(rowsExact)
      if zfNe(float32(rows), rowsExact):
        rows = rows + 1
      let index = count - 1
      let column = index mod 10
      let direction = if client.getOptions().getUIProfile() == 0: -1'i32 else: 1'i32
      let originX = cvttss2si32(owner.getPosition().x)
      let originY = cvttss2si32(owner.getPosition().y)
      var y = (rows * 10 - 10) * direction +% originY
      if health <= 4:
        y = y +% int32(random.genrand_int32() and 1'u32) -% 1
      let x = originX +% column * 8
      if index == regenIndex:
        y = y +% 2
      self.icons.add BlitParams(x: x, y: y, u: container, v: 0, width: 9, height: 9)
      if flash:
        if threshold < lastHealth:
          self.icons.add BlitParams(x: x, y: y, u: u + 0x36, v: 0, width: 9, height: 9)
        elif lastHealth == threshold:
          self.icons.add BlitParams(x: x, y: y, u: u + 0x3f, v: 0, width: 9, height: 9)
      if absorptionLeft > 0'f32:
        if zfEq(absorptionLeft, absorption) and absorptionOdd == 1:
          self.icons.add BlitParams(x: x, y: y, u: u + 0x99, v: 0, width: 9, height: 9)
        else:
          self.icons.add BlitParams(x: x, y: y, u: u + 0x90, v: 0, width: 9, height: 9)
        absorptionLeft = absorptionLeft + -2'f32
      elif threshold < health:
        self.icons.add BlitParams(x: x, y: y, u: u + 0x24, v: 0, width: 9, height: 9)
      elif health == threshold:
        self.icons.add BlitParams(x: x, y: y, u: u + 0x2d, v: 0, width: 9, height: 9)
      area = area.unionRects(initRectangleArea(float32(x), float32(y), float32(x +% 9), float32(y +% 9), true))
      threshold = threshold - 2
      count = index
      if index <= 0:
        break
  ScreenRenderer.singleton()[].blit(client.getGuiData().getIconTex(), self.icons)
  renderAabb = area
