import gamemath
import api

proc construct(self: Agent, definitions: EntityDefinitionGroup, identifier: EntityDefinitionIdentifier) {.impl: "agent_construct".} =
  construct(Mob(self), definitions, identifier)
  self.moveDirection = Vec3.ZERO
  self.swingAnimationTick = 0
  self.swingAnimationDuration = 6
  self.selectedSlot = 0
  self.carriedItem = initItemInstance()
  self.createEventFired = false
  self.hovering = false
  construct(self.renderData)
  var look: AgentLookControl
  new(look)
  construct(look, self)
  self.lookControl = look
  var body: AgentBodyControl
  new(body)
  construct(body, Mob(self))
  self.bodyControl = body
  self.unkf4 = 0x40
  self.setAutonomous(true)
  self.unke78 = 8.0'f32
  self.setStatusFlag(EntityFlags(0x27), true)

proc setIdling(self: Agent, idling: bool) {.impl: "agent_setIdling".} =
  self.setStatusFlag(EntityFlags(0x27), idling)

proc getEntityTypeId(self: Agent): int32 {.impl: "agent_getEntityTypeId".} =
  0x138

proc canShowNameTag(self: Agent): bool {.impl: "agent_canShowNameTag".} =
  true

proc getFormattedNameTag(self: Agent): string {.impl: "agent_getFormattedNameTag".} =
  let name = self.getNameTag()
  if name.len == 0:
    return Util.EMPTY_STRING
  var prefix = ""
  let owner = self.getPlayerOwner()
  if owner != nil:
    prefix = ColorFormat.ColorCodeFromColor(self.getLevelConst().getPlayerColor(owner))
  prefix & name

proc isPushable(self: Agent): bool {.impl: "agent_isPushable".} =
  false

proc isPushableByPiston(self: Agent): bool {.impl: "agent_isPushableByPiston".} =
  true

proc canBePulledIntoVehicle(self: Agent): bool {.impl: "agent_canBePulledIntoVehicle".} =
  false

proc knockback(self: Agent, source: Entity, damage: int32, dx: float32, dz: float32, power: float32) {.impl: "agent_knockback".} =
  discard

proc push(self: Agent, delta: Vec3) {.impl: "agent_push".} =
  discard

proc getSelectedSlot(self: Agent): int32 {.impl: "agent_getSelectedSlot".} =
  self.selectedSlot

proc setSelectedSlot(self: Agent, slot: int32) {.impl: "agent_setSelectedSlot".} =
  self.selectedSlot = slot

proc getItemFromSlot(self: Agent, slot: int32): ItemInstance {.impl: "agent_getItemFromSlot".} =
  self.getContainerComponent().container.getItem(slot)

proc getContainerComponent(self: Agent): ContainerComponent {.impl: "agent_getContainerComponent".} =
  Entity(self).getContainerComponent()

proc isValidSlotNum(self: Agent, slot: int32): bool {.impl: "agent_isValidSlotNum".} =
  let component = Entity(self).getContainerComponent()
  if slot < 0 or component.container.getContainerSize() <= slot:
    return false
  true

proc tryFireCreateEvent(self: Agent, player: Player) {.impl: "agent_tryFireCreateEvent".} =
  if not self.createEventFired:
    player.sendEventPacket(newEventPacket(player, EventPacketData(eventType: 9, usePlayerId: 1)))
    self.createEventFired = true

proc setMoveDirection(self: Agent, direction: Vec3) {.impl: "agent_setMoveDirection".} =
  self.moveDirection = direction

proc travel(self: Agent, strafe: float32, forward: float32) {.impl: "agent_travel".} =
  let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  let sq = speed * speed
  let vx = self.moveDirection.x * sq
  let vy = self.moveDirection.y * sq
  let vz = self.moveDirection.z * sq
  self.velocity = Vec3(x: vx, y: vy, z: vz)
  var a = Vec3(x: 0, y: vy, z: 0)
  var b = Vec3(x: vx, y: 0, z: 0)
  var c = Vec3(x: 0, y: 0, z: vz)
  var box = self.aabb
  let shapes = self.getRegion().fetchCollisionShapes(self.getRegion(), self.aabb.expanded(self.velocity), nil, true, self)
  for shape in shapes[]:
    a = shape.clipCollide(box, a, true, nil)
  box.move(a)
  for shape in shapes[]:
    b = shape.clipCollide(box, b, true, nil)
  box.move(b)
  for shape in shapes[]:
    c = shape.clipCollide(box, c, true, nil)
  box.move(c)
  if shapes[].len != 0:
    var x = (b.x + a.x) + c.x
    var y = (b.y + a.y) + c.y
    var z = (b.z + a.z) + c.z
    let length = sqrt((z * z + x * x) + y * y)
    if 9.999999747378752e-05'f32 <= length:
      let inv = 1.0'f32 / length
      x = x * inv
      y = y * inv
      z = z * inv
    else:
      x = Vec3.ZERO.x
      y = Vec3.ZERO.y
      z = Vec3.ZERO.z
    self.velocity = Vec3(x: x * sq, y: y * sq, z: z * sq)
  self.move(self.velocity)
  let below = self.aabb.expanded(Vec3(x: 0, y: cast[float32](0xbdcccccd'u32), z: 0))
  let ground = self.region.fetchCollisionShapes(self.getRegion(), below, nil, true, self)
  self.hovering = ground[].len == 0

proc aiStep(self: Agent) {.impl: "agent_aiStep".} =
  Mob_aiStep(self)
  if 0 < self.swingAnimationTick:
    self.swingAnimationTick = self.swingAnimationTick - 1

proc hurtImpl(self: Agent, source: EntityDamageSource, damage: int32, knock: bool, ignite: bool): bool {.impl: "agent_hurtImpl".} =
  result = Mob_hurtImpl(self, source, damage, knock, ignite)
  self.getLevel().broadcastEntityEvent(self, EntityEvent(2), 0)

proc getSwingAnimationTick(self: Agent): int32 {.impl: "agent_getSwingAnimationTick".} =
  self.swingAnimationTick

proc getSwingAnimationDuration(self: Agent): int32 {.impl: "agent_getSwingAnimationDuration".} =
  let duration = self.swingAnimationDuration
  let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED)
  let base = speed.getDefaultValue(2)
  var scalar = 1.0'f32
  if zfNe(base, 0.0'f32):
    scalar = speed.getCurrentValue() / base
  ftoi(float32(duration) / scalar)

proc getMoveSpeedScalar(self: Agent): float32 {.impl: "agent_getMoveSpeedScalar".} =
  let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED)
  let base = speed.getDefaultValue(2)
  if zfEq(base, 0.0'f32):
    return 1.0'f32
  speed.getCurrentValue() / base

proc swingArm(self: Agent) {.impl: "agent_swingArm".} =
  self.getLevel().broadcastEntityEvent(self, EntityEvent(0x24), 0)

proc swingAnimationCompleted(self: Agent): bool {.impl: "agent_swingAnimationCompleted".} =
  self.swingAnimationTick == 0

proc teleportTo(self: Agent, pos: Vec3, a1: int32, a2: int32) {.impl: "agent_teleportTo".} =
  let x = floor(pos.x)
  let y = floor(pos.y)
  let z = floor(pos.z)
  Entity_teleportTo(self, Vec3(x: x + 0.5'f32, y: y, z: 0.5'f32 + z), a1, a2)
  let yaw = self.rot.y
  var bias = 0.0'f32
  if yaw != 0.0'f32:
    bias = if yaw < 0.0'f32: -0.5'f32 else: 0.5'f32
  self.rot.y = float32((ftoi(bias + 0.011111111380159855'f32 * yaw) mod 4) * 0x5a)
  self.rot.x = 0

proc setCarriedItem(self: Agent, item: ItemInstance) {.impl: "agent_setCarriedItem".} =
  if self.carriedItem.isNull() and item.isNull():
    return
  if self.carriedItem.matchesItem(item):
    return
  discard self.carriedItem.assign(item)
  if not self.getLevel().isClientSide():
    let packet = MobEquipmentPacket(unk4: 2, unk8: 1, runtimeId: self.getRuntimeID(),
      item: initItemInstance(self.carriedItem))
    self.getLevel().getPacketSender().send(packet)

proc getCarriedItem(self: Agent): ptr ItemInstance {.impl: "agent_getCarriedItem".} =
  addr self.carriedItem

proc startCommandMode(self: Agent) {.impl: "agent_startCommandMode".} =
  self.setStatusFlag(EntityFlags(0x27), false)
  let s = Math.mSin[ftoi(Math.mSinScale * self.yBodyRot) and 0xffff]
  let c = Math.mSin[ftoi(Math.mSinScale * self.yBodyRot + 16384.0'f32) and 0xffff]
  let at = self.getAttachPos(EntityLocation(3))
  let target = Vec3(x: at.x - s, y: at.y, z: c + at.z)
  let control = self.getLookControl()
  control.setLookAt(target, 10.0'f32, self.getMaxHeadXRot())

proc stopCommandMode(self: Agent) {.impl: "agent_stopCommandMode".} =
  self.setStatusFlag(EntityFlags(0x27), true)
  self.setCarriedItem(initItemInstance())

proc handleEntityEvent(self: Agent, event: EntityEvent, data: int32) {.impl: "agent_handleEntityEvent".} =
  if int32(event) == 2:
    self.walkAnimSpeed = 1.5'f32
  elif int32(event) == 0x24:
    let duration = self.swingAnimationDuration
    let speed = self.getAttribute(SharedAttributes.MOVEMENT_SPEED)
    let base = speed.getDefaultValue(2)
    var scalar = 1.0'f32
    if zfNe(base, 0.0'f32):
      scalar = speed.getCurrentValue() / base
    self.swingAnimationTick = ftoi(float32(duration) / scalar)

proc isWorldBuilder(self: Agent): bool {.impl: "agent_isWorldBuilder".} =
  let owner = self.getPlayerOwner()
  if owner == nil:
    return Entity_isWorldBuilder(self)
  owner.isWorldBuilder()

proc isAdventure(self: Agent): bool {.impl: "agent_isAdventure".} =
  let owner = self.getPlayerOwner()
  if owner == nil:
    return Entity_isAdventure(self)
  owner.isAdventure()

proc canExistWhenDisallowMob(self: Agent): bool {.impl: "agent_canExistWhenDisallowMob".} =
  true

proc isTargetable(self: Agent): bool {.impl: "agent_isTargetable".} =
  false

proc isHovering(self: Agent): bool {.impl: "agent_isHovering".} =
  self.hovering

proc isIdling(self: Agent): bool {.impl: "agent_isIdling".} =
  self.getStatusFlag(EntityFlags(0x27))

proc isInvisible(self: Agent): bool {.impl: "agent_isInvisible".} =
  for _, entry in self.level.getPlayerList():
    if entry.id.id == self.getOwnerId().id:
      return Entity_isInvisible(self)
  true

proc isPickable(self: Agent): bool {.impl: "agent_isPickable".} =
  if self.isInvisible():
    return false
  Mob_isPickable(self)

proc breaksFallingBlocks(self: Agent): bool {.impl: "agent_breaksFallingBlocks".} =
  true

proc getRenderData(self: Agent): var AgentRenderData {.impl: "agent_getRenderData".} =
  self.renderData

proc destruct(self: Agent) {.impl: "agent_destruct".} =
  Mob_destruct(self)
