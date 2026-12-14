import api

proc construct(self: StrayRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: HumanoidModel, a3: HumanoidModel, a4: HumanoidModel, a5: HumanoidModel, a6: float32) {.impl: "strayrenderer_construct".} =
  construct(SkeletonRenderer(self), dispatcher, textures, a2, a3, a4, a6)
  self.overlayTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/skeleton/stray_overlay"), false)
  self.overlayModel = a5
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/skeleton/stray"), false)
  self.skin.assign(skin)
  destruct(skin)
  self.overlayModel.activeTexture = addr self.overlayTexture

proc renderLayers(self: StrayRenderer, entity: Entity, a1: float32, a2: float32, a3: float32, a4: float32, a5: float32) {.impl: "strayrenderer_renderLayers".} =
  MobRenderer_renderLayers(self, entity, a1, a2, a3, a4, a5)
  self.overlayModel.young = entity.isBaby()
  self.overlayModel.prepareMobModel(Mob(entity), self.unkb0, self.unkb4, a1)
  self.overlayModel.render(entity, self.unkb0, self.unkb4, a2, a3, a4, a5)

proc destruct(self: StrayRenderer) {.impl: "strayrenderer_destruct".} =
  if self.overlayModel != nil:
    self.overlayModel.destruct()
  self.overlayModel = nil
  destruct(self.overlayTexture)
  destruct(self.texture)
  HumanoidMobRenderer_destruct(self)
