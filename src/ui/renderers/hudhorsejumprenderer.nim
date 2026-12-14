import api

proc construct(self: HudHorseJumpRenderer) {.impl: "hudhorsejumprenderer_construct".} = discard

proc destruct(self: HudHorseJumpRenderer) {.impl: "hudhorsejumprenderer_destruct".} = discard

proc clone(self: HudHorseJumpRenderer): UICustomRenderer {.impl: "hudhorsejumprenderer_clone".} = newHudHorseJumpRenderer()

proc render(self: HudHorseJumpRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudhorsejumprenderer_render".} =
  let renderer = ScreenRenderer.singleton()
  let guiData = client.getGuiData()
  let player = client.getLocalPlayer()
  let jump = player.getJumpRidingScale()
  let mount = player.ride
  if mount == nil or not mount.canPowerJump():
    return

  let scale = if 1.0'f32 < jump: 1.0'f32 else: maxss(0.0'f32, jump)
  if not (scale > 0.0'f32):
    if not client.getLocalPlayer().isCreative():
      return
  let x = ftoi(owner.getPosition().x)
  let y = ftoi(owner.getPosition().y)
  let filled = ftoi(scale * 182.0'f32)
  discard client.isVRClient()
  renderer[].blit(guiData.getIconTex(), x -% 0x5a +% filled, y, filled, 0x54'i32, 0xb6'i32 -% filled, 5'i32, 0'i32, 0'i32, nil)
  renderer[].blit(guiData.getIconTex(), x -% 0x5a, y, 0'i32, 0x59'i32, filled, 5'i32, 0'i32, 0'i32, nil)
  renderAabb = initRectangleArea(float32(x -% 0x5a), float32(y), float32(x +% 0x5c), float32(y +% 5), true)
