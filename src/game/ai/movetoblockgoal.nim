import api

proc construct(self: MoveToBlockGoal, mob: Mob, speed: float32, searchRange: int32, goalDist: float32) {.impl: "movetoblockgoal_construct".} =
  construct(Goal(self))
  self.unk8 = 0
  self.nextStartTick = 0
  self.unk10 = 0
  self.reachedTarget = false
  self.goalDistSq = goalDist * goalDist
  self.searchRange = searchRange
  self.speed = speed
  self.blockPos = default(BlockPos)
  self.mob = mob
  self.setRequiredControlFlags(5)

proc canUse(self: MoveToBlockGoal): bool {.impl: "movetoblockgoal_canUse".} =
  if self.mob.getNavigation().isNil:
    return false
  if self.nextStartTick < 1:
    self.nextStartTick = int32(self.mob.random.genrand_int32() mod 200'u32) + 200
    return self.findNearestBlock()
  dec self.nextStartTick
  false

proc canContinueToUse(self: MoveToBlockGoal): bool {.impl: "movetoblockgoal_canContinueToUse".} =
  let region = self.mob.getRegion()
  if self.unk8 < 0x4b1 and -self.unk10 <= self.unk8:
    return self.isValidTarget(region, self.blockPos)
  false

proc standPos(self: MoveToBlockGoal): Vec3 {.inline, raises: [].} =
  Vec3(x: float32(self.blockPos.x) + 0.5'f32, y: float32(self.blockPos.y + 1), z: float32(self.blockPos.z) + 0.5'f32)

proc start(self: MoveToBlockGoal) {.impl: "movetoblockgoal_start".} =
  let nav = self.mob.getNavigation()
  discard nav.moveTo(standPos(self), self.speed)
  self.unk8 = 0
  let a = self.mob.random.genrand_int32() mod 0x4b0'u32 + 0x4b0'u32
  self.unk10 = int32(self.mob.random.genrand_int32() mod a) + 0x4b0

proc tick(self: MoveToBlockGoal) {.impl: "movetoblockgoal_tick".} =
  let p = BlockPos(x: self.blockPos.x, y: self.blockPos.y + 1, z: self.blockPos.z)
  if not (self.mob.distanceSqrToBlockPosCenter(p) > self.goalDistSq):
    self.reachedTarget = true
    dec self.unk8
  else:
    self.reachedTarget = false
    inc self.unk8
    if self.unk8 == (self.unk8 div 0x28) * 0x28:
      discard self.mob.getNavigation().moveTo(standPos(self), self.speed)

proc isReachedTarget(self: MoveToBlockGoal): bool {.impl: "movetoblockgoal_isReachedTarget".} =
  self.reachedTarget

proc zigzag(n: int32): int32 {.inline, raises: [].} =
  (if n < 1: 1'i32 else: 0'i32) - n

proc findNearestBlock(self: MoveToBlockGoal): bool {.impl: "movetoblockgoal_findNearestBlock".} =
  let base = initBlockPos(self.mob.getPos())
  let region = self.mob.getRegion()
  var best = 99999.9921875'f32
  var found = false
  var yo = 0'i32
  while true:
    var r = 0'i32
    while r < self.searchRange:
      var x = 0'i32
      while true:
        var z = 0'i32
        if -r < x:
          z = r
        if r <= x:
          z = 0
        while z <= r:
          let p = BlockPos(x: base.x + x, y: base.y + yo - 1, z: base.z + z)
          if self.mob.isWithinRestriction(p) and self.isValidTarget(region, p):
            let dz = float32(base.z - p.z)
            let dx = float32(base.x - p.x)
            let dy = float32(base.y - p.y)
            let d = dz * dz + dx * dx + dy * dy
            if not (d >= best) and self.canReach(p):
              self.blockPos = p
              found = true
              best = d
          z = zigzag(z)
        x = zigzag(x)
        if not (x <= r): break
      inc r
    yo = zigzag(yo)
    if not (yo < 2): break
  found

proc canReach(self: MoveToBlockGoal, pos: BlockPos): bool {.impl: "movetoblockgoal_canReach".} =
  let path = self.mob.getNavigation().createPath(Vec3(x: float32(pos.x), y: float32(pos.y), z: float32(pos.z)))
  if path.isNil:
    return false
  let last = path.last()
  if last == nil:
    return false
  let dz = last.pos.z - pos.z
  let dx = last.pos.x - pos.x
  cast[uint32](dz *% dz +% dx *% dx) < 2'u32

proc destruct(self: MoveToBlockGoal) {.impl: "movetoblockgoal_destruct".} =
  Goal_destruct(self)
