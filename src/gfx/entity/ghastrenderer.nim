import ../models/gfxmodelstypes
import api

proc construct(self: GhastRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model) {.impl: "ghastrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/ghast/ghast"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.5'f32)
  destruct(skin)
  self.shootingTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/ghast/ghast_shooting"), false)

proc setupScale(self: GhastRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "ghastrenderer_setupScale".} =
  matScale(matrix, 4.5'f32)

proc render(self: GhastRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "ghastrenderer_render".} =
  if Ghast(entity).isCharging():
    self.renderModel(self.model, self.shootingTexture, entity, pos, yaw, partialTicks)
  else:
    self.renderModel(self.model, self.skin, entity, pos, yaw, partialTicks)

proc destruct(self: GhastRenderer) {.impl: "ghastrenderer_destruct".} =
  destruct(self.shootingTexture)
  MobRenderer_destruct(self)
