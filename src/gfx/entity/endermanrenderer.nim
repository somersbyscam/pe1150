import api
import gfxentitytypes
import ../models/gfxmodelstypes

proc construct(self: EnderManRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator) {.impl: "endermanrenderer_construct".} =
  let model = newEnderManModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/enderman/enderman"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.blockTessellator = a3

proc render(self: EnderManRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "endermanrenderer_render".} =
  let model = EnderManModel(self.model)
  model.unk10d5 = entity.isAngry()
  model.unk10d4 = EnderMan(entity).getCarryingBlock().id.value != 0
  var shaken = pos
  if model.unk10d5:
    shaken.x = entity.random.nextGaussian() * 0.02'f32 + shaken.x
    shaken.z = entity.random.nextGaussian() * 0.02'f32 + shaken.z
  MobRenderer_render(self, entity, shaken, yaw, partialTicks)
proc getBlockMaterial(self: EnderManRenderer, graphics: BlockGraphics): MceMaterialPtr {.impl: "endermanrenderer_getBlockMaterial".} =
  let layer = uint32(graphics.getRenderLayer())
  if layer < 10 and ((0x360'u32 shr (layer and 31)) and 1) != 0:
    return self.getTransparentEntityMaterial()
  self.getStaticMaterial()

proc additionalRendering(self: EnderManRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "endermanrenderer_additionalRendering".} =
  MobRenderer_additionalRendering(self, model, mob, a2, a3, a4, a5, a6, a7, a8)
  if EnderMan(mob).getCarryingBlock().id.value == 0:
    return
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  for i in 0 .. 3:
    m.m[12 + i] = m.m[4 + i] * 0.6875'f32 + m.m[12 + i] + m.m[8 + i] * -0.75'f32
  glmRotate(m[], 20'f32, 1, 0, 0)
  glmRotate(m[], 45'f32, 0, 1, 0)
  matScale(m[], -0.5'f32, -0.5'f32, 0.5'f32)
  let carried = EnderMan(mob).getCarryingBlock()
  let graphics = BlockGraphics.mBlocks[int(carried.id.value)]
  if self.forceTessellateIntercept():
    self.blockTessellator.appendTessellatedBlock(carried)
    let tessellator = self.blockTessellator.getTessellator()
    let material = self.getBlockMaterial(graphics)
    let texture = self.getAtlasTexture()
    tessellator.triggerIntercept(material, texture)
    destruct(texture)
  else:
    let mesh = self.blockTessellator.getMeshForBlock(carried)
    let material = self.getBlockMaterial(graphics)
    let texture = self.getAtlasTexture()
    mesh[].render(material, texture, 0'u32, 0'u32)
    destruct(texture)
  destruct(mref)
proc destruct(self: EnderManRenderer) {.impl: "endermanrenderer_destruct".} =
  MobRenderer_destruct(self)
