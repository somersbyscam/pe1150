import api

const llamaTexturePaths = [
  "textures/entity/llama/llama_creamy",
  "textures/entity/llama/llama_white",
  "textures/entity/llama/llama_brown",
  "textures/entity/llama/llama_gray",
  "textures/entity/llama/decor/decor_none",
  "textures/entity/llama/decor/decor_white",
  "textures/entity/llama/decor/decor_orange",
  "textures/entity/llama/decor/decor_magenta",
  "textures/entity/llama/decor/decor_light_blue",
  "textures/entity/llama/decor/decor_yellow",
  "textures/entity/llama/decor/decor_lime",
  "textures/entity/llama/decor/decor_pink",
  "textures/entity/llama/decor/decor_gray",
  "textures/entity/llama/decor/decor_silver",
  "textures/entity/llama/decor/decor_cyan",
  "textures/entity/llama/decor/decor_purple",
  "textures/entity/llama/decor/decor_blue",
  "textures/entity/llama/decor/decor_brown",
  "textures/entity/llama/decor/decor_green",
  "textures/entity/llama/decor/decor_red",
  "textures/entity/llama/decor/decor_black"]

proc construct(self: LlamaRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: Model, a3: float32) {.impl: "llamarenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/llama/llama"), false)
  construct(MobRenderer(self), dispatcher, a2, skin, a3)
  destruct(skin)
  for i in 0 ..< self.textures.len:
    self.textures[i] = newMceTexturePtr()
  for i, path in llamaTexturePaths:
    var texture = textures.getTexture(ResourceLocation(path: path), false)
    self.textures[i].assign(texture)
    destruct(texture)

proc render(self: LlamaRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "llamarenderer_render".} =
  let variant = entity.getVariant()
  let context = MceRenderContextImmediate.get()
  let item = initItemInstance(Mob(entity).getArmor(ArmorSlot(1))[])
  var decor = 0
  if item.valid and item.item != nil and not item.isNull() and item.blockObj != nil and item.blockObj.blockId.value == Block.mWoolCarpet.blockId.value:
    decor = int(cast[int16](item.getAuxValue())) + 1
  self.textures[4 + decor].get()[].bindTexture(context[], 1'u32, 2'u32)
  self.textures[4].get()[].bindTexture(context[], 2'u32, 2'u32)
  self.renderModel(self.model, self.textures[variant], entity, pos, yaw, partialTicks)

proc destruct(self: LlamaRenderer) {.impl: "llamarenderer_destruct".} =
  for i in countdown(self.textures.len - 1, 0):
    destruct(self.textures[i])
  MobRenderer_destruct(self)
