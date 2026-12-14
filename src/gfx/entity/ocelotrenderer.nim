import api

proc construct(self: OcelotRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "ocelotrenderer_construct".} =
  let model = newOcelotModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/cat/ocelot"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.textures = @[newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr()]
  var ocelot = textures.getTexture(ResourceLocation(path: "textures/entity/cat/ocelot"), false)
  self.textures[0].assign(ocelot)
  destruct(ocelot)
  var blackCat = textures.getTexture(ResourceLocation(path: "textures/entity/cat/blackcat"), false)
  self.textures[1].assign(blackCat)
  destruct(blackCat)
  var red = textures.getTexture(ResourceLocation(path: "textures/entity/cat/red"), false)
  self.textures[2].assign(red)
  destruct(red)
  var siamese = textures.getTexture(ResourceLocation(path: "textures/entity/cat/siamese"), false)
  self.textures[3].assign(siamese)
  destruct(siamese)

proc setupScale(self: OcelotRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "ocelotrenderer_setupScale".} =
  MobRenderer_setupScale(self, mob, matrix, partialTicks)

proc render(self: OcelotRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "ocelotrenderer_render".} =
  self.renderModel(self.model, self.textures[entity.getVariant()], entity, pos, yaw, partialTicks)

proc destruct(self: OcelotRenderer) {.impl: "ocelotrenderer_destruct".} =
  for texture in self.textures:
    destruct(texture)
  self.textures = @[]
  MobRenderer_destruct(self)
