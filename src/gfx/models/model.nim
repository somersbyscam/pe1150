import api
import gfxmodelstypes

proc render(self: Model, entity: Entity, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "model_render".} =
  self.render()

proc setupAnim(self: Model, time: float32, r: float32, bob: float32, yRot: float32, xRot: float32, scale: float32) {.impl: "model_setupAnim".} =
  discard

proc prepareMobModel(self: Model, mob: Mob, time: float32, r: float32, a: float32) {.impl: "model_prepareMobModel".} =
  discard

proc render(self: Model) {.impl: "model_renderV2".} =
  discard

proc construct(self: Model) {.impl: "model_construct".} =
  construct(AppPlatformListener(self))
  self.attackTime = 0
  self.young = true
  self.riding = false
  self.activeMaterial = nil
  self.activeTexture = nil
  self.parts = @[]

proc destruct(self: Model) {.impl: "model_destruct".} =
  self.parts = @[]
  AppPlatformListener_destruct(self)

proc clear(self: Model) {.impl: "model_clear".} =
  for part in self.parts:
    part.mesh.reset()

proc onAppSuspended(self: Model) {.impl: "model_onAppSuspended".} =
  self.clear()

proc buildAABB(self: Model): AABB {.impl: "model_buildAABB".} =
  construct(result)
  result.min = Vec3(x: 3.4028235e38'f32, y: 3.4028235e38'f32, z: 3.4028235e38'f32)
  result.max = Vec3(x: -3.4028235e38'f32, y: -3.4028235e38'f32, z: -3.4028235e38'f32)
  for part in self.parts:
    part[].expandAABB(result)

proc getLeashOffsetPosition(self: Model): Vec3 {.impl: "model_getLeashOffsetPosition".} =
  self.leashOffset

proc getHeightAdjustment(self: Model): float32 {.impl: "model_getHeightAdjustment".} =
  0.0

proc copyModelPart(T: typedesc[Model], src: ModelPart, dst: var ModelPart) {.impl: "model_copyModelPart".} =
  dst.rot = src.rot
  dst.pos = src.pos
  dst.offset = src.offset

proc registerParts(self: Model, part: var ModelPart) {.impl: "model_registerParts".} =
  self.parts.add(addr part)
