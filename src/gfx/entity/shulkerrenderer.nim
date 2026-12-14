import ../models/gfxmodelstypes
import api

const shulkerTexturePaths = [
  "textures/entity/shulker/shulker_white",
  "textures/entity/shulker/shulker_orange",
  "textures/entity/shulker/shulker_magenta",
  "textures/entity/shulker/shulker_light_blue",
  "textures/entity/shulker/shulker_yellow",
  "textures/entity/shulker/shulker_lime",
  "textures/entity/shulker/shulker_pink",
  "textures/entity/shulker/shulker_gray",
  "textures/entity/shulker/shulker_silver",
  "textures/entity/shulker/shulker_cyan",
  "textures/entity/shulker/shulker_purple",
  "textures/entity/shulker/shulker_blue",
  "textures/entity/shulker/shulker_brown",
  "textures/entity/shulker/shulker_green",
  "textures/entity/shulker/shulker_red",
  "textures/entity/shulker/shulker_black"]

proc construct(self: ShulkerRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr, a3: BlockTessellator) {.impl: "shulkerrenderer_construct".} =
  let model = newShulkerModel(a2)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/shulker/shulker_purple"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 0.5'f32)
  destruct(skin)
  for i in 0 .. 15:
    self.textures[i] = newMceTexturePtr()
  for i in 0 .. 15:
    var loaded = textures.getTexture(ResourceLocation(path: shulkerTexturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)

proc render(self: ShulkerRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "shulkerrenderer_render".} =
  let shulker = Shulker(entity)
  let variant = cast[uint32](entity.getVariant())
  var colorIndex = 0x10'u32
  if variant < 0x11'u32:
    colorIndex = variant
  let interpolation = shulker.getClientSideTeleportInterpolation()
  var renderPos = pos
  if 0 < interpolation and shulker.hasValidInterpolationPositions():
    let attach = shulker.getAttachPos()
    let oldAttach = shulker.getOldAttachPosition()
    var blend = (float32(interpolation) - partialTicks) / float32(shulker.unkf98)
    blend = blend * blend
    let delta = initVec3(BlockPos(x: attach.x - oldAttach.x, y: attach.y - oldAttach.y, z: attach.z - oldAttach.z))
    renderPos = Vec3(x: pos.x - delta.x * blend, y: pos.y - delta.y * blend, z: pos.z - blend * delta.z)

  MobRenderer(self).renderModel(self.model, self.textures[0xf - int(colorIndex)], entity, renderPos, yaw, partialTicks)

proc setupRotations(self: ShulkerRenderer, entity: Entity, bob: float32, bodyYaw: float32, matrix: var Matrix, partialTicks: float32) {.impl: "shulkerrenderer_setupRotations".} =
  MobRenderer_setupRotations(self, entity, bob, bodyYaw, matrix, partialTicks)
  case Shulker(entity).getAttachFace() and 0xff
  of 1:
    for i in 0 .. 3:
      matrix.m[12 + i] = matrix.m[12 + i] + matrix.m[4 + i]
    glmRotate(matrix, 180'f32, 1, 0, 0)
  of 2:
    for i in 0 .. 3:
      matrix.m[12 + i] = (matrix.m[8 + i] + matrix.m[4 + i]) * 0.5'f32 + matrix.m[12 + i]
    glmRotate(matrix, 90'f32, 1, 0, 0)
    glmRotate(matrix, 180'f32, 0, 0, 1)
  of 3:
    for i in 0 .. 3:
      matrix.m[12 + i] = (matrix.m[4 + i] - matrix.m[8 + i]) * 0.5'f32 + matrix.m[12 + i]
    glmRotate(matrix, 90'f32, 1, 0, 0)
  of 4:
    for i in 0 .. 3:
      matrix.m[12 + i] = (matrix.m[4 + i] + matrix.m[i]) * 0.5'f32 + matrix.m[12 + i]
    glmRotate(matrix, 90'f32, 1, 0, 0)
    glmRotate(matrix, 90'f32, 0, 0, 1)
  of 5:
    for i in 0 .. 3:
      matrix.m[12 + i] = (matrix.m[4 + i] - matrix.m[i]) * 0.5'f32 + matrix.m[12 + i]
    glmRotate(matrix, 90'f32, 1, 0, 0)
    glmRotate(matrix, -90'f32, 0, 0, 1)
  else:
    discard
  matScale(matrix, 0.999'f32)

proc destruct(self: ShulkerRenderer) {.impl: "shulkerrenderer_destruct".} =
  for i in countdown(15, 0):
    destruct(self.textures[i])
  MobRenderer_destruct(self)
