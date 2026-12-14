import api
import gfxentitytypes

proc construct(self: FallingBlockRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator) {.impl: "fallingblockrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.blockTessellator = a2
  self.material = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_static")

proc destruct(self: FallingBlockRenderer) {.impl: "fallingblockrenderer_destruct".} =
  destruct(self.material)
  EntityRenderer_destruct(self)

proc render(self: FallingBlockRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "fallingblockrenderer_render".} =
  let fullBlock = FallingBlock(entity).getBlock()
  let blk = Block.mBlocks[int(fullBlock.id.value)]
  let center = entity.getCenter(partialTicks)
  var bp: BlockPos
  construct(bp, center)
  let region = entity.getRegion()
  if blk == nil or blk.blockId.value == BlockID.AIR.value:
    return
  while region.getBlock(bp).isType(blk):
    bp.y = bp.y +% 1
  EntityShaderManager(self).setupShaderParameters(region, bp, partialTicks, Vec2.ONE)
  var mref = MatrixStack.World.push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  if self.forceTessellateIntercept():
    self.blockTessellator.appendTessellatedBlock(fullBlock)
    let texture = self.getAtlasTexture()
    Tessellator.instance.triggerIntercept(self.material, texture)
    destruct(texture)
  elif self.forceTessellateIntercept():
    self.blockTessellator.appendTessellatedBlock(fullBlock)
    let tessellator = self.blockTessellator.getTessellator()
    let texture = self.getAtlasTexture()
    tessellator.triggerIntercept(self.material, texture)
    destruct(texture)
  else:
    let mesh = self.blockTessellator.getMeshForBlock(fullBlock)
    let texture = self.getAtlasTexture()
    mesh[].render(self.material, texture, 0'u32, 0'u32)
    destruct(texture)
  destruct(mref)
