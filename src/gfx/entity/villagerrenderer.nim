import api
import ../models/gfxmodelstypes
import crossedarmsitem

proc construct(self: VillagerRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "villagerrenderer_construct".} =
  let model = newVillagerModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/villager/farmer"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.textures = @[newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr(), newMceTexturePtr()]
  var farmer = textures.getTexture(ResourceLocation(path: "textures/entity/villager/farmer"), false)
  self.textures[0].assign(farmer)
  destruct(farmer)
  var librarian = textures.getTexture(ResourceLocation(path: "textures/entity/villager/librarian"), false)
  self.textures[1].assign(librarian)
  destruct(librarian)
  var priest = textures.getTexture(ResourceLocation(path: "textures/entity/villager/priest"), false)
  self.textures[2].assign(priest)
  destruct(priest)
  var smith = textures.getTexture(ResourceLocation(path: "textures/entity/villager/smith"), false)
  self.textures[3].assign(smith)
  destruct(smith)
  var butcher = textures.getTexture(ResourceLocation(path: "textures/entity/villager/butcher"), false)
  self.textures[4].assign(butcher)
  destruct(butcher)

proc setupScale(self: VillagerRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "villagerrenderer_setupScale".} =
  matScale(matrix, 0.9375'f32)

proc render(self: VillagerRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "villagerrenderer_render".} =
  self.renderModel(self.model, self.textures[entity.getVariant()], entity, pos, yaw, partialTicks)

proc additionalRendering(self: VillagerRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "villagerrenderer_additionalRendering".} =
  let item = mob.getCarriedItem()
  if item[].isNull() or item.count == 0:
    return
  model.setupAnim(a3, a4, a5, a6, a7, a8)
  var mref = MatrixStack.World.push()
  poseCrossedArmsItem(mref.deref()[], mob, item)
  self.dispatcher.getItemInHandRenderer().renderItem(mob, item[], false, a2, false, true)
  destruct(mref)

proc destruct(self: VillagerRenderer) {.impl: "villagerrenderer_destruct".} =
  for texture in self.textures:
    destruct(texture)
  self.textures = @[]
  MobRenderer_destruct(self)
