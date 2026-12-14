import ../models/gfxmodelstypes
import api

proc construct(self: SpiderRenderer, a0: EntityRenderDispatcher, a1: SpiderModel, a2: MceTextureGroup) {.impl: "spiderrenderer_construct".} =
  var skin = a2.getTexture(ResourceLocation(path: "textures/entity/spider/spider"), false)
  construct(MobRenderer(self), a0, a1, skin, 1'f32)
  destruct(skin)
  self.eyesTexture = newMceTexturePtr(a2, ResourceLocation(path: "textures/entity/spider/cave_spider"), false)

proc getFlipDegrees(self: SpiderRenderer, mob: Mob): float32 {.impl: "spiderrenderer_getFlipDegrees".} =
  180.0'f32

proc setupScale(self: SpiderRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "spiderrenderer_setupScale".} =
  matScale(matrix, Spider(mob).getModelScale())

proc render(self: SpiderRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "spiderrenderer_render".} =
  let spider = Spider(entity)
  if spider.getSpiderType() == 0:
    self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)
  else:
    self.renderModel(self.model, self.eyesTexture, entity, pos, yaw, partialTicks)

proc destruct(self: SpiderRenderer) {.impl: "spiderrenderer_destruct".} =
  destruct(self.eyesTexture)
  MobRenderer_destruct(self)
