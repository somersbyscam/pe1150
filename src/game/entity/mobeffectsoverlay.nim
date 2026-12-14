import api

func truncI(f: float32): int32 =
  if f >= -2147483648.0'f32 and f < 2147483648.0'f32: ftoi(f) else: low(int32)

proc construct(self: MobEffectsOverlay, client: ClientInstance) {.impl: "mobeffectsoverlay_construct".} =
  self.client = client
  self.displayInfo = @[]
  self.texture = newMceTexturePtr(client.getTextures(),
    ResourceLocation(path: "textures/gui/gui", fileSystem: ResourceFileSystem(0), unk8: ""), false)

proc destruct(self: MobEffectsOverlay) {.impl: "mobeffectsoverlay_destruct".} =
  destruct(self.texture)
  self.displayInfo = @[]

proc render(self: MobEffectsOverlay, a: float32) {.impl: "mobeffectsoverlay_render".} =
  let material = ScreenRenderer.singleton()[].getMaterial(ScreenRendererScreenMaterial(5))
  let effects = addr self.client.getLocalPlayer().getAllEffects()
  if self.displayInfo.len < 2:
    return
  var i = 1
  while true:
    if i >= effects[].len:
      return
    let effect = addr effects[][i]
    if effect[] != MobEffectInstance.NO_EFFECT and MobEffect.mMobEffects[i].hasIcon():
      let icon = MobEffect.mMobEffects[i].getIcon()
      let adjusted = icon +% cast[int32](cast[uint32](icon shr 31) shr 29)
      let u = (icon -% (adjusted and 0x7ffffff8'i32)) *% 18
      let v = (adjusted shr 3) *% 18
      var duration = 0'i32
      if effect[] != MobEffectInstance.NO_EFFECT:
        duration = effect[].getDuration()
      Tessellator.instance.begin(0'i32)
      AbstractScreen.drawRectangleArea(Tessellator.instance, self.displayInfo[i].iconArea, 0x90, 0xb8, 22'f32, 0'f32)
      ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 1'f32))
      Tessellator.instance.draw(material, self.texture)
      Tessellator.instance.begin(0'i32)
      if duration <= 199:
        let angle = ((float32(duration) * 0.20000000298023224'f32) * Math.PI) * Math.mSinScale + 16384'f32
        let s = Math.mSin[int(cast[uint32](truncI(angle)) and 0xffff'u32)]
        Tessellator.instance.colorABGR(cast[int32](cast[uint32](truncI(s * 63.75'f32 + 127.5'f32)) shl 24))
        ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: s * 0.25'f32 + 0.5'f32))
      AbstractScreen.drawRectangleArea(Tessellator.instance, self.displayInfo[i].area, u, v +% 0xb8, 18'f32, 0'f32)
      Tessellator.instance.draw(material, self.texture)
    inc i
    if not (i < self.displayInfo.len):
      break
