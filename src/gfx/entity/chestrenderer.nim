import gfxentitytypes
import ../models/gfxmodelstypes
import api

const chestTexturePaths: array[5, string] = [
  "textures/entity/chest/double_normal",
  "textures/entity/chest/normal",
  "textures/entity/chest/trapped_double",
  "textures/entity/chest/trapped",
  "textures/entity/chest/ender"]

proc construct(self: ChestRenderer, textures: MceTextureGroup) {.impl: "chestrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  for i in 0 .. 4:
    self.textures[i] = newMceTexturePtr(textures, ResourceLocation(path: chestTexturePaths[i]), false)
  self.model = newChestModel(false)
  self.largeModel = newChestModel(true)

proc render(self: ChestRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "chestrenderer_render".} =
  let chest = ChestBlockEntity(entity)
  if not chest.isMainSubchest():
    return
  var mref = worldStack().push()
  matTranslate(mref.deref()[], pos.x, pos.y + 1'f32, pos.z + 1'f32)
  let flipped = mref.deref()
  for i in 4 .. 11:
    flipped.m[i] = -flipped.m[i]
  let centered = mref.deref()
  for i in 0 .. 3:
    centered.m[12 + i] = (centered.m[8 + i] + centered.m[i] + centered.m[4 + i]) * 0.5'f32 + centered.m[12 + i]
  if not entity.isInWorld():
    let shifted = mref.deref()
    for i in 0 .. 3:
      shifted.m[12 + i] = shifted.m[12 + i] - shifted.m[i]
  else:
    let turned = mref.deref()
    var angle = 0'f32
    if a3 == 2'u8:
      angle = 180'f32
    if a3 == 3'u8:
      angle = 0'f32
    if a3 == 4'u8:
      angle = 90'f32
    if a3 == 5'u8:
      angle = -90'f32
    glmRotate(turned[], angle, 0, 1, 0)
    let restored = mref.deref()
    for i in 0 .. 3:
      restored.m[12 + i] = restored.m[12 + i] - (restored.m[8 + i] + restored.m[i] + restored.m[4 + i]) * 0.5'f32
  if chest.isLargeChest():
    var side = -1'f32
    if a3 != 2'u8:
      side = if a3 == 5'u8: -1'f32 else: 1'f32
    let moved = mref.deref()
    let offset = side * chest.getModelOffsetX()
    for i in 0 .. 3:
      moved.m[12 + i] = offset * moved.m[i] + moved.m[12 + i]
  let oldOpenness = chest.getOldOpenness()
  let openness = chest.getOpenness()
  let oldOpennessAgain = chest.getOldOpenness()
  var textureIndex: int
  if chest.isTrappedChest():
    textureIndex = if chest.isLargeChest(): 2 else: 3
  elif chest.getIsGlobalChest():
    textureIndex = 4
  else:
    textureIndex = if chest.isLargeChest(): 0 else: 1
  let large = chest.isLargeChest()
  let f = 1'f32 - oldOpenness + (oldOpennessAgain - openness) * a4
  let model = if large: self.largeModel else: self.model
  model.unk3c.rot.x = (1'f32 - f * f * f) * -0.5'f32 * mthPi()
  var lightPos: BlockPos
  if entity.isInWorld():
    lightPos = entity.getPosition()
  else:
    construct(lightPos, BlockEntityRenderDispatcher.getPlayerPosition())
  var uvScale: Vec2
  if a7 == 0:
    uvScale = Vec2.ONE
  else:
    uvScale = Vec2(x: (if chest.isLargeChest(): 8'f32 else: 4'f32), y: 4'f32)
  EntityShaderManager(self).setupShaderParameters(region, lightPos, a4, uvScale)
  BlockEntityRenderer(self).renderModel(Model(model), self.textures[textureIndex], material, texture)
  destruct(mref)

proc destruct(self: ChestRenderer) {.impl: "chestrenderer_destruct".} =
  if self.largeModel != nil:
    self.largeModel.destruct()
  self.largeModel = nil
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  for i in countdown(4, 0):
    destruct(self.textures[i])
  BlockEntityRenderer_destruct(self)
