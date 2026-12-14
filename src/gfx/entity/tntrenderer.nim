import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: TntRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: BlockTessellator) {.impl: "tntrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.blockTessellator = a2

proc render(self: TntRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "tntrenderer_render".} =
  var mref = worldStack().push()
  let matrix = mref.deref()
  translatePos(matrix[], pos.x, pos.y, pos.z)
  var fuse = entity.entityData.getInt(0x38'u16)
  let remaining = 1'f32 - partialTicks
  if not (float32(fuse) + remaining >= 10'f32):
    fuse = entity.entityData.getInt(0x38'u16)
    let swell = mref.deref()
    let f = (float32(fuse) + remaining) * -0.1'f32 + 1'f32

    let v = minss(maxss(0'f32, f), 1'f32)
    let v2 = v * v
    matScale(swell[], v2 * v2 * 0.3'f32 + 1'f32)
  fuse = entity.entityData.getInt(0x38'u16)
  let alpha = (remaining + float32(fuse)) * -0.008'f32 + 0.8'f32
  ShaderColor.currentShaderColor.setColor(Color(r: 1'f32, g: 1'f32, b: 1'f32, a: alpha))
  fuse = entity.entityData.getInt(0x38'u16)
  if ((fuse div 5) and 1) == 0:
    let ceiling = entity.getDimension().hasCeiling()
    EntityShaderManager(self).setupShaderParameters(0.8'f32, Color.WHITE, ceiling)
  else:
    EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, false)
  let fullBlock = FullBlock(id: Block.mTNT.blockId, data: 0'u8)
  if not BaseEntityRenderer(self).forceTessellateIntercept():
    let mesh = self.blockTessellator.getMeshForBlock(fullBlock)
    let material = EntityShaderManager(self).getEntityMaterial()
    var atlas = EntityRenderer(self).getAtlasTexture()
    mesh[].render(material, atlas, 0'u32, 0'u32)
    destruct(atlas)
  else:
    self.blockTessellator.appendTessellatedBlock(fullBlock)
    let tessellator = self.blockTessellator.getTessellator()
    let material = EntityShaderManager(self).getEntityMaterial()
    var atlas = EntityRenderer(self).getAtlasTexture()
    tessellator.triggerIntercept(material, atlas)
    destruct(atlas)
  destruct(mref)

proc destruct(self: TntRenderer) {.impl: "tntrenderer_destruct".} =
  EntityRenderer_destruct(self)
