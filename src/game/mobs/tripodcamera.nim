import gamemath
import api
import game/entity/entitytypes

proc construct(self: TripodCamera, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "tripodcamera_construct".} =
  construct(Mob(self), definitions, identifier)
  self.owner = initTempEPtr[Player]()
  self.unkf4 = 0x39
  self.unk1d8 = true
  self.countdown = 0x5a
  self.activated = false
  self.heightOffset = 1.2999999523162842'f32

proc reloadHardcoded(self: TripodCamera, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "tripodcamera_reloadHardcoded".} =
  if not self.initialized:
    var component: ref TripodCameraComponent
    new(component)
    construct(component[], self)
    self.tripodCameraComponent = component

proc setPlayerOwner(self: TripodCamera, player: Player) {.impl: "tripodcamera_setPlayerOwner".} =
  self.owner.set(player)

proc isPickable(self: TripodCamera): bool {.impl: "tripodcamera_isPickable".} =
  not self.isRemoved()

proc isPushable(self: TripodCamera): bool {.impl: "tripodcamera_isPushable".} =
  false

proc isTargetable(self: TripodCamera): bool {.impl: "tripodcamera_isTargetable".} =
  false

proc breaksFallingBlocks(self: TripodCamera): bool {.impl: "tripodcamera_breaksFallingBlocks".} =
  true

proc interactPreventDefault(self: TripodCamera): bool {.impl: "tripodcamera_interactPreventDefault".} =
  true

proc interactWithPlayer(self: TripodCamera, player: Player): bool {.impl: "tripodcamera_interactWithPlayer".} =
  let was = self.activated
  if not was:
    self.startTakingPicture(player)
    player.getEventing().fireEventCameraUsed(true)
  not was

proc startTakingPicture(self: TripodCamera, player: Player) {.impl: "tripodcamera_startTakingPicture".} =
  self.owner.set(player)
  if not self.getLevel().isClientSide() and not self.activated:
    let packet = CameraPacket(unk4: 2, unk8: 1, cameraId: self.getUniqueID(),
      targetPlayerId: player.getUniqueID())
    self.getLevel().getPacketSender().send(packet)
  self.activated = true

proc normalTick(self: TripodCamera) {.impl: "tripodcamera_normalTick".} =
  Mob_normalTick(self)
  if not self.activated:
    return
  self.countdown = self.countdown -% 1
  let player = self.owner.lock()
  if player == nil:
    self.activated = false
    self.owner.unset()
  else:
    let target = player.getPos()
    let own = self.getPos()
    let head = player.getHeadHeight()
    let dx = own.x - target.x
    let dy = (-head - target.y) + own.y
    var dz = own.z - target.z
    var dist = sqrt(dz * dz + dx * dx + dy * dy)
    var look: Vec3
    if 9.999999747378752e-05'f32 <= dist:
      dist = 1.0'f32 / dist
      dz = dz * dist
      look = Vec3(x: dx * dist, y: dy * dist, z: dz)
    else:
      look = Vec3.ZERO
    let facing = Vec3.rotationFromDirection(look)
    self.yBodyRot = facing.y + -180.0'f32
    let ticks = self.countdown
    if ticks == 8:
      let dir = Vec3.directionFromRotation(self.getRotation())
      let x = self.pos.x
      let y = self.pos.y
      let z = self.pos.z
      let at = player.getPos()
      self.getLevel().playSynchronizedSound(self.getRegion(), LevelSoundEvent(0x69), at, -1, EntityType(1), false, false)
      discard self.getLevel().addParticle(ParticleType(0xe),
        Vec3(x: dir.x * 0.5'f32 + x, y: dir.y * 0.5'f32 + y, z: 0.5'f32 * dir.z + z), Vec3.ZERO, 0)
      discard self.getLevel().addParticle(ParticleType(0xe),
        Vec3(x: dir.x * 0.6000000238418579'f32 + x, y: dir.y * 0.6000000238418579'f32 + y,
             z: 0.6000000238418579'f32 * dir.z + z), Vec3.ZERO, 0)
      return
    if 8 < ticks:
      let dir = Vec3.directionFromRotation(self.getRotation())
      let at = Vec3(x: self.pos.x - dir.x * 0.25'f32, y: self.pos.y - dir.y * 0.25'f32,
                    z: self.pos.z - 0.25'f32 * dir.z)
      discard self.getLevel().addParticle(ParticleType(4), at, Vec3.ZERO, 0)
      return
    if ticks != 0:
      return
    let x = self.pos.x
    let z = self.pos.z
    let y = self.aabb.min.y
    discard self.getLevel().addParticle(ParticleType(9), Vec3(x: x, y: y + 0.10000000149011612'f32, z: z), Vec3.ZERO, 0)
    let upper = 0.20000000298023224'f32 + y
    discard self.getLevel().addParticle(ParticleType(9), Vec3(x: x, y: upper, z: 0.10000000149011612'f32 + z), Vec3.ZERO, 0)
    let side = x + -0.10000000149011612'f32
    discard self.getLevel().addParticle(ParticleType(9), Vec3(x: side, y: y + 0.30000001192092896'f32, z: z), Vec3.ZERO, 0)
    discard self.getLevel().addParticle(ParticleType(9), Vec3(x: side, y: upper, z: z), Vec3.ZERO, 0)
  self.remove()

proc getShadowRadius(self: TripodCamera): float32 {.impl: "tripodcamera_getShadowRadius".} =
  0.5'f32

proc getShadowHeightOffs(self: TripodCamera): float32 {.impl: "tripodcamera_getShadowHeightOffs".} =
  0

proc destruct(self: TripodCamera) {.impl: "tripodcamera_destruct".} =
  self.owner.unset()
  Mob_destruct(self)

proc getEntityTypeId(self: TripodCamera): int32 {.impl: "tripodcamera_getEntityTypeId".} =
  0x13e
