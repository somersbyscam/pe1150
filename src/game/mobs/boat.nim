import gamemath
import api
import game/mobs/gamemobsutil

proc construct(self: var BoatPaddle) {.impl: "boat_construct".} =
  self.lastTick = 0
  self.unk0 = 0
  self.rowingTime = 0
  self.unk8 = 0
  self.force = 0

proc construct(self: Boat, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "boat_constructV2".} =
  construct(Entity(self), definitions, identifier)
  self.customName = ""
  construct(self.interpolator)
  construct(self.paddles[0])
  construct(self.paddles[1])
  self.outOfControlTicks = 0
  self.unkd30 = 0
  self.unkd34 = 0
  self.bobTime = 0
  self.unkf4 = 0x27
  self.categories = self.categories or 0x20100
  self.enableAutoSendPosRot(true)
  self.defineData(0xb, 0'i32)
  self.defineData(0xc, 1'i32)
  self.defineData(0xd, 0'f32)
  self.defineData(0xe, 0'f32)
  self.setData(1, 0x28'i32)
  self.unkce4 = false

proc setHealth(self: Boat, health: int32) {.impl: "boat_setHealth".} =
  self.setData(1, health)

proc reloadHardcoded(self: Boat, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "boat_reloadHardcoded".} =
  if not self.initialized:
    self.unk1d8 = true
    self.heightOffset = 0.375'f32
    self.unkf4 = 0x27
    self.inheritRotationWhenRiding = true

proc reloadHardcodedClient(self: Boat, initMethod: EntityInitializationMethod, params: VariantParameterList) {.impl: "boat_reloadHardcodedClient".} =
  self.unk1d8 = true
  self.heightOffset = 0.375'f32
  self.unkf4 = 0x27
  self.inheritRotationWhenRiding = true

proc hurtImpl(self: Boat, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "boat_hurtImpl".} =
  if self.getLevel().isClientSide():
    return true
  if self.isRemoved():
    return true
  let attacker = source.getEntity()
  if attacker != nil and self.isRider(attacker):
    return true
  self.setData(0xc, 0'i32 -% self.entityData.getInt(0xc))
  self.setData(0xb, 10'i32)
  self.markHurt()
  self.setData(1, self.entityData.getInt(1) -% damage)
  let creative = attacker != nil and attacker.hasCategory(EntityCategory(1)) and
    Player(attacker).abilities.getBool(Abilities.INSTABUILD)
  if not creative:
    if self.entityData.getInt(1) > 0:
      return true
  self.removeAllRiders(true, false)
  for i in 0 ..< 4:
    var x = self.pos.x
    x = self.getLevel().getRandom().nextFloat() * 0.30000001192092896'f32 + -0.15000000596046448'f32 + x
    var y = self.pos.y
    y = self.getLevel().getRandom().nextFloat() * 0.10000000149011612'f32 + y
    var z = self.pos.z + -0.15000000596046448'f32
    z = self.getLevel().getRandom().nextFloat() * 0.30000001192092896'f32 + z
    discard self.getLevel().addParticle(ParticleType(4), Vec3(x: x, y: y, z: z), Vec3(x: 0, y: 0, z: 0), 0)
  if creative:
    self.remove()
  else:
    self.destroy(nil)
  true

proc setHurtDir(self: Boat, dir: int32) {.impl: "boat_setHurtDir".} =
  self.setData(0xc, dir)

proc getHurtDir(self: Boat): int32 {.impl: "boat_getHurtDir".} =
  self.entityData.getInt(0xc)

proc setHurtTime(self: Boat, time: int32) {.impl: "boat_setHurtTime".} =
  self.setData(0xb, time)

proc getHealth(self: Boat): int32 {.impl: "boat_getHealth".} =
  self.entityData.getInt(1)

proc destroy(self: Boat, attacker: Entity) {.impl: "boat_destroy".} =
  self.remove()
  if self.getLevel().getGameRules().getBool(GameRules.DO_ENTITY_DROPS):
    let item = Item.mBoat
    let aux = self.getVariant() and 0xff
    discard self.spawnAtLocation(initItemInstance(item, 1, aux), 0.0'f32)

proc getWoodID(self: Boat): uint8 {.impl: "boat_getWoodID".} =
  uint8(self.getVariant())

proc isPickable(self: Boat): bool {.impl: "boat_isPickable".} =
  not self.isRemoved()

proc remove(self: Boat) {.impl: "boat_remove".} =
  Entity_remove(self)

proc normalTick(self: Boat) {.impl: "boat_normalTick".} =
  if self.entityData.getInt(0xb) > 0:
    self.setData(0xb, self.entityData.getInt(0xb) - 1)
  if -16.0'f32 > self.pos.y:
    self.outOfWorld()
  self.paddles[0].unk8 = self.getRowingTime(Side(0))
  self.paddles[1].unk8 = self.getRowingTime(Side(1))
  Entity_normalTick(self)
  if not self.isControlledByLocalInstance():
    self.interpolator.tick(self)
  self.float()
  self.control()
  if self.getLevel().isClientSide() and self.isControlledByLocalInstance():
    self.sendMotionToServer(false)
  let localPlayer = self.getLevel().getPrimaryLocalPlayer()
  let client = self.getLevel().isClientSide()
  if localPlayer != nil and client:
    if localPlayer.getUniqueID().id == self.getControllingPlayer().id:
      self.getLevel().getPacketSender().send(AnimatePacket(unk4: 2, unk8: 1,
        runtimeId: localPlayer.getRuntimeID(), action: 0x80, data: self.paddles[1].rowingTime))
      self.getLevel().getPacketSender().send(AnimatePacket(unk4: 2, unk8: 1,
        runtimeId: localPlayer.getRuntimeID(), action: 0x81, data: self.paddles[0].rowingTime))
  if self.isControlledByLocalInstance():
    self.move(self.velocity)
  self.checkInsideBlocks(0.0010000000474974513'f32)
  let near = self.getRegion().getEntities(self,
    self.aabb.grow(Vec3(x: 0.20000000298023224'f32, y: 0.0'f32, z: 0.20000000298023224'f32)))[]
  for other in near:
    if other.isPushable():

      if self.isRider(other):
        other.push(self, false)
  for rider in self.riders:
    rider.setPreviousPosRot(rider.pos, rider.rot)
    self.positionRider(rider, 0.0'f32)

proc getHurtTime(self: Boat): int32 {.impl: "boat_getHurtTime".} =
  self.entityData.getInt(0xb)

proc getRowingTime(self: Boat, side: Side): float32 {.impl: "boat_getRowingTime".} =
  if not self.getLevelConst().isClientSide() or not self.isControlledByLocalInstance():
    return self.entityData.getFloat(uint16(0xe - int(ord(side) == 0)))
  self.paddles[ord(side)].rowingTime

proc getPaddle(self: Boat, side: Side): var BoatPaddle {.impl: "boat_getPaddle".} =
  self.paddles[ord(side)]

proc float(self: Boat) {.impl: "boat_float".} =
  let speed = sqrt(self.velocity.z * self.velocity.z + self.velocity.x * self.velocity.x)
  var rate: float32
  if self.getLevel().getRandom().genrand_int32() mod 30 == 0:
    rate = speed * 300.0'f32 + 10.0'f32
  else:
    rate = speed * 30.0'f32 + 1.0'f32
  self.bobTime = float64(rate * 0.05000000074505806'f32) + self.bobTime
  let region = self.getRegion()
  let at = initBlockPos(self.pos)
  let here = region.getMaterial(at)
  let above = region.getMaterial(BlockPos(x: at.x, y: at.y + 1, z: at.z))
  var lift = 0.0'f32
  var bob = 0.0'f32
  if here.isType(MaterialType(5)) and above != Material.getMaterial(MaterialType(5)):
    lift = ((1.0'f32 - self.pos.y) + float32(at.y)) * 0.8999999761581421'f32 + 0.10000000149011612'f32
    bob = (1.0'f32 + float32(sin(self.bobTime))) * 0.03500000014901161'f32
    self.unkd34 = 0.8999999761581421'f32
    self.outOfControlTicks = 0
  elif here.isType(MaterialType(5)) and above.isType(MaterialType(5)):
    self.unkd34 = 0.8999999761581421'f32
    inc self.outOfControlTicks
    lift = 1.0'f32
  elif here.isType(MaterialType(0)):
    let below = region.getMaterial(BlockPos(x: at.x, y: at.y -% 1, z: at.z))
    self.unkd34 = 1.0'f32
    if self.onGround:
      self.unkd34 = 0.3499999940395355'f32
    elif below.isType(MaterialType(5)):
      self.unkd34 = 0.8999999761581421'f32
  let vy = self.velocity.y + -0.03999999910593033'f32
  self.velocity.y = vy
  let friction = self.unkd34
  self.velocity.x = self.velocity.x * friction
  self.velocity.y = 0.9800000190734863'f32 * vy
  self.velocity.z = self.velocity.z * friction
  self.unkd30 = friction * self.unkd30
  if zfNe(lift, 0.0'f32):
    let rise = ((lift + -0.10000000149011612'f32) - bob) * 0.15000000596046448'f32
    let cap = vy * 0.6859999895095825'f32 + 0.05000000074505806'f32
    self.velocity.y = if not (rise >= cap): rise else: cap

proc control(self: Boat) {.impl: "boat_control".} =
  if self.outOfControlTicks > 0x18:
    if self.isRide():
      self.removeAllRiders(false, false)
    return
  let ax = Vec3.UNIT_X.x * 3.0'f32
  let ay = Vec3.UNIT_X.y * 3.0'f32
  let az = 3.0'f32 * Vec3.UNIT_X.z
  var tx, ty, tz, fx, fy, fz: float32
  if self.isRide():
    let left = self.paddles[0].force * 0.013749999925494194'f32
    if zfNe(left, 0.0'f32):
      if 1.0'f32 > self.unkd34:
        fx = Vec3.UNIT_Z.x * left
        fy = Vec3.UNIT_Z.y * left
        fz = Vec3.UNIT_Z.z * left
        tx = fy * az - fz * ay
        ty = fz * ax - fx * az
        tz = fx * ay - fy * ax
      self.addPaddleTime(Side(0), left)
    let right = self.paddles[1].force * 0.013749999925494194'f32
    if zfNe(right, 0.0'f32):
      if 1.0'f32 > self.unkd34:
        let gy = Vec3.UNIT_Z.y * right
        let gz = Vec3.UNIT_Z.z * right
        fy = fy + gy
        fz = fz + gz
        let gx = Vec3.UNIT_Z.x * right
        fx = fx + gx
        tx = (tx - gy * az) + gz * ay
        ty = (az * gx + ty) - gz * ax
        tz = (tz - gx * ay) + gy * ax
      self.addPaddleTime(Side(1), right)
  else:
    self.setRowingTime(Side(0), self.getRowingTime(Side(0)))
    self.setRowingTime(Side(1), self.getRowingTime(Side(1)))
  let region = self.getRegion()
  let at = initBlockPos(self.pos)
  let here = region.getMaterial(at)
  let above = region.getMaterial(BlockPos(x: at.x, y: at.y + 1, z: at.z))
  if here.isType(MaterialType(5)) and above != Material.getMaterial(MaterialType(5)):
    self.unkd34 = 0.8999999761581421'f32
  elif here.isType(MaterialType(5)) and above.isType(MaterialType(5)):
    self.unkd34 = 0.8999999761581421'f32
  elif here.isType(MaterialType(0)):
    let below = region.getMaterial(BlockPos(x: at.x, y: at.y -% 1, z: at.z))
    self.unkd34 = 1.0'f32
    if self.onGround:
      self.unkd34 = region.getBlock(BlockPos(x: at.x, y: at.y -% 1, z: at.z)).getFriction()
    elif below.isType(MaterialType(5)):
      self.unkd34 = 0.8999999761581421'f32
  let vx = self.velocity.x
  let vz = self.velocity.z
  if not (vz * vz + vx * vx >= 0.010000000707805157'f32) and (zfNe(tx, 0.0'f32) or zfNe(ty, 0.0'f32) or zfNe(tz, 0.0'f32)):
    let scale = self.unkd34
    fx = fx * scale
    fy = fy * scale
    fz = fz * scale
    ty = ty * 1.600000023841858'f32
  let friction = self.unkd34
  let spin = (ty * 10.0'f32 + self.unkd30) * friction
  self.unkd30 = spin
  let yaw = spin + self.rot.y
  self.rot.y = yaw
  let heading = (90.0'f32 - yaw) * Math.DEGRAD
  let c = cos(heading)
  let s = sin(heading)
  let pushX = (s * fz + c * fx) + vx
  let pushZ = c * fz - s * fx
  self.velocity.y = fy + self.velocity.y
  self.velocity.x = pushX * friction
  self.velocity.z = (vz + pushZ) * friction

proc push(self: Boat, other: Entity, a1: bool) {.impl: "boat_push".} =
  if self.getLevel().isClientSide():
    return
  if self.isRider(other):
    return
  if other.canBePulledIntoVehicle():
    if not other.isRiding():
      discard other.startRiding(self)
  let dx = other.pos.x - self.pos.x
  let dz = other.pos.z - self.pos.z
  let distSqr = dz * dz + dx * dx
  if 9.999999747378752e-05'f32 <= distSqr:
    let inv = 1.0'f32 / sqrt(distSqr)
    let limit = minss(inv, 1.0'f32)
    let k = limit * 0.10000000149011612'f32 * (1.0'f32 - self.unk144)
    let px = dx * inv * k
    let pz = k * (dz * inv)
    Entity_push(self, Vec3(x: px * -0.5'f32, y: 0.0'f32, z: -0.5'f32 * pz))
    if not a1:
      other.push(Vec3(x: px * 0.125'f32, y: 0.0'f32, z: pz * 0.125'f32))

proc getPaddleConst(self: Boat, side: Side): BoatPaddle {.impl: "boat_getPaddleConst".} =
  self.paddles[ord(side)]

proc getRowingTime(self: Boat, side: Side, a: float32): float32 {.impl: "boat_getRowingTimeV2".} =
  var time: float32
  if self.getLevelConst().isClientSide() and self.isControlledByLocalInstance():
    time = self.paddles[ord(side)].rowingTime
  else:
    time = self.entityData.getFloat(uint16(0xe - int(ord(side) == 0)))
  (time - self.paddles[ord(side)].unk8) * a + self.paddles[ord(side)].unk8

proc setRowingTime(self: Boat, side: Side, time: float32) {.impl: "boat_setRowingTime".} =
  if self.getLevel().isClientSide() and self.isControlledByLocalInstance():
    self.paddles[ord(side)].rowingTime = time
    return
  self.setData(uint16(0xe - int(ord(side) == 0)), time)

proc setPaddleForce(self: Boat, side: Side, force: float32): bool {.impl: "boat_setPaddleForce".} =
  let tick = cast[int32](uint32(self.getLevel().getCurrentTick().t and 0xffffffff'u64))
  if zfEq(force, 0.0'f32) or tick -% self.paddles[ord(side)].lastTick < 10:
    var f = abs(3.0'f32 * force) + -0.10000000149011612'f32
    f = maxss(f, 0.0'f32)
    if force < 0.0'f32:
      f = -f
    self.paddles[ord(side)].force = f
    return 0.0'f32 < f
  self.paddles[ord(side)].force = force * 3.0'f32
  self.paddles[ord(side)].lastTick = tick
  true

proc setPaddleState(self: Boat, side: Side, pressed: bool): bool {.impl: "boat_setPaddleState".} =
  let lastTick = self.paddles[ord(side)].lastTick
  let tick = cast[int32](uint32(self.getLevel().getCurrentTick().t and 0xffffffff'u64))
  if not pressed:
    var stamp: int32
    if lastTick < 0:
      stamp = self.paddles[ord(side)].unk0
    else:
      stamp = self.paddles[ord(side)].lastTick
      self.paddles[ord(side)].unk0 = stamp
      self.paddles[ord(side)].lastTick = -1
    let force = self.paddles[ord(side)].force
    self.paddles[ord(side)].force = if 0.009999999776482582'f32 < force: 0.5'f32 * force else: 0.0'f32
    return tick -% 10 < stamp
  if lastTick > -1:
    if tick -% self.paddles[ord(side)].lastTick < 10:
      self.paddles[ord(side)].force = 3.0'f32
      return true
    var f = 2.5'f32
    if 2.5'f32 <= self.paddles[ord(side)].force + -0.05000000074505806'f32:
      f = self.paddles[ord(side)].force + -0.05000000074505806'f32
    self.paddles[ord(side)].force = f
    return true
  if tick -% self.paddles[ord(side)].unk0 < 10:
    var f = 2.5'f32
    if 2.5'f32 <= self.paddles[ord(side)].force + -0.05000000074505806'f32:
      f = self.paddles[ord(side)].force + -0.05000000074505806'f32
    self.paddles[ord(side)].force = f
  else:
    self.paddles[ord(side)].force = 3.0'f32
  if not self.getLevel().isClientSide() or not self.isControlledByLocalInstance():
    self.setData(uint16(0xe - int(ord(side) == 0)), 0'f32)
  else:
    self.paddles[ord(side)].rowingTime = 0
  self.paddles[ord(side)].lastTick = tick
  true

proc computePaddleForcesBasedOnGaze(self: Boat, gaze: var Vec3, left: var float32, right: var float32, a3: float32, a4: float32) {.impl: "boat_computePaddleForcesBasedOnGaze".} =
  if abs(gaze.y) > 0.9900000095367432'f32:
    right = 0.0'f32
    left = 0.0'f32
    return
  var gx = gaze.x
  var gz = gaze.z
  let length = sqrt(gz * gz + gx * gx)
  if length >= 9.999999747378752e-05'f32:
    let inv = 1.0'f32 / length
    gx = gx * inv
    gz = gz * inv
  else:
    gx = Vec3.ZERO.x
    gz = Vec3.ZERO.z
  let heading = (a4 * 90.0'f32 + self.rot.y) * Math.DEGRAD
  let c = cos(heading)
  let s = sin(heading)
  let side = c * gz - s * gx
  let along = s * gz + c * gx
  let lower = if along > -1.0'f32: along else: -1.0'f32
  let angle = arccos(if 1.0'f32 < along: 1.0'f32 else: lower) * Math.RADDEG
  var value: float32
  if a3 > 0.0'f32:
    if side >= 0.0'f32:
      left = a3
      var k = 0.4000000059604645'f32
      if not (angle >= 20.0'f32):
        k = sqrt(angle * -0.05000000074505806'f32 + 1.0'f32) * 0.6000000238418579'f32 + 0.4000000059604645'f32
      right = k * a3
      value = left
    else:
      right = a3
      if angle >= 20.0'f32:
        value = 0.4000000059604645'f32 * a3
      else:
        value = (sqrt(angle * -0.05000000074505806'f32 + 1.0'f32) * 0.6000000238418579'f32 + 0.4000000059604645'f32) * a3
      left = value
  else:
    let turn = if angle < 20.0'f32: (angle * angle) * 0.0010000000474974513'f32 else: 0.4000000059604645'f32
    if side >= 0.0'f32:
      right = -turn
      value = turn
    else:
      right = turn
      value = -turn
    left = value
  left = if 0.8500000238418579'f32 < value: 1.0'f32 else: value * 1.1764705181121826'f32
  let other = right
  right = if 0.8500000238418579'f32 < other: 1.0'f32 else: 1.1764705181121826'f32 * other

proc computePaddleForce(self: Boat, inner: var float32, outer: var float32, force: float32, angle: float32) {.impl: "boat_computePaddleForce".} =
  inner = force
  var f: float32
  if not (20.0'f32 > angle):
    f = 0.4000000059604645'f32
  else:
    f = sqrt(angle * -0.05000000074505806'f32 + 1.0'f32) * 0.6000000238418579'f32 + 0.4000000059604645'f32
  outer = f * force

proc canExitBoat(self: Boat): bool {.impl: "boat_canExitBoat".} =
  not ((self.pos.x - self.posOld.x) * (self.pos.x - self.posOld.x) +
    (self.pos.z - self.posOld.z) * (self.pos.z - self.posOld.z) > 0.010000000707805157'f32)

proc getExitText(self: Boat, a0: bool): string {.impl: "boat_getExitText".} =
  if not a0:
    return I18n.get("action.interact.exit.boat")
  let dz = self.pos.z - self.posOld.z
  let dx = self.pos.x - self.posOld.x
  if not (dx * dx + dz * dz > 0.010000000707805157'f32):
    return I18n.get("action.interact.exit.boat")
  ""

proc canAddRider(self: Boat, rider: Entity): bool {.impl: "boat_canAddRider".} =
  if EntityClassTree.isInstanceOf(rider, EntityType(0x2300)):
    return false
  if self.riders.len < 2:
    return not self.isRider(rider)
  false

proc addRider(self: Boat, rider: Entity) {.impl: "boat_addRider".} =
  Entity_addRider(self, rider)
  rider.rotPrev.y = -90.0'f32
  rider.rot.y = -90.0'f32

proc getControllingPlayer(self: Boat): EntityUniqueID {.impl: "boat_getControllingPlayer".} =
  if self.isRide():
    return self.riders[0].getUniqueID()
  EntityUniqueID(id: -1)

proc paddleForce(self: Boat, side: Side): float32 {.impl: "boat_paddleForce".} =
  self.paddles[ord(side)].force * 0.01375'f32

proc addPaddleTime(self: Boat, side: Side, time: float32) {.impl: "boat_addPaddleTime".} =
  var f: float32
  if not self.getLevelConst().isClientSide() or not self.isControlledByLocalInstance():
    f = self.entityData.getFloat(uint16(0xe - int(ord(side) == 0)))
  else:
    f = self.paddles[ord(side)].rowingTime
  f = f + time
  if 1000.0'f32 < f:
    f = -1000.0'f32 + f
  if self.getLevel().isClientSide() and self.isControlledByLocalInstance():
    self.paddles[ord(side)].rowingTime = f
    return
  self.setData(uint16(0xe - int(ord(side) == 0)), f)

proc isInAir(self: Boat): bool {.impl: "boat_isInAir".} =
  not (1'f32 > self.unkd34)

proc destruct(self: Boat) {.impl: "boat_destruct".} =
  Entity_destruct(self)

proc getShadowHeightOffs(self: Boat): float32 {.impl: "boat_getShadowHeightOffs".} =
  0

proc getShadowRadius(self: Boat): float32 {.impl: "boat_getShadowRadius".} =
  1

proc isPushable(self: Boat): bool {.impl: "boat_isPushable".} =
  true

proc getEntityTypeId(self: Boat): int32 {.impl: "boat_getEntityTypeId".} =
  0x5a
