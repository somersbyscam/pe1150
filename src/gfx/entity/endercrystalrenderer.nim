import gfxentitytypes
import ../models/gfxmodelstypes
import gamemath
import api

proc construct(self: EnderCrystalRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup) {.impl: "endercrystalrenderer_construct".} =
  construct(EntityRenderer(self), dispatcher, textures, false)
  self.listener = newAppPlatformListener()
  self.model = newEnderCrystalModel()
  self.texture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/endercrystal/endercrystal"), false)
  self.beamTexture = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/endercrystal/endercrystal_beam"), false)

proc render(self: EnderCrystalRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "endercrystalrenderer_render".} =
  let time = EnderCrystal(entity).time
  var mref = worldStack().push()
  translatePos(mref.deref()[], pos.x, pos.y, pos.z)
  var bob = mthTable(ftoi(0.2'f32 * (float32(time) + partialTicks) * mthSinScale())) * 0.5'f32
  EntityShaderManager(self).setupShaderParameters(entity, partialTicks)
  bob = bob + 0.5'f32
  self.model.activeTexture = addr self.texture
  EnderCrystalModel_render(self.model, entity, 0'f32, (float32(time) + partialTicks) * 3'f32, (bob * bob + bob) * 0.2'f32, 0'f32, 0'f32, 0.0625'f32)
  destruct(mref)

proc renderEffects(self: EnderCrystalRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "endercrystalrenderer_renderEffects".} =
  let target = entity.getEntityData().getPos(48'u16)
  if target.x == BlockPos.ZERO.x and target.y == BlockPos.ZERO.y and target.z == BlockPos.ZERO.z:
    return
  let current = entity.getInterpolatedPosition(partialTicks)
  var corner: Vec3
  construct(corner, target)
  let start = Vec3(x: corner.x + (pos.x - current.x), y: corner.y + (pos.y - current.y), z: corner.z + (pos.z - current.z))
  let again = entity.getInterpolatedPosition(partialTicks)
  let finish = Vec3(x: (pos.x - current.x) + again.x, y: (pos.y - current.y) + again.y, z: (pos.z - current.z) + again.z)
  let tessellator = tessInstance()
  EnderCrystalRenderer.tessellateCrystalBeam(tessellator, start, finish)
  let scroll = (float32(entity.tickCount) + partialTicks) * 0.01'f32
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL, partialTicks, Vec4(x: 0'f32, y: scroll, z: 1'f32, w: 1'f32))
  let intercept = BaseEntityRenderer(self).forceTessellateIntercept()
  var material = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_beam")
  if not intercept:
    tessellator.draw(material, self.beamTexture)
  else:
    tessellator.triggerIntercept(material, self.beamTexture)
  destruct(material)

proc tessellateCrystalBeam(T: typedesc[EnderCrystalRenderer], tessellator: Tessellator, start: Vec3, finish: Vec3) {.impl: "endercrystalrenderer_tessellateCrystalBeam".} =
  var dx = finish.x - start.x
  var dy = finish.y - start.y
  var dz = finish.z - start.z
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  if 0.0001'f32 <= length:
    let inv = 1'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = 0'f32
    dy = 0'f32
    dz = 0'f32
  let up = Vec3.UNIT_Y
  let ax = up.z * dy - up.y * dz
  let ay = up.x * dz - up.z * dx
  let az = up.y * dx - up.x * dy
  var bx = ay * dz - az * dy
  var by = az * dx - ax * dz
  var bz = ax * dy - ay * dx
  let sideLength = sqrt(bz * bz + bx * bx + by * by)
  if 0.0001'f32 <= sideLength:
    let inv = 1'f32 / sideLength
    bx = bx * inv
    by = by * inv
    bz = bz * inv
  else:
    bx = 0'f32
    by = 0'f32
    bz = 0'f32
  var cx = bz * dy - by * dz
  var cy = dz * bx - bz * dx
  var cz = dx * by - dy * bx
  let normalLength = sqrt(cz * cz + cy * cy + cx * cx)
  if 0.0001'f32 <= normalLength:
    let inv = 1'f32 / normalLength
    cx = cx * inv
    cy = cy * inv
    cz = cz * inv
  else:
    cx = 0'f32
    cy = 0'f32
    cz = 0'f32
  tessellator.begin(McePrimitiveMode(3), 18'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  for i in 0'i32 ..< 9'i32:
    let angle = float32(i mod 8) * 0.125'f32 * Math.TAU
    let s = sin(angle) * 0.75'f32
    let c = cos(angle) * 0.75'f32
    let u = float32(i) * 0.125'f32
    tessellator.color(0'f32, 0'f32, 0'f32, 1'f32)
    let ox = c * cx + s * bx
    let oy = c * cy + s * by
    let oz = c * cz + s * bz
    tessellator.vertexUV(Vec3(x: ox * 0.2'f32 + start.x, y: oy * 0.2'f32 + start.y, z: oz * 0.2'f32 + start.z), u, 0'f32)
    tessellator.color(1'f32, 1'f32, 1'f32, 1'f32)
    tessellator.vertexUV(Vec3(x: ox + finish.x, y: oy + finish.y, z: oz + finish.z), u, 1'f32)

proc destruct(self: EnderCrystalRenderer) {.impl: "endercrystalrenderer_destruct".} =
  destruct(self.beamTexture)
  destruct(self.texture)
  if self.model != nil:
    self.model.destruct()
  self.model = nil
  AppPlatformListener_destruct(self.listener)
  EntityRenderer_destruct(self)
