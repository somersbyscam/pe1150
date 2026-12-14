import gfxentitytypes
import ../models/gfxmodelstypes
import api

const boatTexturePaths: array[6, string] = [
  "textures/entity/boat/boat_oak", "textures/entity/boat/boat_spruce",
  "textures/entity/boat/boat_birch", "textures/entity/boat/boat_jungle",
  "textures/entity/boat/boat_acacia", "textures/entity/boat/boat_darkoak"]

proc construct(self: BoatRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "boatrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, true)
  self.listener = newAppPlatformListener()
  self.model = newBoatModel()
  self.waterHoleMaterial = newMceMaterialPtr(MceRenderMaterialGroup.common, "water_hole")
  for i in 0 .. 5:
    self.textures[i] = newMceTexturePtr()
  construct(self.waterHoleMesh)
  for i in 0 .. 5:
    var loaded = textures.getTexture(ResourceLocation(path: boatTexturePaths[i]), false)
    self.textures[i].assign(loaded)
    destruct(loaded)

proc calculateBoatTransform(self: BoatRenderer, matrix: var Matrix, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "boatrenderer_calculateBoatTransform".} =
  let id = cast[uint32](cast[uint64](entity.getUniqueID().id) and 0xffffffff'u64)
  let hash = (id * 0x5cb26d1'u32 + 0x181c9'u32) * id
  let jitterX = (float32((hash shr 16) and 7) + 0.5'f32) * 0.0005'f32 + -0.002'f32
  let jitterY = (float32((hash shr 20) and 7) + 0.5'f32) * 0.0005'f32 + -0.002'f32
  let jitterZ = (0.5'f32 + float32((hash shr 24) and 7)) * 0.0005'f32 + -0.002'f32
  matTranslate(matrix, jitterX, jitterY, jitterZ)
  let rotation = entity.getInterpolatedRotation(partialTicks)
  matrix = Matrix.IDENTITY
  translatePos(matrix, pos.x, pos.y, pos.z)
  glmRotate(matrix, 180'f32 - yaw, 0, 1, 0)
  glmRotate(matrix, -rotation.x, 0, 0, 1)
  let boat = Boat(entity)
  let hurt = float32(boat.getHurtTime()) - partialTicks
  let health = boat.getHealth()
  if hurt > 0'f32:
    let remaining = float32(40'i32 - health) - partialTicks

    let damage = maxss(0'f32, remaining)
    let strength = hurt * 0.1'f32
    let wave = mthTable(ftoi(mthSinScale() * hurt))
    glmRotate(matrix, float32(boat.getHurtDir()) * (strength * damage * wave), 1, 0, 0)
  for i in 0 .. 7:
    matrix.m[i] = -matrix.m[i]

proc render(self: BoatRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "boatrenderer_render".} =
  var mref = worldStack().push()
  let position = pos
  var transform = Matrix.IDENTITY
  self.calculateBoatTransform(transform, entity, position, yaw, partialTicks)
  let world = mref.deref()
  world[] = matMultiply(world[], transform)
  EntityShaderManager(self).setupShaderParameters(entity, partialTicks)
  let wood = Boat(entity).getWoodID()
  self.model.activeTexture = addr self.textures[int(wood)]
  BoatModel_render(self.model, entity, partialTicks, 0'f32, -0.1'f32, 0'f32, 0'f32, 0.0625'f32)
  destruct(mref)

proc renderWaterHole(self: BoatRenderer, entity: Entity, pos: Vec3, a2: Vec2, partialTicks: float32) {.impl: "boatrenderer_renderWaterHole".} =
  if not self.waterHoleMesh.isValid():
    var built = PrefabMeshGenerator.buildUnitCube()
    self.waterHoleMesh.assign(built)
    destruct(built)
  var blockPos: BlockPos
  construct(blockPos, pos)
  let region = entity.getRegion()
  if not region.getMaterial(BlockPos(x: blockPos.x, y: blockPos.y +% 1'i32, z: blockPos.z)).isLiquid():
    var mref = worldStack().push()
    var transform = Matrix.IDENTITY
    self.calculateBoatTransform(transform, entity, pos, a2.y, partialTicks)
    let world = mref.deref()
    world[] = matMultiply(world[], transform)
    let scaled = mref.deref()
    for i in 0 .. 3:
      scaled.m[i] = scaled.m[i] * 1.7'f32
      scaled.m[4 + i] = scaled.m[4 + i] * 0.4'f32
    if not BaseEntityRenderer(self).forceTessellateIntercept():
      self.waterHoleMesh.render(self.waterHoleMaterial, 0'u32, 0'u32)
    else:
      PrefabMeshGenerator.tessellateUnitCube(tessInstance())
      tessInstance().triggerIntercept(self.waterHoleMaterial, MceTexturePtr.NONE)
    destruct(mref)

proc onAppSuspended(self: BoatRenderer) {.impl: "boatrenderer_onAppSuspended".} =
  self.waterHoleMesh.reset()

proc destruct(self: BoatRenderer) {.impl: "boatrenderer_destruct".} =
  destruct(self.waterHoleMesh)
  for i in countdown(5, 0):
    destruct(self.textures[i])
  destruct(self.waterHoleMaterial)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)
