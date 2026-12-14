import gamemath
import api
import core/resource/skinpixels
import uirendererstypes
import ui/components/controlhelpers
import gfx/entity/gfxentitytypes
import gfx/models/gfxmodelstypes
import gfx/render/gfxrendertypes

proc construct(self: PaperDollRenderer) {.impl: "paperdollrenderer_construct".} =
  self.unk4 = 0
  self.useSelectedSkin = true
  self.unk9 = false
  self.unk1c = -1
  self.unk20 = ""
  self.unk24 = -1

proc construct(self: PaperDollRenderer, def: UIResolvedDef) {.impl: "paperdollrenderer_constructV2".} =
  self.unk4 = 0
  self.useSelectedSkin = true
  self.unk9 = false
  self.unkc = 0'f32
  self.unk10 = 0'f32
  self.skin = nil
  self.skinInfo = nil
  self.unk1c = -1
  self.unk20 = ""
  self.unk24 = -1
  self.useSelectedSkin = def.getAsBool("use_selected_skin", true)
  self.unk9 = def.getAsBool("use_skin_gui_scale", false)
  let rotation = def.getAsString("rotation", "none")
  if rotation == "auto":
    self.unk4 = 1
  elif rotation == "gesture_x":
    self.unk4 = 2
  else:
    self.unk4 = 0

proc destruct(self: PaperDollRenderer) {.impl: "paperdollrenderer_destruct".} = discard

proc clone(self: PaperDollRenderer): UICustomRenderer {.impl: "paperdollrenderer_clone".} =
  let copy = PaperDollRenderer()
  copy.unk4 = self.unk4
  copy.useSelectedSkin = self.useSelectedSkin
  copy.unk1c = -1
  copy.unk24 = -1
  copy

proc loadSkinInfo(self: PaperDollRenderer, textures: MceTextureGroup) =
  let old = self.skinInfo
  self.skinInfo = nil
  if old != nil:
    old.destruct()
  if self.skin == nil:
    return
  let storage = textures.skinPixels(self.skin[])
  if storage.len == 0:
    return
  self.skinInfo = newClientSkinInfoData()
  self.skinInfo.updateSkin(self.skin[].getSerializable(), storage)

proc wholeDegrees(angle: float32): float32 =
  float32(cvttss2si32(angle) mod 360)

proc render(self: PaperDollRenderer, client: ClientInstance, owner: UIControl, pass: int32, renderAabb: var RectangleArea) {.impl: "paperdollrenderer_render".} =
  var entityType = 0x1e'i32
  if owner.getPropertyBag().bag.has("entity_type"):
    let name = bagString(owner.getPropertyBag(), "entity_type")
    if name != "player" and name == "npc":
      entityType = 0x3f
  if owner.getSize().x < 1'f32:
    return
  if owner.getSize().y < 1'f32:
    return
  let repository = client.getSkinRepository()
  let skinIndex = bagInt(owner.getPropertyBag(), "#skin_idx", -1'i32)
  if entityType == 0x1e:
    if not self.useSelectedSkin:
      let packType = bagInt(owner.getPropertyBag(), "#pack_type", -1'i32)
      let packName = bagString(owner.getPropertyBag(), "#pack_name")
      if not (packType == self.unk1c and packName == self.unk20 and skinIndex == self.unk24):
        self.unk1c = packType
        self.unk20 = packName
        self.unk24 = skinIndex
        self.skin = nil
        let pack = repository.getSkinPackByName(packName)
        if pack != nil and skinIndex >= 0 and skinIndex < int32(pack.skins.len):
          self.skin = addr pack.skins[skinIndex]
          self.loadSkinInfo(client.getTextures())
    else:
      if self.skin != repository.getSelectedSkin(false):
        self.skin = repository.getSelectedSkin(false)

        self.loadSkinInfo(client.getTextures())
    if self.skin == nil:
      return
    if self.skinInfo == nil:
      return
  let rotating = bagBool(owner.getPropertyBag(), "#skin_rotation")
  if self.unk4 != 2:
    self.unk4 = int32(ord(rotating))
    if not rotating:
      self.unkc = 0'f32
  var stack = MatrixStack.World.pushIdentity()
  var guiScale = 1'f32
  if self.skin != nil:
    guiScale = self.skin[].getGuiScale()
  let width = owner.getSize().x
  let height = owner.getSize().y
  let position = owner.getPosition()
  let widthAgain = owner.getSize().x
  let heightAgain = owner.getSize().y
  let invGuiScale = GuiData.getInvGuiScale()
  let layer = owner.getLayer()
  let scaleByHeight = height * (guiScale * cast[float32](0x3cd20d21'u32))
  let scaleByWidth = width * (guiScale * cast[float32](0x3d4ccccd'u32))
  let scale = if scaleByWidth < scaleByHeight: scaleByWidth else: scaleByHeight
  let centreX = widthAgain * 0.5'f32 + position.x
  let centreY = (heightAgain / (guiScale + guiScale) - invGuiScale * scale) + position.y
  let depth = float32(layer) + -500'f32
  block:
    let m = stack.deref()
    for i in 0 .. 3:
      m.m[12 + i] = ((depth * m.m[8 + i] + centreX * m.m[i]) + m.m[12 + i]) + centreY * m.m[4 + i]
  matScale(stack.deref()[], scale, scale, -scale)
  var yaw = 0'f32
  var pitch = 0'f32
  if self.unk4 == 2:
    let mouseX = cast[int16](Mouse.getX() and 0xffff)
    let mouseScaleX = GuiData.getInvGuiScale()
    let mouseY = cast[int16](Mouse.getY() and 0xffff)
    let mouseScaleY = GuiData.getInvGuiScale()
    let inputMode = ord(client.getInput().getCurrentInputMode())
    let arvr = client.isARVRClient()
    var lookX = 0'f32
    var lookY = 0'f32
    if inputMode == 1:
      lookX = centreX - mouseScaleX * float32(mouseX)
      lookY = centreY - mouseScaleY * float32(mouseY)
    if arvr:
      lookY = 0'f32
      lookX = 0'f32
      if client.getGameRenderer().unk274:
        let cursorX = client.getGameRenderer().unk108
        let cursorY = client.getGameRenderer().unk10c
        let uiWidth = client.getUIWidth()
        let uiHeight = client.getUIHeight()
        let scaleX = GuiData.getInvGuiScale()
        let scaleY = GuiData.getInvGuiScale()
        lookX = centreX - (cursorX * 0.5'f32 + 0.5'f32) * float32(uiWidth) * scaleX
        lookY = centreY - (cursorY * 0.5'f32 + 0.5'f32) * float32(uiHeight) * scaleY
    let delta = bagFloat(owner.getPropertyBag(), "#gesture_mouse_delta_x")
    setBagFloat(owner.getPropertyBag(), "#gesture_mouse_delta_x", 0'f32)
    self.unk10 = delta * cast[float32](0xc0c33333'u32) + self.unk10
    glmRotate(stack.deref()[], wholeDegrees(self.unk10), 0, 1, 0)
    pitch = arctan(lookY * cast[float32](0x3ccccccd'u32)) * -20'f32
    yaw = arctan(lookX * cast[float32](0x3ccccccd'u32)) * 20'f32
  elif self.unk4 == 1:
    self.unkc = float32(client.getServerData().lastFrameDuration) + self.unkc
    glmRotate(stack.deref()[], wholeDegrees(self.unkc * 30'f32), 0, 1, 0)
  if entityType == 0x1e:
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(0x1e))
    if renderer != nil:
      PlayerRenderer(renderer).renderGui(self.skinInfo, 0'f32, false, yaw, pitch)
  elif entityType == 0x3f:
    var skinId = Util.EMPTY_STRING
    if skinIndex < 0 or int32(Npc.Skins.len) <= skinIndex:
      skinId = Npc.Skins[0].id
    else:
      skinId = Npc.Skins[skinIndex].id
    let renderer = EntityRenderDispatcher.getInstance().getRenderer(EntityRendererId(0x3f))
    if renderer != nil:
      NpcRenderer(renderer).renderGui(skinId, 0'f32, false)
  destruct(stack)
