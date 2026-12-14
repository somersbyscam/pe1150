import api
import gamemath

proc construct(self: var RideableComponent, entity: Entity) {.impl: "rideablecomponent_construct".} = self.entity = entity

proc initFromDefinition(self: var RideableComponent) {.impl: "rideablecomponent_initFromDefinition".} =
  let desc = self.entity.description.rideable
  var seat = desc.controllingSeat
  if seat < 0 or desc.seatCount <= seat:
    seat = 0
  self.entity.setControllingSeat(seat)

proc getInteraction(self: var RideableComponent, player: Player, interaction: var EntityInteraction): bool {.impl: "rideablecomponent_getInteraction".} =
  let desc = self.entity.description.rideable
  if desc.crouchingSkipInteract and player.isSneaking():
    return false
  if not self.canAddRider(player):
    return false
  let id = player.getUniqueID()
  for rider in self.entity.riderIDs:
    if rider.id == id.id:
      return false
  if interaction.shouldCapture():
    let comp = addr self
    interaction.capture(proc () {.closure, raises: [].} =
      discard player.startRiding(comp.entity))
  interaction.setInteractText(desc.interactText)
  true

proc canAddRider(self: var RideableComponent, rider: Entity): bool {.impl: "rideablecomponent_canAddRider".} =
  if rider.description == nil:
    return false
  if not self.entity.isAlive():
    return false
  let entity = self.entity
  let desc = entity.description.rideable
  if uint32(entity.riders.len) >= uint32(desc.seatCount):
    return false
  if entity.isRider(rider):
    return false
  let family = rider.description.typeFamily
  if family == nil:
    return false
  if desc.familyTypes.len == 0:
    return true
  for name in family.family:
    if name in desc.familyTypes:
      return true
  false

proc positionRider(self: var RideableComponent, rider: Entity) {.impl: "rideablecomponent_positionRider".} =
  let entity = self.entity
  let index = self.getRiderIndex(rider)
  if index < 0:
    return
  let seat = self.getValidSeat(index)
  let scale = entity.entityData.getFloat(0x27)
  var x = seat.position.x
  var y = seat.position.y * scale
  var z = seat.position.z
  let ridingHeight = rider.getRidingHeight()
  let offsetY = y + ridingHeight
  x = x * scale
  z = z * scale
  let px = entity.pos.x
  let pz = entity.pos.z
  let rad = Math.DEGRAD * entity.rot.y
  let finalY = offsetY + entity.aabb.min.y
  let negRad = cast[float32](cast[uint32](rad) xor 0x80000000'u32)
  let c = cos(rad)
  let s = sin(negRad)
  let newPos = Vec3(x: s * z + px + c * x, y: finalY, z: z * c + pz - x * s)
  rider.setPos(newPos)
  rider.setSeatDescription(Vec3(x: x, y: offsetY, z: z), seat)
  if rider.hasCategory(EntityCategory(2)):
    rider.setEnforceRiderRotationLimit(seat.lockRiderRotation)
    var limit: float32
    if not seat.lockRiderRotation:
      cast[Mob](rider).setRiderLockedBodyRot(0.0'f32)
      limit = cast[float32](0x43350000'u32)
    else:
      let lockedRot = seat.rotateRiderBy + entity.rot.y
      cast[Mob](rider).yBodyRot = lockedRot
      cast[Mob](rider).setRiderLockedBodyRot(lockedRot)
      limit = seat.lockRiderRotationDegrees
    cast[Mob](rider).setRiderRotLimit(limit)

proc getRiderIndex(self: RideableComponent, rider: Entity): int32 {.impl: "rideablecomponent_getRiderIndex".} =
  for i in 0 ..< self.entity.riders.len:
    if self.entity.riders[i] == rider:
      return int32(i)
  -1

proc getValidSeat(self: RideableComponent, index: int32): SeatDescription {.impl: "rideablecomponent_getValidSeat".} =
  let entity = self.entity
  let seats = entity.description.rideable.seats
  let count = int32(entity.riders.len)
  var valid = 0'i32
  for seat in seats:
    if (seat.minRiderCount == 0 and seat.maxRiderCount == 0) or (seat.minRiderCount <= count and count <= seat.maxRiderCount):
      if valid == index:
        return seat
      inc valid
  result = SeatDescription()
  result.lockRiderRotationDegrees = cast[float32](0x43350000'u32)
