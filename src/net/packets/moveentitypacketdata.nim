import api

func fmodf(x, y: float32): float32 {.importc: "fmodf", header: "<math.h>".}

func wrapDegrees(deg: float32): float32 =
  var f = fmodf(deg, 360.0'f32)
  if not (f < 180.0'f32):
    f = f + -360.0'f32
  if f < -180.0'f32:
    f = f + 360.0'f32
  f

proc construct(self: var MoveEntityPacketData, entity: Entity) {.impl: "moveentitypacketdata_construct".} =
  self.runtimeId = entity.getRuntimeID()
  self.pos = entity.getPos()
  self.onGround = entity.onGround
  self.pitch = 0
  self.yHeadRot = 0
  self.yaw = 0
  let rot = entity.getRotation()
  self.pitch = PacketUtil.degreesToByte(wrapDegrees(rot.x))
  self.yaw = PacketUtil.degreesToByte(wrapDegrees(rot.y))
  let head = if entity.hasCategory(EntityCategory(2)): Mob(entity).yHeadRot else: entity.rot.y
  self.yHeadRot = PacketUtil.degreesToByte(wrapDegrees(head))
  self.pos.y = entity.heightOffset + entity.aabb.min.y
  let p = entity.getPos()
  let o = entity.getPosOld()
  var teleported = true
  if 0.0010000000474974513'f32 <= (p.z - o.z) * (p.z - o.z) + (p.x - o.x) * (p.x - o.x) + (p.y - o.y) * (p.y - o.y):
    teleported = entity.hasTeleported()
  self.teleported = teleported

proc setRot(self: var MoveEntityPacketData, rot: Vec2) {.impl: "moveentitypacketdata_setRot".} =
  self.pitch = PacketUtil.degreesToByte(wrapDegrees(rot.x))
  self.yaw = PacketUtil.degreesToByte(wrapDegrees(rot.y))

proc setYHeadRot(self: var MoveEntityPacketData, yHeadRot: float32) {.impl: "moveentitypacketdata_setYHeadRot".} =
  self.yHeadRot = PacketUtil.degreesToByte(wrapDegrees(yHeadRot))

proc distantEnough(self: MoveEntityPacketData, other: MoveEntityPacketData, a1: Vec3, a2: float32): bool {.impl: "moveentitypacketdata_distantEnough".} =
  if self.runtimeId.id == 0 or other.runtimeId.id == 0:
    return true
  let dx = self.pos.x - other.pos.x
  let dy = self.pos.y - other.pos.y
  let dz = self.pos.z - other.pos.z
  let dist = dz * dz + dx * dx + dy * dy
  let dPitch = PacketUtil.byteToDegrees(self.pitch) - PacketUtil.byteToDegrees(other.pitch)
  let dYaw = PacketUtil.byteToDegrees(self.yaw) - PacketUtil.byteToDegrees(other.yaw)
  let dHead = PacketUtil.byteToDegrees(self.yHeadRot) - PacketUtil.byteToDegrees(other.yHeadRot)
  let far = 0.009999999776482582'f32 * a2
  if dist > far * far:
    return true
  if abs(dHead) + abs(dPitch) + abs(dYaw) > 4.0'f32 * a2:
    return true
  let near = a2 * 0.0010000000474974513'f32
  let limit = near * near
  if a1.z * a1.z + a1.x * a1.x + a1.y * a1.y >= limit:
    return false
  dist > limit

proc getRot(self: MoveEntityPacketData): Vec2 {.impl: "moveentitypacketdata_getRot".} =
  Vec2(x: PacketUtil.byteToDegrees(self.pitch), y: PacketUtil.byteToDegrees(self.yaw))

proc getYHeadRot(self: MoveEntityPacketData): float32 {.impl: "moveentitypacketdata_getYHeadRot".} =
  PacketUtil.byteToDegrees(self.yHeadRot)
