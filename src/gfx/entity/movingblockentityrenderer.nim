import api
import gfxentitytypes

const movingMaterialNames: array[9, tuple[index: int, name: string]] = [
  (0, "moving_block_double_side"), (1, "moving_block_blend"), (2, "moving_block"),
  (3, "moving_block"), (5, "moving_block_alpha"), (6, "moving_block_alpha"),
  (7, "moving_block_seasons"), (8, "moving_block_alpha_seasons"),
  (9, "moving_block_alpha_single_side")]

proc construct(self: MovingBlockEntityRenderer, textures: MceTextureGroup, a1: BlockTessellator) {.impl: "movingblockentityrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.blockTessellator = a1
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "atlas.terrain"), false)
  for i in 0 .. 9:
    self.materials[i] = newMceMaterialPtr()
  let group = MceRenderMaterialGroup.switchable
  for entry in movingMaterialNames:
    var material = newMceMaterialPtr(group, entry.name)
    self.materials[entry.index].assign(material)
    destruct(material)

proc render(self: MovingBlockEntityRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "movingblockentityrenderer_render".} =
  let moving = MovingBlockEntity(entity)
  let stored = moving.getBlock()
  let blk = Block.mBlocks[int(stored.id.value)]
  var blockPos = moving.getPosition()
  let variant = blk.calcVariant(region, moving.getPosition(), stored.data)
  var fullBlock = FullBlock(id: stored.id, data: variant)
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  var origin: Vec3
  construct(origin, blockPos)
  let dx = pos.x - origin.x
  let dy = pos.y - origin.y
  let dz = pos.z - origin.z
  for i in 0 .. 3:
    m.m[12 + i] = dz * m.m[8 + i] + dx * m.m[i] + m.m[12 + i] + dy * m.m[4 + i]
  let draw = moving.getDrawPos(region, a4)
  for i in 0 .. 3:
    m.m[12 + i] = draw.y * m.m[4 + i] + m.m[12 + i] + draw.z * m.m[8 + i] + draw.x * m.m[i]
  EntityShaderManager(self).setupShaderParameters(region, moving.getPosition(), a4, Vec2.ONE)
  let extra = uint32(blk.getExtraRenderLayers())
  if extra != 0:
    for i in 0 .. 9:
      if i < 32 and ((extra shr uint32(i)) and 1) != 0:
        let mesh = self.blockTessellator.getMeshForBlockInWorld(fullBlock, blockPos, BlockRenderLayer(int32(i)), cast[pointer](entity))
        mesh[].render(self.materials[i], self.texture, 0'u32, 0'u32)
  let layer = blk.getRenderLayer()
  let mesh = self.blockTessellator.getMeshForBlockInWorld(fullBlock, blockPos, layer, cast[pointer](entity))
  mesh[].render(self.materials[int(int32(blk.getRenderLayer()))], self.texture, 0'u32, 0'u32)
  let inner = moving.getBlockEntity()
  if inner != nil:
    let dispatcher = BlockEntityRenderDispatcher.getInstance()
    var innerPos: Vec3
    construct(innerPos, moving.getPosition())
    dispatcher[].render(region, inner, innerPos, moving.getBlock().data, false, a4, MceMaterialPtr.NONE, MceTexturePtr.NONE, 0'i32)
  destruct(mref)

proc destruct(self: MovingBlockEntityRenderer) {.impl: "movingblockentityrenderer_destruct".} =
  for i in countdown(9, 0):
    destruct(self.materials[i])
  destruct(self.texture)
  BlockEntityRenderer_destruct(self)
