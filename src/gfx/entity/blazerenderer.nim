import api

proc construct(self: BlazeRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model) {.impl: "blazerenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/blaze"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.5'f32)
  destruct(skin)

proc setupScale(self: BlazeRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "blazerenderer_setupScale".} =
  discard

proc destruct(self: BlazeRenderer) {.impl: "blazerenderer_destruct".} =
  MobRenderer_destruct(self)
