import ../models/gfxmodelstypes
import api

const bedTexturePaths: array[16, string] = [
  "textures/entity/bed/white", "textures/entity/bed/orange", "textures/entity/bed/magenta",
  "textures/entity/bed/light_blue", "textures/entity/bed/yellow", "textures/entity/bed/lime",
  "textures/entity/bed/pink", "textures/entity/bed/gray", "textures/entity/bed/silver",
  "textures/entity/bed/cyan", "textures/entity/bed/purple", "textures/entity/bed/blue",
  "textures/entity/bed/brown", "textures/entity/bed/green", "textures/entity/bed/red",
  "textures/entity/bed/black"]
const bedOffsetX: array[4, float32] = [1'f32, 0, 0, 1]
const bedOffsetZ: array[4, float32] = [1'f32, 1, 0, 0]
const bedAngle: array[4, float32] = [180'f32, -90, 0, 90]

proc construct(self: BedRenderer, textures: MceTextureGroup) {.impl: "bedrenderer_construct".} =
  construct(BaseEntityRenderer(self))
  self.unk4c = newMceTexturePtr()
  self.model = newBedModel()
  for i in 0 .. 15:
    self.textures[i] = newMceTexturePtr()
  for i in 0 .. 15:
    var loaded = textures.getTexture(ResourceLocation(path: bedTexturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)

proc render(self: BedRenderer, region: BlockSource, entity: BlockEntity, pos: Vec3, a3: uint8, a4: float32, material: MceMaterialPtr, texture: MceTexturePtr, a7: int32) {.impl: "bedrenderer_render".} =
  if not BedBlock.isHeadPiece(int32(a3)):
    return
  if ord(entity.getType()) != 27:
    return
  let color = BedBlockEntity(entity).color
  var index = 0'i32
  if -1 < color:
    index = color
  if not (color < 16):
    index = 15
  var mref = worldStack().push()
  let direction = int(a3 and 3'u8)
  let x = bedOffsetX[direction] + pos.x
  let y = pos.y + 0.5625'f32
  let z = bedOffsetZ[direction] + pos.z
  matTranslate(mref.deref()[], x, y, z)
  glmRotate(mref.deref()[], 90'f32, 1, 0, 0)
  glmRotate(mref.deref()[], bedAngle[direction], 0, 0, 1)
  EntityShaderManager(self).setupShaderParameters(region, entity.getPosition(), a4, Vec2.ONE)
  BlockEntityRenderer(self).renderModel(Model(self.model), self.textures[index], material, texture)
  destruct(mref)

proc destruct(self: BedRenderer) {.impl: "bedrenderer_destruct".} =
  for i in countdown(15, 0):
    destruct(self.textures[i])
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  destruct(self.unk4c)
  BlockEntityRenderer_destruct(self)
