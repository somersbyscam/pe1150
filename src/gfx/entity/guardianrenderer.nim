import gamemath
import gfxentitytypes
import ../models/gfxmodelstypes
import api

proc construct(self: GuardianRenderer, dispatcher: EntityRenderDispatcher, textures: MceTextureGroup, a2: GeometryPtr) {.impl: "guardianrenderer_construct".} =
  let model = newGuardianModel(a2, false)
  var skin = textures.getTexture(ResourceLocation(path: "textures/entity/guardian"), false)
  construct(MobRenderer(self), dispatcher, model, skin, 1'f32)
  destruct(skin)
  self.unk280 = 3
  self.unk284 = true
  self.unk288 = default(array[0x1a8, uint8])
  self.textures[0] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/guardian_elder"), false)
  self.textures[1] = newMceTexturePtr(textures, ResourceLocation(path: "textures/entity/guardian_beam"), false)
  self.ghostModel = newGuardianModel(a2, true)
  self.ghostModel.activeTexture = addr self.textures[0]

proc setupScale(self: GuardianRenderer, mob: Mob, matrix: var Matrix, partialTicks: float32) {.impl: "guardianrenderer_setupScale".} =
  let guardian = Guardian(mob)
  if guardian.isElder():
    matScale(matrix, guardian.unkfa4)

proc getPosition(self: GuardianRenderer, entity: Entity, a1: float32, a2: float32): Vec3 {.impl: "guardianrenderer_getPosition".} =
  Vec3(
    x: (entity.pos.x - entity.posOld.x) * a2 + entity.posOld.x,
    y: (entity.pos.y - entity.posOld.y) * a2 + (entity.posOld.y + a1),
    z: (entity.pos.z - entity.posOld.z) * a2 + entity.posOld.z)

proc normalizeOrZero(x, y, z: var float32) =
  let length = sqrt(z * z + x * x + y * y)
  if 0.0001'f32 <= length:
    let inv = 1'f32 / length
    x = x * inv
    y = y * inv
    z = z * inv
  else:
    x = Vec3.ZERO.x
    y = Vec3.ZERO.y
    z = Vec3.ZERO.z

proc render(self: GuardianRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "guardianrenderer_render".} =
  let guardian = Guardian(entity)
  if guardian.isElderGhost():

    self.renderGuardianGhost(entity, pos, yaw, partialTicks)
    return
  let skin = if guardian.isElder(): addr self.textures[0] else: addr self.skin
  MobRenderer(self).renderModel(self.model, skin[], entity, pos, yaw, partialTicks)
  let target = guardian.getTargetEntity()
  if target == nil:
    return
  let attack = guardian.getAttackAnimationScale(partialTicks)
  var mref = worldStack().push()
  var targetPos = target.getInterpolatedPosition(partialTicks)
  targetPos.y = target.height * -0.5'f32 + targetPos.y
  if guardian.isElder():
    targetPos.y = target.height * -0.5'f32 + targetPos.y
  let ownPos = entity.getInterpolatedPosition(partialTicks)
  var dx = targetPos.x - ownPos.x
  var dy = targetPos.y - ownPos.y
  var dz = targetPos.z - ownPos.z
  let tessellator = Tessellator.instance
  tessellator.begin(McePrimitiveMode(1), 0x5a'i32)
  tessellator.normal(0'f32, 1'f32, 0'f32)
  let eyeHeight = entity.getEyeHeight()
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  let baseX = pos.x
  let baseZ = pos.z
  let baseY = eyeHeight + pos.y
  if 0.0001'f32 <= length:
    let inv = 1'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  let up = Vec3.UNIT_Y
  let crossX = up.z * dy - up.y * dz
  let crossY = up.x * dz - up.z * dx
  let crossZ = up.y * dx - up.x * dy
  var sideX = crossY * dz - crossZ * dy
  var sideY = crossZ * dx - crossX * dz
  var sideZ = crossX * dy - crossY * dx
  normalizeOrZero(sideX, sideY, sideZ)
  var otherX = sideZ * dy - sideY * dz
  var otherY = sideX * dz - sideZ * dx
  var otherZ = sideY * dx - sideX * dy

  let otherLength = sqrt(otherZ * otherZ + otherY * otherY + otherX * otherX)
  if 0.0001'f32 <= otherLength:
    let inv = 1'f32 / otherLength
    otherX = otherX * inv
    otherY = otherY * inv
    otherZ = otherZ * inv
  else:
    otherX = Vec3.ZERO.x
    otherY = Vec3.ZERO.y
    otherZ = Vec3.ZERO.z
  let elder = guardian.isElder()
  let attackSq = attack * attack
  let ramp = 0.7490196228027344'f32 * attackSq
  let red = 0.250980406999588'f32 + ramp
  let green = ramp + 0.125490203499794'f32
  let blue = 0.501960813999176'f32 - attackSq * 0.250980406999588'f32
  let ident = Matrix.IDENTITY.m
  let spinRate = if elder: 0.05235987901687622'f32 else: 0.03490658476948738'f32
  let spin = spinRate * mthPi() * (float32(entity.tickCount) + partialTicks)
  let c = cos(spin)
  let s = sin(spin)
  tessellator.color(red, green, blue, 1'f32)

  let invLength = 1'f32 / sqrt(dz * dz + dx * dx + dy * dy)
  let nx = invLength * dx
  let ny = invLength * dy
  let nz = invLength * dz
  let t = 1'f32 - c
  let tx = nx * t
  let ty = ny * t
  let r01 = tx * ny + nz * s
  let r10 = ty * nx - nz * s
  let tz = t * nz
  let r02 = tx * nz - ny * s
  let r20 = nx * tz + ny * s
  let r12 = ty * nz + s * nx
  let r21 = ny * tz - s * nx
  let r00 = tx * nx + c
  let r11 = ty * ny + c
  let r22 = tz * nz + c
  let m00 = r02 * ident[8] + r00 * ident[0] + r01 * ident[4]
  let m01 = r02 * ident[9] + r00 * ident[1] + r01 * ident[5]
  let m02 = r02 * ident[10] + r00 * ident[2] + r01 * ident[6]
  let m10 = r12 * ident[8] + r10 * ident[0] + r11 * ident[4]
  let m11 = r12 * ident[9] + r10 * ident[1] + r11 * ident[5]
  let m12 = r12 * ident[10] + r10 * ident[2] + r11 * ident[6]
  let m20 = ident[8] * r22 + ident[0] * r20 + ident[4] * r21
  let m21 = ident[9] * r22 + ident[1] * r20 + ident[5] * r21
  let m22 = r22 * ident[10] + r20 * ident[2] + r21 * ident[6]
  let halfWidth = if elder: 0.25'f32 else: 0.15'f32
  let ox = ((sideZ * m20 + sideY * m10) + (sideX * m00 + ident[12])) * halfWidth
  let oy = ((m21 * sideZ + m11 * sideY) + (m01 * sideX + ident[13])) * halfWidth
  let oz = ((m22 * sideZ + m12 * sideY) + (m02 * sideX + ident[14])) * halfWidth
  tessellator.vertexUV(Vec3(x: ox + baseX, y: oy + baseY, z: oz + baseZ), 0'f32, 0'f32)
  tessellator.vertexUV(Vec3(x: baseX - ox, y: baseY - oy, z: baseZ - oz), 0.5'f32, 0'f32)
  let reach = length + 0.5'f32
  let endX = dx * reach + baseX
  let endY = dy * reach + baseY
  let endZ = dz * reach + baseZ
  tessellator.vertexUV(Vec3(x: endX - ox, y: endY - oy, z: endZ - oz), 0.5'f32, 1'f32)
  tessellator.vertexUV(Vec3(x: ox + endX, y: oy + endY, z: oz + endZ), 0'f32, 1'f32)
  let px = ((m20 * otherZ + m10 * otherY) + (m00 * otherX + ident[12])) * halfWidth
  let py = ((m21 * otherZ + m11 * otherY) + (m01 * otherX + ident[13])) * halfWidth
  let pz = ((m22 * otherZ + m12 * otherY) + (m02 * otherX + ident[14])) * halfWidth
  tessellator.vertexUV(Vec3(x: px + baseX, y: py + baseY, z: pz + baseZ), 0'f32, 0'f32)
  tessellator.vertexUV(Vec3(x: baseX - px, y: baseY - py, z: baseZ - pz), 0.5'f32, 0'f32)
  tessellator.vertexUV(Vec3(x: endX - px, y: endY - py, z: endZ - pz), 0.5'f32, 1'f32)
  tessellator.vertexUV(Vec3(x: px + endX, y: py + endY, z: pz + endZ), 0'f32, 1'f32)
  let uvAnim = Vec4(
    x: 0'f32,
    y: (float32(entity.tickCount) + partialTicks) * 0.4'f32,
    z: 1'f32,
    w: reach * 4'f32)
  EntityShaderManager(self).setupShaderParameters(entity, Color(r: red, g: green, b: blue, a: 1'f32), partialTicks, uvAnim)
  var beam = newMceMaterialPtr(MceRenderMaterialGroup.switchable, "entity_beam")
  tessellator.draw(beam, self.textures[1])
  destruct(beam)
  destruct(mref)

proc spikePart(model: GuardianModel, index: int): ptr ModelPart =
  case index
  of 0: addr model.spikepart0
  of 1: addr model.spikepart1
  of 2: addr model.spikepart2
  of 3: addr model.spikepart3
  of 4: addr model.spikepart4
  of 5: addr model.spikepart5
  of 6: addr model.spikepart6
  of 7: addr model.spikepart7
  of 8: addr model.spikepart8
  of 9: addr model.spikepart9
  of 10: addr model.spikepart10
  else: addr model.spikepart11

proc renderGuardianGhost(self: GuardianRenderer, entity: Entity, pos: Vec3, yaw: float32, partialTicks: float32) {.impl: "guardianrenderer_renderGuardianGhost".} =
  EntityShaderManager(self).setupShaderParameters(entity, Color.NIL,
    Color(r: 1'f32, g: 1'f32, b: 1'f32, a: 0.3'f32), Vec4(), 1'f32, partialTicks)
  var mref = worldStack().push()
  let ghost = self.ghostModel
  ghost.attackTime = 0'f32
  ghost.riding = false
  ghost.young = false
  self.unkc4 = 0'f32
  self.unkbc = 0'f32
  self.unkc0 = 0'f32
  self.setupPosition(entity, Vec3(x: pos.x, y: pos.y - entity.heightOffset, z: pos.z), mref.deref()[])
  self.setupRotations(entity, 0'f32, 0'f32, mref.deref()[], partialTicks)
  block:
    let m = mref.deref()
    for i in 0 .. 7:
      m.m[i] = -m.m[i]
  self.setupScale(Mob(entity), mref.deref()[], partialTicks)
  self.unkc8 = 0.0625'f32
  let ghostScale = entity.getEntityData().getFloat(0x27'u16)
  self.unkc8 = ghostScale * self.unkc8
  self.unkb0 = 0'f32
  self.unkb4 = 0'f32
  let ticks = float32(entity.tickCount)
  self.ghostModel.setupAnim(entity, 0'f32, 0'f32, 0'f32, 0'f32, 0'f32, self.unkc8)
  let time = ticks + partialTicks
  for i in 0 ..< 12:
    let spike = spikePart(self.ghostModel, i)
    spike.rot.x = GuardianModel.SPIKE_ANGLES[i][0] * mthPi()
    spike.rot.y = GuardianModel.SPIKE_ANGLES[i][1] * mthPi()
    spike.rot.z = GuardianModel.SPIKE_ANGLES[i][2] * mthPi()
    let wave = mthCos(float32(i) + time)
    spike.pos.x = (wave * 0.1'f32 + 1'f32) * GuardianModel.SPIKE_POSITIONS[i][0]
    spike.pos.y = (wave * 0.1'f32 + 1'f32) * GuardianModel.SPIKE_POSITIONS[i][1] + 16'f32
    spike.pos.z = (wave * 0.1'f32 + 1'f32) * GuardianModel.SPIKE_POSITIONS[i][2]
  if not entity.isInvisible():
    self.ghostModel.prepareMobModel(Mob(entity), 0'f32, 0'f32, partialTicks)
    self.ghostModel.render(entity, 0'f32, 0'f32, 0'f32, 0'f32, 0'f32, self.unkc8)
    self.renderLayers(entity, partialTicks, 0'f32, 0'f32, 0'f32, self.unkc8)
  destruct(mref)

proc destruct(self: GuardianRenderer) {.impl: "guardianrenderer_destruct".} =
  if self.ghostModel != nil:
    self.ghostModel.destruct()
  self.ghostModel = nil
  destruct(self.textures[1])
  destruct(self.textures[0])
  MobRenderer_destruct(self)
