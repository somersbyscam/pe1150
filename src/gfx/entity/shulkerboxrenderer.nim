import api
import ../models/gfxmodelstypes

const shulkerBoxTexturePaths: array[16, string] = [
  "textures/entity/shulker/shulker_white", "textures/entity/shulker/shulker_orange",
  "textures/entity/shulker/shulker_magenta", "textures/entity/shulker/shulker_light_blue",
  "textures/entity/shulker/shulker_yellow", "textures/entity/shulker/shulker_lime",
  "textures/entity/shulker/shulker_pink", "textures/entity/shulker/shulker_gray",
  "textures/entity/shulker/shulker_silver", "textures/entity/shulker/shulker_cyan",
  "textures/entity/shulker/shulker_purple", "textures/entity/shulker/shulker_blue",
  "textures/entity/shulker/shulker_brown", "textures/entity/shulker/shulker_green",
  "textures/entity/shulker/shulker_red", "textures/entity/shulker/shulker_black"]

proc construct(self: ShulkerBoxRenderer, textures: MceTextureGroup, a1: GeometryGroup) {.impl: "shulkerboxrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  for i in 0 .. 15:
    self.textures[i] = newMceTexturePtr()
  var geometry = a1.getGeometry("geometry.snowgolem")
  self.model = newShulkerBoxModel(geometry)
  destruct(geometry)
  for i in 0 .. 15:
    var loaded = textures.getTexture(ResourceLocation(path: shulkerBoxTexturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)

proc render(self: ShulkerBoxRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "shulkerboxrenderer_render".} =
  let box = ShulkerBoxBlockEntity(entity)
  var mref = MatrixStack.World.push()
  let m = mref.deref()
  for i in 0 .. 3:
    m.m[12 + i] = pos.z * m.m[8 + i] + pos.x * m.m[i] + m.m[12 + i] + pos.y * m.m[4 + i]
  let facing = int32(cast[int8](box.getFacingDir()))
  if uint32(facing) <= 5'u32:
    case facing
    of 0:
      for i in 0 .. 3:
        m.m[12 + i] = ((m.m[i] - m.m[4 + i]) + m.m[8 + i]) * 0.5'f32 + m.m[12 + i]
    of 1:
      for i in 0 .. 3:
        m.m[12 + i] = (m.m[4 + i] * 1.5'f32 + m.m[12 + i]) + (m.m[8 + i] + m.m[i]) * 0.5'f32
      glmRotate(m[], 180'f32, 1, 0, 0)
    of 2:
      for i in 0 .. 3:
        m.m[12 + i] = ((m.m[4 + i] + m.m[i]) - m.m[8 + i]) * 0.5'f32 + m.m[12 + i]
      glmRotate(m[], 90'f32, 1, 0, 0)
    of 3:
      for i in 0 .. 3:
        m.m[12 + i] = ((m.m[4 + i] + m.m[i]) * 0.5'f32 + m.m[12 + i]) + m.m[8 + i] * 1.5'f32
      glmRotate(m[], 90'f32, 1, 0, 0)
      glmRotate(m[], 180'f32, 0, 0, 1)
    of 4:
      for i in 0 .. 3:
        m.m[12 + i] = ((m.m[4 + i] - m.m[i]) + m.m[8 + i]) * 0.5'f32 + m.m[12 + i]
      glmRotate(m[], 90'f32, 1, 0, 0)
      glmRotate(m[], -90'f32, 0, 0, 1)
    else:
      for i in 0 .. 3:
        m.m[12 + i] = (m.m[i] * 1.5'f32 + m.m[12 + i]) + (m.m[8 + i] + m.m[4 + i]) * 0.5'f32
      glmRotate(m[], 90'f32, 1, 0, 0)
      glmRotate(m[], 90'f32, 0, 0, 1)
  matScale(m[], cast[float32](0x3d7ff584'u32))
  let oldFirst = box.getOldOpenness()
  let open = box.getOpenness()
  let oldSecond = box.getOldOpenness()
  let t = (1'f32 - oldFirst) + (oldSecond - open) * a4
  self.model.unk1f4 = t * t * t - 1'f32
  var blockPos: BlockPos
  if box.isInWorld():
    blockPos = box.getPosition()
  else:
    construct(blockPos, BlockEntityRenderDispatcher.getPlayerPosition())
  var uvScale = Vec2.ONE
  if a7 != 0:
    uvScale = Vec2(x: 4'f32, y: 4'f32)
  EntityShaderManager(self).setupShaderParameters(region, blockPos, a4, uvScale)
  self.renderModel(self.model, self.textures[int(a3)], material, texture)
  destruct(mref)

proc destruct(self: ShulkerBoxRenderer) {.impl: "shulkerboxrenderer_destruct".} =
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  for i in countdown(15, 0):
    destruct(self.textures[i])
  BlockEntityRenderer_destruct(self)
