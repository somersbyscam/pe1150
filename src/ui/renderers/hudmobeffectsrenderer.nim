import api
import gfx/render/gfxrendertypes

proc construct(self: HudMobEffectsRenderer) {.impl: "hudmobeffectsrenderer_construct".} = discard

proc destruct(self: HudMobEffectsRenderer) {.impl: "hudmobeffectsrenderer_destruct".} = discard

proc clone(self: HudMobEffectsRenderer): UICustomRenderer {.impl: "hudmobeffectsrenderer_clone".} = newHudMobEffectsRenderer()

proc scaledArea(area: RectangleArea): RectangleArea =
  let x0 = area.x0 * GuiData.getInvGuiScale()
  let y0 = area.y0 * GuiData.getInvGuiScale()
  let x1 = area.x1 * GuiData.getInvGuiScale()
  let y1 = area.y1 * GuiData.getInvGuiScale()
  initRectangleArea(x0, y0, x1, y1, true)

proc render(self: HudMobEffectsRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "hudmobeffectsrenderer_render".} =
  let material = ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(5))
  if client.isVRClient() and not client.isLivingroomMode():
    client.getMobEffectsLayout()[].setOffsetToStartingPositionX(cvttss2si32(owner.getPosition().x) +% -100)
    client.getMobEffectsLayout()[].setOffsetToStartingPositionY(cvttss2si32(owner.getPosition().y) +% 0x32)
  else:
    client.getMobEffectsLayout()[].setOffsetToStartingPositionX(cvttss2si32(owner.getPosition().x))
    client.getMobEffectsLayout()[].setOffsetToStartingPositionY(cvttss2si32(owner.getPosition().y))
  client.getMobEffectsLayout()[].setWidth(cvttss2si32(owner.getSize().x))
  client.getMobEffectsLayout()[].setHeight(cvttss2si32(owner.getSize().y))
  var area = initRectangleArea()
  let effects = addr client.getLocalPlayer().getAllEffects()
  let infos = addr client.getMobEffectsLayout()[].getEffectsDisplayInfo()
  let tessellator = Tessellator.instance
  var index = 1
  while index < infos[].len:
    if index >= effects[].len:
      break
    let effect = addr effects[][index]
    let texture = client.getGuiData().getGuiTex()
    if effect[] != MobEffectInstance.NO_EFFECT and MobEffect.mMobEffects[index].hasIcon():
      let icon = MobEffect.mMobEffects[index].getIcon()
      var duration = 0'i32
      if effect[] != MobEffectInstance.NO_EFFECT:
        duration = effect[].getDuration()
      tessellator.begin(0'i32)
      AbstractScreen.drawRectangleArea(tessellator, infos[][index].iconArea, 0x90'i32, 0xb8'i32, 22'f32, 0'f32)
      ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32))
      tessellator.draw(material, texture)
      area = area.unionRects(scaledArea(infos[][index].iconArea))
      tessellator.begin(0'i32)
      if duration <= 199:
        let wave = Math.mSin[int(cvttss2si32(float32(duration) * cast[float32](0x3e4ccccd'u32) * Math.PI * Math.mSinScale + 16384'f32) and 0xffff)]
        tessellator.colorABGR(cvttss2si32(wave * 63.75'f32 + 127.5'f32) shl 24)
        ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: wave * 0.25'f32 + 0.5'f32))
      AbstractScreen.drawRectangleArea(tessellator, infos[][index].area, (icon mod 8) * 18, (icon div 8) * 18 + 0xb8, 18'f32, 0'f32)
      tessellator.draw(material, texture)
      area = area.unionRects(scaledArea(infos[][index].area))
    inc index
  renderAabb = area
