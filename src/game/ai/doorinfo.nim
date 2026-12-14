import api
import aitypes
import gamemath

proc construct(self: DoorInfo, pos: BlockPos, dx: int32, dz: int32, timeStamp: int32) {.impl: "doorinfo_construct".} =
  self.bookingCount = 0
  self.village = nil
  self.pos = pos
  self.insideDx = dx
  self.insideDz = dz
  self.inside = BlockPos(x: dx, y: 0, z: dz)
  self.timeStamp = timeStamp

proc destruct(self: DoorInfo) {.impl: "doorinfo_destruct".} =
  discard

proc distSqrF(self: DoorInfo, pos: BlockPos): float32 {.inline, raises: [].} =
  let dz = float32(self.pos.z - pos.z)
  let dx = float32(self.pos.x - pos.x)
  let dy = float32(self.pos.y - pos.y)
  dz * dz + dx * dx + dy * dy

proc distSqrF(self: DoorInfo, pos: Vec3): float32 {.inline, raises: [].} =
  let dx = float32(self.pos.x -% ifloor(pos.x))
  let dy = float32(self.pos.y -% ifloor(pos.y))
  let dz = float32(self.pos.z -% ifloor(pos.z))
  dz * dz + dx * dx + dy * dy

proc distanceTo(self: DoorInfo, pos: BlockPos): int32 {.impl: "doorinfo_distanceTo".} =
  ftoi(sqrt(float32(ftoi(distSqrF(self, pos)))))

proc distanceToSqr(self: DoorInfo, pos: BlockPos): int32 {.impl: "doorinfo_distanceToSqr".} =
  ftoi(distSqrF(self, pos))

proc distanceTo(self: DoorInfo, pos: Vec3): int32 {.impl: "doorinfo_distanceToV2".} =
  ftoi(sqrt(float32(ftoi(distSqrF(self, pos)))))

proc distanceToSqr(self: DoorInfo, pos: Vec3): int32 {.impl: "doorinfo_distanceToSqrV2".} =
  ftoi(distSqrF(self, pos))

proc distanceToInsideSqr(self: DoorInfo, pos: BlockPos): int32 {.impl: "doorinfo_distanceToInsideSqr".} =
  let dx = float32((self.inside.x + self.pos.x) - pos.x)
  let dy = float32((self.inside.y + self.pos.y) - pos.y)
  let dz = float32((self.inside.z + self.pos.z) - pos.z)
  ftoi(dz * dz + dx * dx + dy * dy)

proc distanceToInsideSqr(self: DoorInfo, pos: Vec3): int32 {.impl: "doorinfo_distanceToInsideSqrV2".} =
  let dx = float32((self.pos.x -% ifloor(pos.x)) +% self.inside.x)
  let dy = float32((self.pos.y -% ifloor(pos.y)) +% self.inside.y)
  let dz = float32((self.pos.z -% ifloor(pos.z)) +% self.inside.z)
  ftoi(dz * dz + dx * dx + dy * dy)

proc getIndoorX(self: DoorInfo): int32 {.impl: "doorinfo_getIndoorX".} =
  self.insideDx + self.pos.x

proc getIndoorY(self: DoorInfo): int32 {.impl: "doorinfo_getIndoorY".} =
  self.pos.y

proc getIndoorZ(self: DoorInfo): int32 {.impl: "doorinfo_getIndoorZ".} =
  self.insideDz + self.pos.z

proc getIndoor(self: DoorInfo): BlockPos {.impl: "doorinfo_getIndoor".} =
  BlockPos(x: self.inside.x + self.pos.x, y: self.inside.y + self.pos.y, z: self.inside.z + self.pos.z)

proc isInsideSide(self: DoorInfo, x: int32, z: int32): bool {.impl: "doorinfo_isInsideSide".} =
  -1 < (z - self.pos.z) * self.insideDz + (x - self.pos.x) * self.insideDx

proc resetBookingCount(self: DoorInfo) {.impl: "doorinfo_resetBookingCount".} =
  self.bookingCount = 0

proc incBookingCount(self: DoorInfo) {.impl: "doorinfo_incBookingCount".} =
  inc self.bookingCount

proc getBookingsCount(self: DoorInfo): int32 {.impl: "doorinfo_getBookingsCount".} =
  self.bookingCount

proc getPosition(self: DoorInfo): BlockPos {.impl: "doorinfo_getPosition".} =
  self.pos

proc getPositionConst(self: DoorInfo): Vec3 {.impl: "doorinfo_getPositionConst".} =
  Vec3(x: float32(self.pos.x), y: float32(self.pos.y), z: float32(self.pos.z))

proc setPosition(self: DoorInfo, pos: BlockPos) {.impl: "doorinfo_setPosition".} =
  self.pos = pos

proc getInsideDx(self: DoorInfo): int32 {.impl: "doorinfo_getInsideDx".} =
  self.insideDx

proc setInsideDx(self: DoorInfo, dx: int32) {.impl: "doorinfo_setInsideDx".} =
  self.insideDx = dx

proc getInsideDz(self: DoorInfo): int32 {.impl: "doorinfo_getInsideDz".} =
  self.insideDz

proc setInsideDz(self: DoorInfo, dz: int32) {.impl: "doorinfo_setInsideDz".} =
  self.insideDz = dz

proc getInside(self: DoorInfo): BlockPos {.impl: "doorinfo_getInside".} =
  self.inside

proc setInside(self: DoorInfo, inside: BlockPos) {.impl: "doorinfo_setInside".} =
  self.inside = inside

proc getTimeStamp(self: DoorInfo): int32 {.impl: "doorinfo_getTimeStamp".} =
  self.timeStamp

proc setTimeStamp(self: DoorInfo, timeStamp: int32) {.impl: "doorinfo_setTimeStamp".} =
  self.timeStamp = timeStamp

proc getVillage(self: DoorInfo): Village {.impl: "doorinfo_getVillage".} =
  self.village

proc setVillage(self: DoorInfo, village: Village) {.impl: "doorinfo_setVillage".} =
  self.village = village
