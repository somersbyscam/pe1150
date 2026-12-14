import ../models/gfxmodelstypes
import api

proc construct(self: VindicationIllagerRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: VindicationIllagerModel, a3: VindicationIllagerModel, a4: VindicationIllagerModel) {.impl: "vindicationillagerrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/vindicator"), false)
  construct(HumanoidMobRenderer(self), dispatcher, a2, a3, a4, skin, 0.5'f32)
  destruct(skin)
  self.textures = @[]

proc setupScale(self: VindicationIllagerRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "vindicationillagerrenderer_setupScale".} =
  matScale(matrix, 0.9375'f32)

proc render(self: VindicationIllagerRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "vindicationillagerrenderer_render".} =
  self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)

proc additionalRendering(self: VindicationIllagerRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "vindicationillagerrenderer_additionalRendering".} =
  if mob.isAngry():
    HumanoidMobRenderer_additionalRendering(self, model, mob, a2, a3, a4, a5, a6, a7, a8)

proc destruct(self: VindicationIllagerRenderer) {.impl: "vindicationillagerrenderer_destruct".} =
  for texture in self.textures:
    destruct(texture)
  self.textures = @[]
  HumanoidMobRenderer_destruct(self)
