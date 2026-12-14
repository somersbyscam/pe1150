import api
import uirendererstypes
import ui/core/uicoretypes
import ui/components/controlhelpers

proc construct(self: PanoramaRenderer) {.impl: "panoramarenderer_construct".} =
  self.unk4 = 0
  self.unk8 = 0
  self.unkc = 0
  self.unk10 = false

proc construct(self: PanoramaRenderer, def: UIResolvedDef) {.impl: "panoramarenderer_constructV2".} =
  self.unk4 = 0
  self.unk8 = 0
  self.unkc = 0
  self.unk10 = false
  let rotation = def.getAsString("rotation", "none")
  if rotation == "auto":
    self.unk4 = 1
  elif rotation == "gesture_x":
    self.unk4 = 2
  else:
    self.unk4 = 0

proc destruct(self: PanoramaRenderer) {.impl: "panoramarenderer_destruct".} = discard

proc clone(self: PanoramaRenderer): UICustomRenderer {.impl: "panoramarenderer_clone".} =
  PanoramaRenderer(unk4: self.unk4, unk8: self.unk8)

proc render(self: PanoramaRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "panoramarenderer_render".} =
  if owner.getSize().x < 1'f32:
    return
  if owner.getSize().y < 1'f32:
    return
  let texturePath = bagString(owner.getPropertyBag(), "#texture")
  if texturePath.len == 0:
    return
  let fileSystemName = bagString(owner.getPropertyBag(), "#texture_file_system")
  let textures = client.getTextures()
  let fileSystem = ResourceUtil.pathFromString(fileSystemName)
  var texture = newMceTexturePtr(textures, ResourceLocation(path: texturePath, fileSystem: fileSystem), false)
  let sprite = owner.getComponent(SpriteComponent)
  let size = owner.getSize()
  let description = texture.deref2()[].getDescription()
  let textureWidth = float32(float64(description.width))
  let textureHeight = float32(float64(description.height))
  if not self.unk10:
    self.unk8 = (textureWidth - (textureHeight / size.y) * size.x) * 0.5'f32
    self.unk10 = true
  let bag = owner.getPropertyBag()
  let uvOffset = bagFloat(bag, "#uv_offset_x")
  setBagInt(bag, "#uv_offset_x", 0'i32)
  let delta = bagFloat(owner.getPropertyBag(), "#gesture_mouse_delta_x")
  setBagFloat(owner.getPropertyBag(), "#gesture_mouse_delta_x", 0'f32)
  let released = bagBool(owner.getPropertyBag(), "#scroll_button_release")
  let scale = size.y / textureHeight
  if size.x < scale * textureWidth:
    var speed: float32
    if feq(uvOffset, 0'f32):
      speed = self.unkc
      var keep = false
      if fne(speed, 0'f32):
        let against = speed * -delta
        if not (against > 0'f32):
          if not (against >= 0'f32):
            speed = -delta * scale
            self.unkc = speed
          keep = true
      if not keep:
        speed = speed - delta * scale
        self.unkc = speed
    else:
      self.unkc = 0'f32
      speed = 0'f32
    var step = speed
    if not released:
      step = scale * -15'f32 * delta
    self.unk8 = uvOffset + step + self.unk8
    self.unkc = speed * cast[float32](0x3f733333'u32)
    sprite.setUVSize(GlmVec2(x: (textureHeight / size.y) * size.x, y: textureHeight))
    let offset = self.unk8
    let limit = textureWidth - sprite.getUVSize().x

    let clamped = if limit < offset: limit else: maxss(0'f32, offset)
    self.unk8 = clamped
    sprite.setUV(GlmVec2(x: clamped, y: 0'f32))
  destruct(texture)
