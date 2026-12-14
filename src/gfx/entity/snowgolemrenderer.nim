import api
import ../models/gfxmodelstypes

proc construct(self: SnowGolemRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator) {.impl: "snowgolemrenderer_construct".} =
  let model = newSnowGolemModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/snow_golem"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  self.listener = newAppPlatformListener()
  self.blockTessellator = a3
  construct(self.pumpkinMesh)
  self.setArmor(self.model)

proc onAppSuspended(self: SnowGolemRenderer) {.impl: "snowgolemrenderer_onAppSuspended".} =
  self.pumpkinMesh.reset()

proc additionalRendering(self: SnowGolemRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "snowgolemrenderer_additionalRendering".} =
  MobRenderer_additionalRendering(self, model, mob, a2, a3, a4, a5, a6, a7, a8)
  if mob.isInvisible() or mob.isSheared():
    return
  let pumpkin = FullBlock(id: Block.mPumpkin.blockId, data: 0)
  if not self.pumpkinMesh.isValid():
    let tessellator = self.blockTessellator.getTessellator()
    tessellator.begin(0'i32)
    tessellator.voidBeginAndEndCalls(true)
    self.blockTessellator.appendTessellatedBlock(pumpkin)
    let active = self.blockTessellator.getTessellator()
    active.voidBeginAndEndCalls(false)
    var built = active.`end`(nil, false)
    self.pumpkinMesh.assign(built)
    destruct(built)
  var mref = MatrixStack.World.push()
  let golem = SnowGolemModel(model)
  var part: ModelPart
  construct(part, 0, 0, 64, 32)
  Model.copyModelPart(golem.head, part)
  let scale = mob.getEntityData().getFloat(0x27'u16)
  let m = mref.deref()
  glmRotate(m[], 180'f32, 1, 0, 0)
  matScale(m[], scale * 0.625'f32)
  glmRotate(m[], part.rot.z * Math.RADDEG, 0, 0, 1)
  glmRotate(m[], -(part.rot.y * Math.RADDEG), 0, 1, 0)
  glmRotate(m[], part.rot.x * Math.RADDEG, 1, 0, 0)
  for i in 0 .. 3:
    m.m[12 + i] = m.m[4 + i] * 0.15625'f32 + m.m[12 + i]
  if self.forceTessellateIntercept():
    let tessellator = self.blockTessellator.getTessellator()
    tessellator.begin(0'i32)
    tessellator.voidBeginAndEndCalls(true)
    self.blockTessellator.appendTessellatedBlock(pumpkin)
    let active = self.blockTessellator.getTessellator()
    let texture = self.getAtlasTexture()
    active.triggerIntercept(golem.snowGolemPumpkinMaterial, texture)
    destruct(texture)
  else:
    let texture = self.getAtlasTexture()
    self.pumpkinMesh.render(golem.snowGolemPumpkinMaterial, texture, 0'u32, 0'u32)
    destruct(texture)
  destruct(part)
  destruct(mref)

proc destruct(self: SnowGolemRenderer) {.impl: "snowgolemrenderer_destruct".} =
  destruct(self.pumpkinMesh)
  AppPlatformListener_destruct(self.listener)
  MobRenderer_destruct(self)
