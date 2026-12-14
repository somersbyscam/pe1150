import api

proc construct(self: EndermiteRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "endermiterenderer_construct".} =
  let model = newEndermiteModel()
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/endermite"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.3'f32)
  destruct(skin)

proc construct(self: EndermiteRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: EndermiteModel) {.impl: "endermiterenderer_constructV2".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/endermite"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, 0.3'f32)
  destruct(skin)

proc getFlipDegrees(self: EndermiteRenderer, mob: Mob): float32 {.impl: "endermiterenderer_getFlipDegrees".} =
  180.0'f32

proc destruct(self: EndermiteRenderer) {.impl: "endermiterenderer_destruct".} =
  MobRenderer_destruct(self)
