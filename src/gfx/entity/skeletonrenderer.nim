import api

proc construct(self: SkeletonRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: HumanoidModel, a3: HumanoidModel, a4: HumanoidModel, a5: float32) {.impl: "skeletonrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/skeleton/skeleton"), false)
  construct(HumanoidMobRenderer(self), dispatcher, a2, a3, a4, skin, a5)
  destruct(skin)
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/skeleton/wither_skeleton"), false)

proc render(self: SkeletonRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "skeletonrenderer_render".} =
  if int32(Skeleton(entity).getSkeletonType()) == 1:
    self.renderModel(self.model, self.texture, entity, pos, yaw, partialTicks)
  else:
    self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)

proc destruct(self: SkeletonRenderer) {.impl: "skeletonrenderer_destruct".} =
  destruct(self.texture)
  HumanoidMobRenderer_destruct(self)
