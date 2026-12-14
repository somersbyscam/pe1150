import api
import gfxmodelstypes
import gamemath

proc spikes(self: GuardianModel): array[12, ptr ModelPart] =
  [addr self.spikepart0, addr self.spikepart1, addr self.spikepart2, addr self.spikepart3,
   addr self.spikepart4, addr self.spikepart5, addr self.spikepart6, addr self.spikepart7,
   addr self.spikepart8, addr self.spikepart9, addr self.spikepart10, addr self.spikepart11]

proc turnEye(self: GuardianModel, a0: Vec3, a1: Vec3, view: Vec3) =
  self.eye.pos.y = if 0.0'f32 < a0.y - a1.y: 0.0'f32 else: 1.0'f32
  let dx = a1.x - a0.x
  let dz = a1.z - a0.z
  let len = sqrt(dz * dz + dx * dx)
  var nx = 0.0'f32
  var nz = 0.0'f32
  if 0.0001 <= float64(len):
    let inv = 1.0'f32 / len
    nx = dx * inv
    nz = dz * inv
  let angle = Math.PI * 0.5'f32
  let c = cos(angle)
  let s = sin(angle)
  let dot = (c * nz - s * nx) * view.z + (s * nz + c * nx) * view.x
  var sign = 0.0'f32
  if dot != 0.0'f32:
    sign = if not (dot >= 0.0'f32): -1.0'f32 else: 1.0'f32
  self.eye.pos.x = (sign + sign) * sqrt(abs(dot))

proc construct(self: GuardianModel, geometry: GeometryPtr, a1: bool) {.impl: "guardianmodel_construct".} =
  construct(Model(self))
  self.defaultMaterial = newMceMaterialPtr(MceRenderMaterialGroup.switchable, if a1: "guardian_ghost" else: "guardian")
  construct(self.head, 0, 0, 64, 32)
  construct(self.eye, 0, 0, 64, 32)
  construct(self.tailpart0, 0, 0, 64, 32)
  construct(self.tailpart1, 0, 0, 64, 32)
  construct(self.tailpart2, 0, 0, 64, 32)
  let parts = self.spikes()
  for i in 0 ..< 12:
    construct(parts[i][], 0, 0, 64, 32)
  self.activeMaterial = addr self.defaultMaterial
  self.registerParts(self.head)
  self.registerParts(self.eye)
  self.registerParts(self.tailpart0)
  self.registerParts(self.tailpart1)
  self.registerParts(self.tailpart2)
  for i in 0 ..< 12:
    self.registerParts(parts[i][])
    self.head.addChild(parts[i])
  self.head.addChild(addr self.eye)
  self.head.addChild(addr self.tailpart0)
  self.tailpart0.addChild(addr self.tailpart1)
  self.tailpart1.addChild(addr self.tailpart2)
  discard self.head.load(geometry, "head", nil)
  discard self.eye.load(geometry, "eye", nil)
  discard self.tailpart0.load(geometry, "tailpart0", nil)
  discard self.tailpart1.load(geometry, "tailpart1", nil)
  discard self.tailpart2.load(geometry, "tailpart2", nil)
  for i in 0 ..< 12:
    discard parts[i][].load(geometry, "spikepart" & $i, nil)

proc render(self: GuardianModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "guardianmodel_render".} =
  if not (0.0'f32 >= bob):
    self.setupAnim(entity, time, r, bob, yRot, xRot, scale)
  self.head.render(self, scale, false)

proc setupAnim(self: GuardianModel, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "guardianmodel_setupAnim".} =
  let guardian = Guardian(entity)
  var partial = 0.0'f32
  if not guardian.isElderGhost():
    partial = bob - float32(entity.tickCount)
  let degrad = Math.DEGRAD
  self.head.rot.y = yRot * degrad
  self.head.rot.x = xRot * degrad
  let spikeAnim = guardian.getSpikesAnimation(partial)
  let pi = Math.PI
  let f20 = bob * 1.5'f32
  let ss = Math.mSinScale
  let f16 = (1.0'f32 - spikeAnim) * -0.55'f32 + 1.0'f32
  let parts = self.spikes()
  for i in 0 ..< 12:
    let part = parts[i]
    let angles = GuardianModel.SPIKE_ANGLES[i]
    let offsets = GuardianModel.SPIKE_POSITIONS[i]
    part.rot.x = angles[0] * pi
    part.rot.y = angles[1] * pi
    part.rot.z = angles[2] * pi
    let idx = ftoi((float32(i) + f20) * ss + 16384.0'f32)
    part.pos.x = (mthTable(idx) * 0.01'f32 + f16) * offsets[0]
    part.pos.y = (mthTable(idx) * 0.01'f32 + f16) * offsets[1] + 16.0'f32
    part.pos.z = (mthTable(idx) * 0.01'f32 + f16) * offsets[2]
  let tail = guardian.getTailAnimation(partial)
  let u = ftoi(ss * tail)
  self.tailpart0.rot.y = mthTable(u) * 0.05'f32 * pi
  self.tailpart1.rot.y = 0.1'f32 * pi * mthTable(u)
  self.tailpart1.pos = Vec3(x: -1.5'f32, y: 0.5'f32, z: 14.0'f32)
  self.tailpart2.rot.y = mthTable(u) * 0.15'f32 * pi
  self.tailpart2.pos = Vec3(x: 0.5'f32, y: 0.5'f32, z: 6.0'f32)
  self.eye.pos.z = -8.25'f32
  if guardian.isElderGhost():
    return
  let target = guardian.getTargetEntity()
  let level = entity.getLevel()
  let eyeTarget = guardian.getEyeTarget()
  let fetched = level.fetchEntity(eyeTarget, false)
  var other = target
  if other.isNil:
    other = fetched
  if not other.isNil:
    let otherEye = other.getEyePos()
    let ownEye = entity.getEyePos()
    let view = entity.getViewVector(0.0'f32)
    self.turnEye(otherEye, ownEye, view)
  self.eye.visible = true

proc moveEye(self: GuardianModel, a0: Vec3, a1: Vec3, a2: Vec3) {.impl: "guardianmodel_moveEye".} =
  self.turnEye(a0, a1, a2)

proc destruct(self: GuardianModel) {.impl: "guardianmodel_destruct".} =
  let parts = self.spikes()
  for i in countdown(11, 0):
    destruct(parts[i][])
  destruct(self.tailpart2)
  destruct(self.tailpart1)
  destruct(self.tailpart0)
  destruct(self.eye)
  destruct(self.head)
  destruct(self.defaultMaterial)
  Model_destruct(self)
