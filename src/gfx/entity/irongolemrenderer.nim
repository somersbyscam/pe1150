import gamemath
import api
import ../models/gfxmodelstypes

proc construct(self: IronGolemRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator) {.impl: "irongolemrenderer_construct".} =
  let model = newIronGolemModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/iron_golem"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.blockTessellator = a3

proc render(self: IronGolemRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "irongolemrenderer_render".} =
  MobRenderer_render(self, entity, pos, yaw, partialTicks)

proc setupRotations(self: IronGolemRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "irongolemrenderer_setupRotations".} =
  MobRenderer_setupRotations(self, entity, bob, bodyYaw, matrix, partialTicks)
  let mob = Mob(entity)
  if 0.01'f64 <= float64(mob.walkAnimSpeed):
    let walk = mob.walkAnimSpeed * (partialTicks + -1'f32) + mob.unkd30 + 6'f32
    let turns = trunc(walk * 0.07692307978868484'f32)
    var wave = abs(float32(float64(turns) * -13.0'f64 + float64(walk)) + -6.5'f32) + -3.25'f32
    wave = wave + wave
    glmRotate(matrix, wave, 0, 0, 1)

proc additionalRendering(self: IronGolemRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "irongolemrenderer_additionalRendering".} =
  MobRenderer_additionalRendering(self, model, mob, a2, a3, a4, a5, a6, a7, a8)
  if IronGolem(mob).getOfferFlowerTick() == 0 or mob.isInvisible():
    return
  let golem = IronGolemModel(self.model)
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  glmRotate(m[], golem.arm0.rot.x * 180'f32 / Math.PI + 5'f32, 1, 0, 0)
  for i in 0 .. 3:
    m.m[12 + i] = m.m[8 + i] * -0.9375'f32 + m.m[i] * -0.6875'f32 + m.m[12 + i] + m.m[4 + i] * 1.25'f32
  glmRotate(m[], 90'f32, 1, 0, 0)
  matScale(m[], 0.8'f32, -0.8'f32, 0.8'f32)
  let forced = self.forceTessellateIntercept()
  let flower = FullBlock(id: Block.mRedFlower.blockId, data: 0)
  if forced:
    self.blockTessellator.appendTessellatedBlock(flower)
    let tessellator = self.blockTessellator.getTessellator()
    let material = self.getTransparentEntityMaterial()
    let texture = self.getAtlasTexture()
    tessellator.triggerIntercept(material, texture)
    destruct(texture)
  else:
    let mesh = self.blockTessellator.getMeshForBlock(flower)
    let material = self.getTransparentEntityMaterial()
    let texture = self.getAtlasTexture()
    mesh[].render(material, texture, 0'u32, 0'u32)
    destruct(texture)
  destruct(mref)

proc destruct(self: IronGolemRenderer) {.impl: "irongolemrenderer_destruct".} =
  MobRenderer_destruct(self)
