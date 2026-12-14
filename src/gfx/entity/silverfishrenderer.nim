import api

proc construct(self: SilverfishRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: SilverfishModel) {.impl: "silverfishrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/silverfish"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.3'f32)
  destruct(skin)

proc getFlipDegrees(self: SilverfishRenderer, mob: Mob): float32 {.impl: "silverfishrenderer_getFlipDegrees".} =
  180.0'f32

proc destruct(self: SilverfishRenderer) {.impl: "silverfishrenderer_destruct".} =
  MobRenderer_destruct(self)
