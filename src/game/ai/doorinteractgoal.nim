import api
import aitypes

proc construct(self: DoorInteractGoal, mob: Mob) {.impl: "doorinteractgoal_construct".} =
  construct(Goal(self))
  self.doorPos = default(BlockPos)
  self.doorBlock = nil
  self.unk18 = false
  self.unk19 = false
  self.exited = false
  self.unk1c = 0
  self.unk20 = 0
  self.unk24 = DirectionType(0xff)
  self.unk25 = DirectionType(0xff)
  self.mob = mob

proc canUse(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_canUse".} =
  let mob = self.mob
  if not mob.unkd8:
    return false
  if mob.getNavigation().isNil:
    return false
  let nav = mob.getNavigation()
  let path = nav.getPath()
  if path.isNil:
    return false
  if path.isDone():
    return false
  if not nav.canOpenDoors():
    return false
  self.doorPos = BlockPos(x: ifloor(mob.pos.x), y: ifloor(mob.pos.y + 1.0'f32), z: ifloor(mob.pos.z))
  self.doorBlock = DoorBlock(DoorInteractGoal.findBlockingDoorAtPos(self.doorPos, mob, path, self.unk24, self.unk25))
  if self.doorBlock.isNil:
    var i = 0'i32
    while i < min(path.getIndex() + 2, path.getSize()):
      let node = path.get(i)
      self.doorPos = BlockPos(x: node.pos.x, y: node.pos.y + 1, z: node.pos.z)
      self.doorBlock = DoorBlock(DoorInteractGoal.findBlockingDoorAtPos(self.doorPos, self.mob, path, self.unk24, self.unk25))
      if not self.doorBlock.isNil:
        break
      inc i
  not self.doorBlock.isNil

proc findBlockingDoorAtPos(T: typedesc[DoorInteractGoal], pos: BlockPos, mob: Mob, path: Path, a3: var DirectionType, a4: var DirectionType): Block {.impl: "doorinteractgoal_findBlockingDoorAtPos".} =
  a3 = DirectionType(0xff)
  a4 = DirectionType(0xff)
  if mob.distanceToSqr(Vec3(x: float32(pos.x), y: mob.pos.y, z: float32(pos.z))) > 2.25'f32:
    return nil
  let blk = mob.getRegion().getBlock(pos)
  if not Village.isVillageDoor(blk):
    return nil
  let n = min(path.getIndex() + 2, path.getSize())
  var i = 0'i32
  while i < n:
    let node = path.get(i)
    if pos.x == node.pos.x and pos.z == node.pos.z:
      let dy = pos.y - node.pos.y
      let a = if 0 < dy: dy else: -dy
      if a < 2:
        let mp = initBlockPos(mob.getPos())
        if mp.x - pos.x != 0 or mp.z != pos.z:
          a3 = DirectionType(Direction.getDirection(float32(mp.x - pos.x), float32(mp.z - pos.z)))
        if i + 1 < n:
          let nx = path.get(i + 1)
          if nx.pos.x - pos.x != 0 or nx.pos.z != pos.z:
            a4 = DirectionType(Direction.getDirection(float32(nx.pos.x - pos.x), float32(nx.pos.z - pos.z)))
        break
    inc i
  if uint8(a3) == uint8(a4):
    return nil
  if (uint8(a4) and uint8(a3)) != 0xff'u8:
    let dir = cast[uint8](DoorBlock(blk).getBlockedDirection(mob.getRegion(), pos))
    if dir == uint8(a4) or dir == uint8(a3):
      return blk
  nil

proc canContinueToUse(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_canContinueToUse".} =
  not self.exited

proc doorwayLimit(self: DoorInteractGoal): float32 {.inline, raises: [].} =
  let t = 1.0'f32 - self.doorBlock.getDoorThickness()
  maxss(0.0'f32, t)

proc start(self: DoorInteractGoal) {.impl: "doorinteractgoal_start".} =
  self.unk19 = doorwayLimit(self) < self.mob.width + 0.005'f32
  self.unk18 = self.doorBlock.isToggled(self.mob.getRegion(), self.doorPos)
  self.exited = false
  self.unk1c = (float32(self.doorPos.x) + 0.5'f32) - self.mob.pos.x
  self.unk20 = (float32(self.doorPos.z) + 0.5'f32) - self.mob.pos.z

proc mobTooBigForDoorway(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_mobTooBigForDoorway".} =
  doorwayLimit(self) < self.mob.width + 0.005'f32

proc pastDoor(self: DoorInteractGoal): bool {.raises: [].} =
  let p = self.mob.getPos()
  let t = self.doorBlock.getDoorThickness()
  let x = float32(self.doorPos.x)
  let z = float32(self.doorPos.z)
  let dir = uint8(self.unk25)
  if dir <= 3:
    let h = t * 0.5'f32
    let m = if h > 0.01'f32: h else: 0.01'f32
    case dir
    of 0: z + m > p.z
    of 1: not ((x + 1.0'f32) - m >= p.x)
    of 2: not ((z + 1.0'f32) - m >= p.z)
    else: m + x > p.x
  else:
    let a = ((x + 0.5'f32) - self.mob.pos.x) * self.unk1c
    let b = ((z + 0.5'f32) - self.mob.pos.z) * self.unk20
    not (b + a >= 0.0'f32)

proc tick(self: DoorInteractGoal) {.impl: "doorinteractgoal_tick".} =
  self.exited = pastDoor(self)

proc mobHasExited(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_mobHasExited".} =
  pastDoor(self)

proc appendDebugInfo(self: DoorInteractGoal, info: var string) {.impl: "doorinteractgoal_appendDebugInfo".} =
  info.add "DoorInteract"

proc doorBlocksPath(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_doorBlocksPath".} =
  let dir = cast[uint8](self.doorBlock.getBlockedDirection(self.mob.getRegion(), self.doorPos))
  dir == uint8(self.unk25) or dir == uint8(self.unk24)

proc exitComplete(self: DoorInteractGoal): bool {.impl: "doorinteractgoal_exitComplete".} =
  self.exited

proc destruct(self: DoorInteractGoal) {.impl: "doorinteractgoal_destruct".} =
  Goal_destruct(self)
