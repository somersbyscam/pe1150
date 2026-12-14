import api

proc construct(self: HudArmorRenderer) {.impl: "hudarmorrenderer_construct".} = discard

proc destruct(self: HudArmorRenderer) {.impl: "hudarmorrenderer_destruct".} = discard

proc clone(self: HudArmorRenderer): UICustomRenderer {.impl: "hudarmorrenderer_clone".} = newHudArmorRenderer()

proc render(self: HudArmorRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudarmorrenderer_render".} =
  let renderer = ScreenRenderer.singleton()
  let texture = client.getGuiData().getIconTex()
  let player = client.getLocalPlayer()
  var area: RectangleArea
  construct(area)
  if not player.isCreative():
    let absorption = player.getAttribute(SharedAttributes.ABSORPTION).getCurrentValue()
    let armor = client.getLocalPlayer().getArmorValue()
    let maxHealth = player.getAttribute(SharedAttributes.HEALTH).getMaxValue()
    let sum = float32(ftoi(maxHealth)) + absorption
    var hearts = ftoi(sum)
    if zfNe(float32(hearts), sum):
      hearts = hearts +% 1
    if 1 < hearts:
      hearts = hearts div 2
      let rows = float32(hearts) * 0.1'f32
      let whole = ftoi(rows)
      let rowCount = whole + int32(zfNe(float32(whole), rows))
      if armor >= 1:
        var threshold = hearts * 2 - 1
        var index = hearts
        while true:
          let x = ftoi(owner.getPosition().x) +% ((index - 1) mod 10) * 8
          let direction = if client.getOptions().getUIProfile() == 0: 1'i32 else: -1'i32
          let y = ftoi(owner.getPosition().y) -% direction * rowCount * 10
          var u = -1'i32
          if threshold < armor:
            u = 0x22
          elif threshold == armor:
            u = 0x19
          elif armor < threshold and threshold < 0x15:
            u = 0x10
          if u >= 0:
            renderer[].blit(texture, x, y, u, 9'i32, 9'i32, 9'i32, 0'i32, 0'i32, nil)
            area = area.unionRects(initRectangleArea(float32(x), float32(y), float32(x +% 9), float32(y +% 9), true))
          threshold -= 2
          let next = index - 1
          let more = 0 < index
          index = next
          if not (next != 0 and more):
            break
    renderAabb = area
