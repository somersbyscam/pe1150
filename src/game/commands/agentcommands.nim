import gamemath
import api
from game/entity/entity import tryDropTowards
from game/inventory/container import tryDropContents

proc isAgent(entity: Entity): bool =
  entity.getEntityTypeId() == 0x138

proc eventResult(self: AgentCommandsCommand): EventPacketAgentResult =
  var r = int32(self.unk10)
  if self.unk11:
    r = int32(self.unk10) or 2
  EventPacketAgentResult(r)

proc sendDoneEvent(self: AgentCommandsCommand, key: string, value: string) =
  let packet = EventPacket()
  construct(packet, self.player, self.eventResult(), self.name, key, value)
  self.player.sendEventPacket(packet)

proc sendDoneEvent(self: AgentCommandsCommand, key: string, value: int32) =
  let packet = EventPacket()
  construct(packet, self.player, self.eventResult(), self.name, key, value)
  self.player.sendEventPacket(packet)

proc construct(self: AgentCommandsCommand, player: Player, component: AgentCommandComponent, name: string) {.impl: "agentcommands_construct".} =
  self.entity = component.getEntity()
  self.player = player
  self.name = name
  self.unk10 = false
  self.unk11 = false

proc fireCommandDoneEvent(self: AgentCommandsCommand) {.impl: "agentcommands_fireCommandDoneEvent".} =
  self.sendDoneEvent("", "")

proc setMobCarriedItem(self: AgentCommandsCommand, item: ItemInstance) {.impl: "agentcommands_setMobCarriedItem".} =
  if EntityClassTree.isMob(EntityType(self.entity.getEntityTypeId())):
    Mob(self.entity).setCarriedItem(item)

proc getNextPosFromDirection(self: AgentCommandsCommand, direction: AgentCommandsDirection): Vec3 {.impl: "agentcommands_getNextPosFromDirection".} =
  let pos = self.entity.getPos()
  let fx = floor(pos.x)
  let fy = floor(pos.y)
  let fz = floor(pos.z)
  let x = fx + 0.5'f32
  let z = 0.5'f32 + fz
  result = Vec3(x: x, y: fy, z: z)
  var yaw = self.entity.rot.y
  if EntityClassTree.isMob(EntityType(self.entity.getEntityTypeId())):
    yaw = Mob(self.entity).yBodyRot
  case uint8(direction)
  of 0:
    result.y = fy + 1.0'f32
    return
  of 1:
    result.y = fy + -1.0'f32
    return
  of 2:
    discard
  of 3:
    yaw = yaw + 180.0'f32
  of 4:
    yaw = yaw + -90.0'f32
  of 5:
    yaw = yaw + 90.0'f32
  else:
    return
  let angle = yaw * Math.DEGRAD * Math.mSinScale
  result.x = x - Math.mSin[ftoi(angle) and 0xffff]
  result.z = z + Math.mSin[ftoi(angle + 16384.0'f32) and 0xffff]

proc getFacingFromDirection(self: AgentCommandsCommand, direction: Vec3): uint8 {.impl: "agentcommands_getFacingFromDirection".} =
  if not (0.0'f32 >= direction.x):
    return 5
  if not (direction.x >= 0.0'f32):
    return 4
  if not (0.0'f32 >= direction.y):
    return 1
  if not (direction.y >= 0.0'f32):
    return 0
  if not (0.0'f32 >= direction.z):
    return 3
  if not (direction.z >= 0.0'f32):
    return 2
  6

proc construct(self: AgentCommandsMoveCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV2".} =
  construct(AgentCommandsCommand(self), player, component, "move")
  self.direction = direction
  self.destination = Vec3()
  self.unk20 = false
  self.unk24 = Vec3()
  self.unk30 = Vec3()

proc highestCollisionTop(shapes: seq[AABB], box: AABB, start: float32): float32 =
  result = start
  for shape in shapes:
    if not (box.min.x >= shape.max.x) and not (shape.min.x >= box.max.x) and
        shape.max.z > box.min.z and not (shape.min.z >= box.max.z):
      if not (result >= shape.max.y):
        result = shape.max.y

proc intersectsAny(shapes: seq[AABB], box: AABB): bool =
  for shape in shapes:
    if shape.intersects(box):
      return true
  false

proc adjustDestinationForPartialBlocks(self: AgentCommandsMoveCommand) {.impl: "agentcommands_adjustDestinationForPartialBlocks".} =
  let pos = self.entity.getPos()
  var dx = self.destination.x - pos.x
  var dz = self.destination.z - pos.z
  var dy = 0.0'f32
  let length = sqrt(dz * dz + dx * dx)
  if length >= 0.0001'f32:
    let inv = 1.0'f32 / length
    dx = dx * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dz = Vec3.ZERO.z
    dy = Vec3.ZERO.y * 0.4'f32
  var box = initAABB(initVec3(initBlockPos(self.entity.getPos())), 1.0'f32)
  var target = initAABB(initVec3(initBlockPos(self.destination)), 1.0'f32)
  target.max.y = target.max.y + 0.01'f32
  let region = self.entity.getRegion()
  let found = region.fetchCollisionShapes(self.entity.getRegion(), target, nil, true, nil)
  var feet = self.entity.pos.y
  let stepX = dx * 0.4'f32
  let stepZ = dz * 0.4'f32
  box.move(Vec3(x: stepX, y: dy, z: stepZ))
  var top = highestCollisionTop(found[], box, self.destination.y)
  if not (top - feet > self.entity.footSize + 1.1920929e-07'f32):
    box.min.y = top + 1.1920929e-07'f32
    box.max.y = box.max.y + 1.0'f32
    if not intersectsAny(found[], box):
      top = maxss(top, self.destination.y)
      self.destination.y = top
      feet = top
  box.move(Vec3(x: stepX, y: dy, z: stepZ))
  top = highestCollisionTop(found[], box, self.destination.y)
  if not (top - feet > self.entity.footSize + 1.1920929e-07'f32):
    box.min.y = top + 1.1920929e-07'f32
    box.max.y = box.max.y + 1.0'f32
    if not intersectsAny(found[], box):
      top = maxss(top, self.destination.y)
      self.destination.y = top

proc directionTo(destination: Vec3, pos: Vec3): Vec3 =
  let x = destination.x - pos.x
  let y = destination.y - pos.y
  let z = destination.z - pos.z
  let length = sqrt(z * z + x * x + y * y)
  if length >= 0.0001'f32:
    let inv = 1.0'f32 / length
    Vec3(x: x * inv, y: y * inv, z: z * inv)
  else:
    Vec3.ZERO

proc execute(self: AgentCommandsMoveCommand) {.impl: "agentcommands_execute".} =
  self.setMobCarriedItem(initItemInstance())
  if isAgent(self.entity):
    self.destination = self.getNextPosFromDirection(self.direction)
    self.adjustDestinationForPartialBlocks()
    let agent = Agent(self.entity)
    self.unk24 = agent.pos
    let fx = floor(agent.pos.x)
    let fy = floor(agent.pos.y)
    let fz = floor(agent.pos.z)
    let x = (-0.5'f32 - fx) + self.destination.x
    let y = self.destination.y - fy
    let z = (-0.5'f32 - fz) + self.destination.z
    self.unk30 = Vec3(x: x, y: y, z: z)
    agent.setMoveDirection(directionTo(self.destination, agent.pos))

proc tick(self: AgentCommandsMoveCommand) {.impl: "agentcommands_tick".} =
  if isAgent(self.entity):
    let agent = Agent(self.entity)
    agent.setMoveDirection(directionTo(self.destination, agent.pos))
    self.entity.onGround = true
    if not self.unk20:
      self.unk20 = true

proc reachedPosition(self: AgentCommandsMoveCommand): bool {.impl: "agentcommands_reachedPosition".} =
  let pos = self.entity.pos
  let x = self.destination.x - pos.x
  let y = self.destination.y - pos.y
  let z = self.destination.z - pos.z
  if z * z + x * x + y * y >= 0.00039999999'f32:
    let ox = (pos.x - self.unk24.x) * x
    let oy = (pos.y - self.unk24.y) * y
    let oz = (pos.z - self.unk24.z) * z
    if oz + ox + oy >= 0.0'f32:
      return false
  self.entity.setPos(self.destination)
  true

proc isDone(self: AgentCommandsMoveCommand): bool {.impl: "agentcommands_isDone".} =
  if not isAgent(self.entity):
    return true
  let reached = self.reachedPosition()
  var passed = false
  if self.unk20:
    let v = self.entity.velocity
    passed = not (self.unk30.z * v.z + self.unk30.x * v.x + self.unk30.y * v.y > 1.1920929e-07'f32)
  if passed or reached:
    Agent(self.entity).setMoveDirection(Vec3.ZERO)
    self.entity.velocity = Vec3.ZERO
    self.unk10 = reached
    return true
  false

proc construct(self: AgentCommandsTurnCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV3".} =
  construct(AgentCommandsCommand(self), player, component, "turn")
  self.direction = direction

proc execute(self: AgentCommandsTurnCommand) {.impl: "agentcommands_executeV2".} =
  self.setMobCarriedItem(initItemInstance())
  if not isAgent(self.entity):
    return
  var yaw = self.entity.rot.y
  self.unk18 = yaw
  if uint8(self.direction) == 5:
    yaw = yaw + 90.0'f32
    self.unk18 = yaw
  elif uint8(self.direction) == 4:
    yaw = yaw + -90.0'f32
    self.unk18 = yaw
  var speed = 0.25'f32
  if EntityClassTree.isMob(EntityType(self.entity.getEntityTypeId())):
    speed = Mob(self.entity).getAttribute(SharedAttributes.MOVEMENT_SPEED).getCurrentValue()
  self.unk14 = floor(speed * speed * 150.0'f32)

proc tick(self: AgentCommandsTurnCommand) {.impl: "agentcommands_tickV2".} =
  let yaw = self.entity.rot.y
  let step = self.unk14
  var delta = (self.unk18 - yaw) mod 360.0'f32
  if not (delta < 180.0'f32):
    delta = -360.0'f32 + delta
  if delta < -180.0'f32:
    delta = 360.0'f32 + delta
  if not (delta < step):
    delta = step
  let low = -step
  if low > delta:
    delta = low
  self.entity.rot.y = delta + yaw

proc isDone(self: AgentCommandsTurnCommand): bool {.impl: "agentcommands_isDoneV2".} =
  let yaw = self.entity.rot.y
  if abs(yaw - self.unk18) >= 1.1920929e-07'f32:
    return false
  self.unk10 = true
  var half = 0.5'f32
  if not (yaw >= 0.0'f32):
    half = -0.5'f32
  if yaw == 0.0'f32:
    half = 0.0'f32
  let quarter = ftoi(cast[float32](0x3c360b61'u32) * yaw + half)
  self.entity.rot.y = float32((quarter mod 4) * 90)
  true

proc construct(self: AgentCommandsAttackCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV4".} =
  construct(AgentCommandsCommand(self), player, component, "attack")
  self.direction = direction

proc execute(self: AgentCommandsAttackCommand) {.impl: "agentcommands_executeV3".} =
  self.setMobCarriedItem(initItemInstance())
  if isAgent(self.entity):
    Agent(self.entity).swingArm()

proc isDone(self: AgentCommandsAttackCommand): bool {.impl: "agentcommands_isDoneV3".} =
  if isAgent(self.entity) and not Agent(self.entity).swingAnimationCompleted():
    return false
  let pos = self.entity.getPos()
  let next = self.getNextPosFromDirection(self.direction)
  let low = Vec3(x: next.x + -0.5'f32, y: next.y, z: -0.5'f32 + next.z)
  let high = Vec3(x: next.x + 0.5'f32, y: next.y + 1.0'f32, z: next.z + 0.5'f32)
  var box = initAABB(low, high)
  let region = self.entity.getRegion()
  box.expand(pos)
  let targets = region.getEntities2(EntityType(1), box, true)[]
  for target in targets:
    let source = EntityDamageByEntitySource()
    construct(source, self.entity, EntityDamageCause(2))
    self.unk10 = target.hurt(source, 5, true, false)
  true

proc construct(self: AgentCommandsInspectCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV5".} =
  construct(AgentCommandsCommand(self), player, component, "inspect")
  self.direction = direction
  self.blockName = ""

proc execute(self: AgentCommandsInspectCommand) {.impl: "agentcommands_executeV4".} =
  self.setMobCarriedItem(initItemInstance())
  let region = self.entity.getRegion()
  let next = self.getNextPosFromDirection(self.direction)
  self.blockName = region.getBlock(initBlockPos(next)).name
  self.unk10 = true

proc isDone(self: AgentCommandsInspectCommand): bool {.impl: "agentcommands_isDoneV4".} =
  true

proc fireCommandDoneEvent(self: AgentCommandsInspectCommand) {.impl: "agentcommands_fireCommandDoneEventV2".} =
  self.sendDoneEvent(AgentCommandsCommand.InspectKey, self.blockName)

proc construct(self: AgentCommandsInspectDataCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV6".} =
  construct(AgentCommandsCommand(self), player, component, "inspectdata")
  self.direction = direction

proc execute(self: AgentCommandsInspectDataCommand) {.impl: "agentcommands_executeV5".} =
  self.setMobCarriedItem(initItemInstance())
  let region = self.entity.getRegion()
  let next = self.getNextPosFromDirection(self.direction)
  self.data = region.getData(initBlockPos(next))
  self.unk10 = true

proc isDone(self: AgentCommandsInspectDataCommand): bool {.impl: "agentcommands_isDoneV5".} =
  true

proc fireCommandDoneEvent(self: AgentCommandsInspectDataCommand) {.impl: "agentcommands_fireCommandDoneEventV3".} =
  self.sendDoneEvent(AgentCommandsCommand.InspectDataKey, int32(self.data))

proc construct(self: AgentCommandsDetectCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV7".} =
  construct(AgentCommandsCommand(self), player, component, "detect")
  self.direction = direction
  self.unk11 = true

proc execute(self: AgentCommandsDetectCommand) {.impl: "agentcommands_executeV6".} =
  self.setMobCarriedItem(initItemInstance())
  let region = self.entity.getRegion()
  let next = self.getNextPosFromDirection(self.direction)
  let blk = region.getBlock(initBlockPos(next))
  if region.checkBlockDestroyPermissions(self.entity, initBlockPos(next), nil, true):
    self.unk10 = blk.getDestroySpeed() >= 0.0'f32

proc isDone(self: AgentCommandsDetectCommand): bool {.impl: "agentcommands_isDoneV6".} =
  true

proc construct(self: AgentCommandsDetectRedstoneCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV8".} =
  construct(AgentCommandsCommand(self), player, component, "detectredstone")
  self.direction = direction
  self.unk11 = true

proc execute(self: AgentCommandsDetectRedstoneCommand) {.impl: "agentcommands_executeV7".} =
  self.setMobCarriedItem(initItemInstance())
  let circuit = self.entity.getDimension().getCircuitSystem()
  let next = self.getNextPosFromDirection(self.direction)
  self.unk10 = circuit[].getStrength(initBlockPos(next)) > 0

proc isDone(self: AgentCommandsDetectRedstoneCommand): bool {.impl: "agentcommands_isDoneV7".} =
  true

proc construct(self: AgentCommandsDestroyCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV9".} =
  construct(AgentCommandsCommand(self), player, component, "destroy")
  self.direction = direction

proc execute(self: AgentCommandsDestroyCommand) {.impl: "agentcommands_executeV8".} =
  self.setMobCarriedItem(initItemInstance())
  if isAgent(self.entity):
    Agent(self.entity).swingArm()

proc isDone(self: AgentCommandsDestroyCommand): bool {.impl: "agentcommands_isDoneV8".} =
  if isAgent(self.entity) and not Agent(self.entity).swingAnimationCompleted():
    return false
  let pos = initBlockPos(self.getNextPosFromDirection(self.direction))
  if self.entity.getRegion().checkBlockDestroyPermissions(self.player, pos, nil, true):
    let level = self.entity.getLevel()
    self.unk10 = level.destroyBlock(self.entity.getRegion(), pos, true)
  true

proc construct(self: AgentCommandsDropCommand, player: Player, component: AgentCommandComponent, slot: int32, quantity: int32, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV10".} =
  construct(AgentCommandsCommand(self), player, component, "drop")
  self.direction = direction
  self.slot = slot
  self.quantity = quantity

proc execute(self: AgentCommandsDropCommand) {.impl: "agentcommands_executeV9".} =
  self.setMobCarriedItem(initItemInstance())
  let component = self.entity.getContainerComponent()
  if component == nil:
    return
  var item = initItemInstance(component.container.getItem(self.slot))
  if not (item.valid and item.item != nil) or item.isNull():
    return
  var amount = uint32(item.count)
  if uint32(uint8(self.quantity and 0xff)) <= uint32(item.count):
    amount = uint32(uint8(self.quantity and 0xff))
  self.quantity = int32(amount)
  var dropped = initItemInstance(item)
  let wanted = uint8(self.quantity and 0xff)
  var count = dropped.getMaxStackSize()
  if wanted <= count:
    count = wanted
  dropped.count = count
  let entity = self.entity
  if not entity.tryDropTowards(dropped, self.getNextPosFromDirection(self.direction)):
    self.unk10 = false
    return
  item.remove(self.quantity)
  component.container.setItem(self.slot, item)
  self.unk10 = self.quantity > 0
  component.container.setContainerChanged(self.slot)

proc isDone(self: AgentCommandsDropCommand): bool {.impl: "agentcommands_isDoneV9".} =
  true

proc construct(self: AgentCommandsDropAllCommand, player: Player, component: AgentCommandComponent, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV11".} =
  construct(AgentCommandsCommand(self), player, component, "dropall")
  self.direction = direction

proc execute(self: AgentCommandsDropAllCommand) {.impl: "agentcommands_executeV10".} =
  self.setMobCarriedItem(initItemInstance())
  let component = self.entity.getContainerComponent()
  if component != nil:
    let container = component.container
    let region = self.entity.getRegion()
    self.unk10 = container.tryDropContents(region, self.getNextPosFromDirection(self.direction), true)

proc isDone(self: AgentCommandsDropAllCommand): bool {.impl: "agentcommands_isDoneV10".} =
  true

proc construct(self: AgentCommandsTransferToCommand, player: Player, component: AgentCommandComponent, a2: int32, a3: int32, a4: int32) {.impl: "agentcommands_constructV12".} =
  construct(AgentCommandsCommand(self), player, component, "transfer")
  self.unk14 = a2
  self.unk18 = a3
  self.unk1c = a4

proc execute(self: AgentCommandsTransferToCommand) {.impl: "agentcommands_executeV11".} =
  self.setMobCarriedItem(initItemInstance())
  let component = self.entity.getContainerComponent()
  if component == nil:
    return
  var source = initItemInstance(component.container.getItem(self.unk14))
  if not (source.valid and source.item != nil) or source.isNull() or source.count == 0:
    return
  if int32(source.count) < self.unk18:
    self.unk18 = int32(source.count)
  var target = initItemInstance(component.container.getItem(self.unk1c))
  let moved = initItemInstance(source)
  if not (target.valid and target.item != nil) or target.isNull():
    discard target.assign(moved)
    target.set(self.unk18)
    source.set(int32(source.count) - self.unk18)
    self.unk10 = true
  elif target.getId() == source.getId() and not target.isFullStack():
    var room = int32(target.getMaxStackSize()) - int32(target.count)
    if self.unk18 <= room:
      room = self.unk18
    target.set(int32(target.count) + room)
    source.set(int32(source.count) - room)
    self.unk10 = true
  if self.unk10:
    component.container.setItem(self.unk1c, target)
    component.container.setItem(self.unk14, source)

proc isDone(self: AgentCommandsTransferToCommand): bool {.impl: "agentcommands_isDoneV11".} =
  true

proc construct(self: AgentCommandsCollectCommand, player: Player, component: AgentCommandComponent, a2: int32, specification: AgentCommandsCollectCommandCollectionSpecification) {.impl: "agentcommands_constructV13".} =
  construct(AgentCommandsCommand(self), player, component, "collect")
  self.unk14 = a2
  self.specification = specification
  self.done = false

proc execute(self: AgentCommandsCollectCommand) {.impl: "agentcommands_executeV12".} =
  self.setMobCarriedItem(initItemInstance())
  let region = self.entity.getRegion()
  let box = self.entity.aabb.resize(Vec3(x: 3.0'f32, y: 3.0'f32, z: 3.0'f32))
  let found = region.getEntities(EntityType(0x40), box, nil)
  let items = found[]
  if int32(self.specification) == 0:
    if items.len != 0 and self.entity.getContainerComponent() != nil:
      for entity in items:
        if ItemEntity(entity.get).item.getId() == self.unk14:
          if self.entity.getContainerComponent().addItem(ItemEntity(entity.get)):
            self.unk10 = true
  elif int32(self.specification) == 1:
    if items.len != 0 and self.entity.getContainerComponent() != nil:
      for entity in items:
        if self.entity.getContainerComponent().addItem(ItemEntity(entity.get)):
          self.unk10 = true
  self.done = true

proc isDone(self: AgentCommandsCollectCommand): bool {.impl: "agentcommands_isDoneV12".} =
  self.done

proc construct(self: AgentCommandsPlaceCommand, player: Player, component: AgentCommandComponent, item: ItemInstance, slot: int32, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV14".} =
  construct(AgentCommandsCommand(self), player, component, "place")
  self.item = initItemInstance(item)
  self.slot = slot
  self.direction = direction

proc execute(self: AgentCommandsPlaceCommand) {.impl: "agentcommands_executeV13".} =
  if self.item.valid and self.item.item != nil and not self.item.isNull():
    self.setMobCarriedItem(self.item)
    if isAgent(self.entity):
      Agent(self.entity).swingArm()
    return
  self.setMobCarriedItem(initItemInstance())

proc isDone(self: AgentCommandsPlaceCommand): bool {.impl: "agentcommands_isDoneV13".} =
  if isAgent(self.entity) and not Agent(self.entity).swingAnimationCompleted():
    return false
  if not self.item.valid or self.item.item == nil or self.item.isNull():
    return true
  let pos = self.entity.getPos()
  let fx = floor(pos.x)
  let fy = floor(pos.y)
  let fz = floor(pos.z)
  let start = Vec3(x: fx + 0.5'f32, y: fy + 0.5'f32, z: 0.5'f32 + fz)
  var next = self.getNextPosFromDirection(self.direction)
  var dx = next.x - start.x
  var dy = next.y - start.y
  var dz = next.z - start.z
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  if length >= 0.0001'f32:
    let inv = 1.0'f32 / length
    dx = dx * inv
    dy = dy * inv
    dz = dz * inv
  else:
    dx = Vec3.ZERO.x
    dy = Vec3.ZERO.y
    dz = Vec3.ZERO.z
  let finish = Vec3(x: start.x + (dx + dx), y: start.y + (dy + dy), z: start.z + (dz + dz))
  var side = 0.0'f32
  var rise = -1.0'f32
  if uint8(self.direction) == 0:
    side = -0.0'f32
    rise = 1.0'f32
  let behind = Vec3(x: next.x + side, y: next.y + rise, z: next.z + side)
  let region = self.entity.getRegion()
  let behindBlock = region.getBlock(initBlockPos(behind))
  let nextBlock = region.getBlock(initBlockPos(next))
  let nextHit = nextBlock.clip(self.entity.getRegion(), initBlockPos(next), start, finish, false, 0)
  let behindHit = behindBlock.clip(region, initBlockPos(behind), start, finish, false, 0)
  var hit: Vec3
  var face: int8
  var plain = false
  if nextHit.kind != hrtNoHit:
    next = initVec3(nextHit.blockPos)
    hit = behindHit.pos
    face = nextHit.face
  elif behindHit.kind != hrtNoHit:
    if behindBlock.canBeBuiltOver(region, initBlockPos(behind)) and self.item.getId() != int32(Item.mBucket.id):
      plain = true
    else:
      next = initVec3(behindHit.blockPos)
      hit = behindHit.pos
      face = behindHit.face
  else:
    plain = true
  if plain:
    face = int8(uint8(self.direction) != 0)
    hit = Vec3(x: next.x, y: next.y + 0.5'f32, z: next.z)
  let corner = initVec3(initBlockPos(next))
  let rx = hit.x - corner.x
  let ry = hit.y - corner.y
  let rz = hit.z - corner.z
  let owner = self.entity.getPlayerOwner()
  let at = initBlockPos(next)
  if owner != nil and owner.isCreative():
    var copy = initItemInstance(self.item)
    self.unk10 = copy.useOn(self.entity, at.x, at.y, at.z, face, rx, ry, rz)
  else:
    self.unk10 = self.item.useOn(self.entity, at.x, at.y, at.z, face, rx, ry, rz)
  let component = self.entity.getContainerComponent()
  if component != nil:
    if component.container.getItem(self.slot) != self.item:
      component.container.setItem(self.slot, self.item)
  true

proc construct(self: AgentCommandsGetItemCountCommand, player: Player, component: AgentCommandComponent, itemCount: int32) {.impl: "agentcommands_constructV15".} =
  construct(AgentCommandsCommand(self), player, component, "getitemcount")
  self.itemCount = itemCount

proc execute(self: AgentCommandsGetItemCountCommand) {.impl: "agentcommands_executeV14".} =
  self.setMobCarriedItem(initItemInstance())
  self.unk10 = true

proc isDone(self: AgentCommandsGetItemCountCommand): bool {.impl: "agentcommands_isDoneV14".} =
  true

proc fireCommandDoneEvent(self: AgentCommandsGetItemCountCommand) {.impl: "agentcommands_fireCommandDoneEventV4".} =
  self.sendDoneEvent(AgentCommandsCommand.GetItemCountKey, self.itemCount)

proc construct(self: AgentCommandsGetItemSpaceCommand, player: Player, component: AgentCommandComponent, a2: int32, a3: int32) {.impl: "agentcommands_constructV16".} =
  construct(AgentCommandsCommand(self), player, component, "getitemspace")
  self.unk14 = a2
  self.unk18 = a3

proc execute(self: AgentCommandsGetItemSpaceCommand) {.impl: "agentcommands_executeV15".} =
  self.setMobCarriedItem(initItemInstance())
  self.unk10 = true

proc isDone(self: AgentCommandsGetItemSpaceCommand): bool {.impl: "agentcommands_isDoneV15".} =
  true

proc fireCommandDoneEvent(self: AgentCommandsGetItemSpaceCommand) {.impl: "agentcommands_fireCommandDoneEventV5".} =
  self.sendDoneEvent(AgentCommandsCommand.GetItemSpaceKey, self.unk18 -% self.unk14)

proc construct(self: AgentCommandsGetItemDetailsCommand, player: Player, component: AgentCommandComponent, item: ItemInstance) {.impl: "agentcommands_constructV17".} =
  construct(AgentCommandsCommand(self), player, component, "getitemdetail")
  self.item = initItemInstance(item)

proc execute(self: AgentCommandsGetItemDetailsCommand) {.impl: "agentcommands_executeV16".} =
  self.setMobCarriedItem(initItemInstance())
  self.unk10 = true

proc isDone(self: AgentCommandsGetItemDetailsCommand): bool {.impl: "agentcommands_isDoneV16".} =
  true

proc fireCommandDoneEvent(self: AgentCommandsGetItemDetailsCommand) {.impl: "agentcommands_fireCommandDoneEventV6".} =
  var name = " "
  if self.item.valid and self.item.item != nil and not self.item.isNull():
    name = self.item.getRawNameId()
  self.sendDoneEvent(AgentCommandsCommand.GetItemDetailKey, name)

proc construct(self: AgentCommandsTillCommand, player: Player, component: AgentCommandComponent, itemName: string, direction: AgentCommandsDirection) {.impl: "agentcommands_constructV18".} =
  construct(AgentCommandsCommand(self), player, component, "till")
  self.item = initItemInstance()
  self.direction = direction
  self.item = CommandUtils.createItemInstance(itemName, 1, 0)

proc execute(self: AgentCommandsTillCommand) {.impl: "agentcommands_executeV17".} =
  self.setMobCarriedItem(self.item)
  if not self.item.isNull() and isAgent(self.entity):
    Agent(self.entity).swingArm()

proc isDone(self: AgentCommandsTillCommand): bool {.impl: "agentcommands_isDoneV17".} =
  if isAgent(self.entity) and not Agent(self.entity).swingAnimationCompleted():
    return false
  if not self.item.isNull():
    let next = self.getNextPosFromDirection(self.direction)
    let at = initBlockPos(next.x, next.y + -1.0'f32, next.z)
    let side = int32(uint8(self.direction) != 0)
    self.unk10 = self.item.useOn(self.entity, at.x, (side xor 1) +% at.y, at.z, int8(side), 0.0'f32, 0.0'f32, 0.0'f32)
  true

proc tick(self: AgentCommandsCommand) {.impl: "agentcommands_tickV3".} =
  discard

proc destruct(self: AgentCommandsMoveCommand) {.impl: "agentcommands_destruct".} =
  discard

proc destruct(self: AgentCommandsTurnCommand) {.impl: "agentcommands_destructV2".} =
  discard

proc destruct(self: AgentCommandsAttackCommand) {.impl: "agentcommands_destructV3".} =
  discard

proc destruct(self: AgentCommandsInspectCommand) {.impl: "agentcommands_destructV4".} =
  discard

proc destruct(self: AgentCommandsInspectDataCommand) {.impl: "agentcommands_destructV5".} =
  discard

proc destruct(self: AgentCommandsDetectCommand) {.impl: "agentcommands_destructV6".} =
  discard

proc destruct(self: AgentCommandsDetectRedstoneCommand) {.impl: "agentcommands_destructV7".} =
  discard

proc destruct(self: AgentCommandsDestroyCommand) {.impl: "agentcommands_destructV8".} =
  discard

proc destruct(self: AgentCommandsDropCommand) {.impl: "agentcommands_destructV9".} =
  discard

proc destruct(self: AgentCommandsDropAllCommand) {.impl: "agentcommands_destructV10".} =
  discard

proc destruct(self: AgentCommandsTransferToCommand) {.impl: "agentcommands_destructV11".} =
  discard

proc destruct(self: AgentCommandsCollectCommand) {.impl: "agentcommands_destructV12".} =
  discard

proc destruct(self: AgentCommandsPlaceCommand) {.impl: "agentcommands_destructV13".} =
  discard

proc destruct(self: AgentCommandsCommand) {.impl: "agentcommands_destructV14".} =
  discard

proc destruct(self: AgentCommandsGetItemCountCommand) {.impl: "agentcommands_destructV15".} =
  discard

proc destruct(self: AgentCommandsGetItemSpaceCommand) {.impl: "agentcommands_destructV16".} =
  discard

proc destruct(self: AgentCommandsGetItemDetailsCommand) {.impl: "agentcommands_destructV17".} =
  discard

proc destruct(self: AgentCommandsTillCommand) {.impl: "agentcommands_destructV18".} =
  discard
