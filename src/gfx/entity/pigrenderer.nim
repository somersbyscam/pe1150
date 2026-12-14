import api

proc construct(self: PigRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: float32) {.impl: "pigrenderer_construct".} =
  let model = newPigModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/pig/pig"), false)
  construct(MobRenderer(self), dispatcher, model, skin, a3)
  destruct(skin)
  self.saddleTexture = newMceTexturePtr()
  var saddle = textures.getTexture(ResourceLocation(path: "textures/entity/pig/pig_saddle"), false)
  self.saddleTexture.assign(saddle)
  destruct(saddle)

proc destruct(self: PigRenderer) {.impl: "pigrenderer_destruct".} =
  destruct(self.saddleTexture)
  MobRenderer_destruct(self)

proc getSkinPtr(self: PigRenderer, entity: Entity): var MceTexturePtr {.impl: "pigrenderer_getSkinPtr".} =
  if entity.hasSaddle():
    return self.saddleTexture
  self.skin
