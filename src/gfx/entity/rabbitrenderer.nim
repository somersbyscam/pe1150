import api

const rabbitTexturePaths = [
  "textures/entity/rabbit/brown",
  "textures/entity/rabbit/white",
  "textures/entity/rabbit/blackrabbit",
  "textures/entity/rabbit/white_splotched",
  "textures/entity/rabbit/gold",
  "textures/entity/rabbit/salt",
  "textures/entity/rabbit/toast"]

proc construct(self: RabbitRenderer, a0: EntityRenderDispatcher, a1: Model, a2: MceTextureGroup, a3: float32) {.impl: "rabbitrenderer_construct".} =
  var skin = a2.getTexture(ResourceLocation(path: "textures/entity/rabbit/brown"), false)
  construct(MobRenderer(self), a0, a1, skin, a3)
  destruct(skin)
  for i in 0 ..< 7:
    self.textures[i] = newMceTexturePtr()
  for i, path in rabbitTexturePaths:
    var texture = a2.getTexture(ResourceLocation(path: path), false)
    self.textures[i].assign(texture)
    destruct(texture)

proc getTexture(self: RabbitRenderer, variant: int32): MceTexturePtr {.impl: "rabbitrenderer_getTexture".} =
  if uint32(variant) < 7: self.textures[variant]
  else: self.textures[0]

proc render(self: RabbitRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "rabbitrenderer_render".} =
  let kind = Rabbit(entity).getRabbitType()
  var variant = 6'i32
  if entity.getNameTag() != "Toast":
    variant = kind
  var index = 0
  if cast[uint32](variant) < 7:
    index = int(variant)
  self.renderModel(self.model, self.textures[index], entity, pos, yaw, partialTicks)

proc destruct(self: RabbitRenderer) {.impl: "rabbitrenderer_destruct".} =
  for i in countdown(6, 0):
    destruct(self.textures[i])
  MobRenderer_destruct(self)
