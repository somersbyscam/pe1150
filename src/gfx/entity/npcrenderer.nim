import api

proc getSkinTexture(self: NpcRenderer, skin: string): MceTexturePtr {.impl: "npcrenderer_getSkinTexture".} =
  for entry in Npc.Skins:
    if entry.id == skin:
      return newMceTexturePtr(self.skinTextureGroup, ResourceLocation(path: entry.texture), false)
  newMceTexturePtr(self.skinTextureGroup, ResourceLocation(path: Npc.Skins[0].texture), false)

proc construct(self: NpcRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32) {.impl: "npcrenderer_construct".} =
  let model = newNPCModel(a2)
  let armor1 = newHumanoidModel(1'f32, 0'f32, 64, 32)
  let armor2 = newHumanoidModel(0.5'f32, 0'f32, 64, 32)
  var skin = newMceTexturePtr(textures, ResourceLocation(path: Npc.Skins[0].texture), false)
  construct(HumanoidMobRenderer(self), dispatcher, model, armor1, armor2, skin, a3)
  destruct(skin)
  self.skinTextureGroup = textures
  self.guiModel = newNPCModel(a2)

proc render(self: NpcRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "npcrenderer_render".} =
  var skin = self.getSkinTexture(Npc(entity).getSkinId())
  self.renderModel(self.model, skin, entity, pos, yaw, partialTicks)
  destruct(skin)

proc renderGui(self: NpcRenderer, skin: string, a1: float32, a2: bool) {.impl: "npcrenderer_renderGui".} =
  var texture = self.getSkinTexture(skin)
  self.guiModel.activeTexture = addr texture
  self.guiModel.renderGui(a1, a2)
  destruct(texture)

proc destruct(self: NpcRenderer) {.impl: "npcrenderer_destruct".} =
  if self.guiModel != nil:
    self.guiModel.destruct()
  self.guiModel = nil
  HumanoidMobRenderer_destruct(self)
