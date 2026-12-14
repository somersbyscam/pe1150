import api
import ../models/gfxmodelstypes

proc construct(self: MushroomCowRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator, a3: QuadrupedModel, a4: float32) {.impl: "mushroomcowrenderer_construct".} =
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/cow/mooshroom"), false)
  construct(MobRenderer(self), dispatcher, a3, skin, a4)
  destruct(skin)
  self.blockTessellator = a2

proc destruct(self: MushroomCowRenderer) {.impl: "mushroomcowrenderer_destruct".} =
  MobRenderer_destruct(self)

proc drawMushroom(renderer: MushroomCowRenderer, mesh: ptr MceMesh, material: MceMaterialPtr) =
  if renderer.forceTessellateIntercept():
    renderer.blockTessellator.appendTessellatedBlock(FullBlock(id: Block.mRedMushroom.blockId, data: 0))
    let tessellator = renderer.blockTessellator.getTessellator()
    let texture = renderer.getAtlasTexture()
    tessellator.triggerIntercept(material, texture)
    destruct(texture)
  else:
    let texture = renderer.getAtlasTexture()
    mesh[].render(material, texture, 0'u32, 0'u32)
    destruct(texture)

proc additionalRendering(self: MushroomCowRenderer, model: Model, mob: Mob, a2: float32, a3: float32, a4: float32, a5: float32, a6: float32, a7: float32, a8: float32) {.impl: "mushroomcowrenderer_additionalRendering".} =
  if mob.isBaby() or mob.isInvisible():
    return
  ShaderColor.currentShaderColor.setColor(Color.WHITE)
  let mesh = self.blockTessellator.getMeshForBlock(FullBlock(id: Block.mRedMushroom.blockId, data: 0))
  let material = CowModel(model).mooshroomMushroomsMaterial
  block:
    var mref = MatrixStack.World.push()
    let m = mref.deref()
    for i in 0 .. 3:
      m.m[4 + i] = -m.m[4 + i]
    for i in 0 .. 3:
      m.m[12 + i] = m.m[8 + i] * 0.5'f32 + m.m[i] * 0.2'f32 + m.m[12 + i] + m.m[4 + i] * 0.4'f32
    glmRotate(m[], 42'f32, 0, 1, 0)
    self.drawMushroom(mesh, material)
    for i in 0 .. 3:
      m.m[12 + i] = m.m[i] * 0.1'f32 + m.m[12 + i] + m.m[8 + i] * -0.6'f32
    glmRotate(m[], 42'f32, 0, 1, 0)
    self.drawMushroom(mesh, material)
    destruct(mref)
  var headRef = MatrixStack.World.push()
  QuadrupedModel(self.model).head.translateTo(`*`(headRef)[], 0.0625'f32)
  let m = headRef.deref()
  for i in 0 .. 3:
    m.m[4 + i] = -m.m[4 + i]
  for i in 0 .. 3:
    m.m[12 + i] = m.m[4 + i] * 0.75'f32 + m.m[12 + i] + m.m[8 + i] * -0.2'f32
  glmRotate(m[], 12'f32, 0, 1, 0)
  self.drawMushroom(mesh, material)
  destruct(headRef)
