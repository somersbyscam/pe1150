import gamemath
import api
import game/ai/aitypes

proc dataProxy*(data: ptr BehaviorData, name: string, kind: int32): BehaviorDataDataProxy {.raises: [].} =
  if data.isNil:
    return nil
  if not data[].hasDataOfType(name, BehaviorDataDataType(kind)):
    return nil
  data[].data.getOrDefault(name)

proc pushBlockPos*(data: var BehaviorData, name: string, value: BlockPos) {.raises: [].} =
  data.data[name] = BehaviorDataBlockPosProxy(name: name, kind: BehaviorDataDataType(0), value: value)

proc actionEvent*(action, state: int32): ActionEvent {.raises: [].} =
  ActionEvent(unk0: [action, state], unk8: 0x200)

proc aimAt*(entity: Entity, pos: Vec3, yawMax, pitchMax: float32) {.raises: [].} =
  let dx = pos.x - entity.pos.x
  let dz = pos.z - entity.pos.z
  let dy = (pos.y - entity.pos.y) - entity.getHeadHeight()
  let invPi = 1.0'f64 / float64(Math.PI)
  let yawTarget = float32(arctan2(float64(dz), float64(dx)) * 180.0'f64 * invPi) + -90.0'f32
  let pitchTarget = float32(180.0'f64 * arctan2(float64(dy), float64(sqrt(dz * dz + dx * dx))) * invPi)
  let pitchOld = entity.rot.x
  entity.rot.x = -(clampSym(wrapDegrees(pitchTarget - pitchOld), pitchMax) + pitchOld)
  let yawOld = entity.rot.y
  entity.rot.y = clampSym(wrapDegrees(yawTarget - yawOld), yawMax) + yawOld
