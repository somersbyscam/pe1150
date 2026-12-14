import ../models/gfxmodelstypes
import api

const skullTexturePaths: array[6, string] = [
  "textures/entity/skulls/skeleton", "textures/entity/skulls/wither_skeleton",
  "textures/entity/skulls/zombie", "textures/entity/steve",
  "textures/entity/skulls/creeper", "textures/entity/dragon/dragon"]

proc construct(self: SkullBlockRenderer, textures: MceTextureGroup) {.impl: "skullblockrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.headModel = newSkeletonHeadModel(0'i32, 0'i32, 64'i32, 32'i32)
  self.humanoidHeadModel = newSkeletonHeadModel(0'i32, 0'i32, 64'i32, 64'i32)
  self.dragonHeadModel = newDragonHeadModel()
  for i in 0 .. 5:
    self.textures[i] = newMceTexturePtr()
  for i in 0 .. 5:
    var loaded = textures.getTexture(ResourceLocation(path: skullTexturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)

proc render(self: SkullBlockRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "skullblockrenderer_render".} =
  let skull = SkullBlockEntity(entity)
  let inWorld = entity.isInWorld()
  let rotation = float32(skull.getRotation() * 360'i32) * 0.0625'f32
  var direction = 0'i32
  if inWorld:
    direction = int32(a3 and 7'u8)
  var uvScale: Vec2
  if a7 == 0:
    uvScale = Vec2.ONE
  else:
    uvScale = Vec2(x: 8'f32, y: 4'f32)
  var lightPos: BlockPos
  if entity.isInWorld():
    lightPos = entity.getPosition()
  else:
    construct(lightPos, BlockEntityRenderDispatcher.getPlayerPosition())
  EntityShaderManager(self).setupShaderParameters(region, lightPos, a4, uvScale)
  let skullType = skull.getSkullType()
  let mouth = skull.getMouthAnimation(a4)
  self.renderSkull(pos, direction, rotation, SkullBlockEntitySkullType(skullType), 0'f32, addr material, addr texture, 0'i32, mouth)

proc renderSkull(self: SkullBlockRenderer, pos: Vec3, a1: int32, a2: float32, skullType: SkullBlockEntitySkullType, a4: float32, material: ptr MceMaterialPtr, texture: ptr MceTexturePtr, a7: int32, a8: float32) {.impl: "skullblockrenderer_renderSkull".} =
  var kind = 3'i32
  if int32(skullType) < 6:
    kind = int32(skullType)
  self.dragonHeadModel.animTime = a8
  if kind == -1:
    return
  let model = if kind == 5: Model(self.dragonHeadModel)
              elif kind == 3: Model(self.humanoidHeadModel)
              else: Model(self.headModel)
  var mref = worldStack().push()
  var angle: float32
  case a1
  of 1:
    angle = a2
    matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y, 0.5'f32 + pos.z)
  of 2:
    angle = a2
    matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y + 0.25'f32, pos.z + 0.74'f32)
  of 3:
    matTranslate(mref.deref()[], pos.x + 0.5'f32, pos.y + 0.25'f32, pos.z + 0.26'f32)
    angle = 180'f32
  of 4:
    matTranslate(mref.deref()[], pos.x + 0.74'f32, pos.y + 0.25'f32, pos.z + 0.5'f32)
    angle = 270'f32
  else:
    matTranslate(mref.deref()[], pos.x + 0.26'f32, pos.y + 0.25'f32, pos.z + 0.5'f32)
    angle = 90'f32
  let flipped = mref.deref()
  for i in 0 .. 7:
    flipped.m[i] = -flipped.m[i]
  glmRotate(mref.deref()[], angle, 0, 1, 0)
  var textureIndex = 3'i32
  if cast[uint32](kind) < 6'u32:
    textureIndex = kind
  if material == nil or texture == nil:
    BlockEntityRenderer(self).renderModel(model, self.textures[textureIndex])
  else:
    BlockEntityRenderer(self).renderModel(model, self.textures[textureIndex], material[], texture[])
  destruct(mref)

proc getTextureForSkullType(self: SkullBlockRenderer, skullType: SkullBlockEntitySkullType): MceTexturePtr {.impl: "skullblockrenderer_getTextureForSkullType".} =
  if uint32(skullType) < 6: self.textures[int32(skullType)]
  else: self.textures[3]

proc destruct(self: SkullBlockRenderer) {.impl: "skullblockrenderer_destruct".} =
  for i in countdown(5, 0):
    destruct(self.textures[i])
  if self.dragonHeadModel != nil:
    self.dragonHeadModel.destruct()
  self.dragonHeadModel = nil
  if self.humanoidHeadModel != nil:
    self.humanoidHeadModel.destruct()
  self.humanoidHeadModel = nil
  if self.headModel != nil:
    self.headModel.destruct()
  self.headModel = nil
  BlockEntityRenderer_destruct(self)
