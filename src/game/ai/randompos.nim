import api
import aitypes

proc getPos(T: typedesc[RandomPos], outPos: var Vec3, mob: Mob, xzDist: int32, yDist: int32): bool {.impl: "randompos_getPos".} =
  RandomPos.generateRandomPos(outPos, mob, xzDist, yDist, nil)

proc generateRandomPos(T: typedesc[RandomPos], outPos: var Vec3, mob: Mob, xzDist: int32, yDist: int32, dir: ptr Vec3): bool {.impl: "randompos_generateRandomPos".} =
  if mob.getNavigation().isNil:
    return false
  let nav = mob.getNavigation()
  var best = BlockPos(x: 0, y: 0, z: 0)
  var found = false
  var restrict = false
  if mob.hasRestriction():
    let c = mob.getRestrictCenter()
    let mp = initBlockPos(mob.getPos())
    let d = float32(c.x - mp.x) * float32(c.x - mp.x) + 4.0'f32
    let r = mob.getRestrictRadius()
    restrict = not (float32(c.z - mp.z) * float32(c.z - mp.z) + float32(c.y - mp.y) * float32(c.y - mp.y) + d >=
      (float32(xzDist) + r) * (float32(xzDist) + r))
  var bestValue = -99999.0'f32
  for attempt in 0 ..< 10:
    var rz = 0'i32
    var ry = 0'i32
    if xzDist != 0:
      rz = nextIntBound(mob.random, xzDist * 2)
    if yDist != 0:
      ry = nextIntBound(mob.random, yDist * 2)
    var rx = 0'i32
    if xzDist != 0:
      rx = nextIntBound(mob.random, xzDist * 2)
    var p = BlockPos(x: rx - xzDist, y: ry - yDist, z: rz - xzDist)
    if dir != nil and not (0.0'f32 <= float32(p.z) * dir.z + float32(p.x) * dir.x):
      continue
    let hasR = mob.hasRestriction()
    if xzDist > 1 and hasR:
      let c = mob.getRestrictCenter()
      var o = 0'i32
      var mv = mob.pos.x
      if cast[uint32](xzDist + 1) > 2'u32:
        o = nextIntBound(mob.random, xzDist div 2)
      if float32(c.x) < mv:
        o = -o
      p.x = p.x + o
      o = 0
      mv = mob.pos.z
      if cast[uint32](xzDist + 1) > 2'u32:
        o = nextIntBound(mob.random, xzDist div 2)
      if float32(c.z) < mv:
        o = -o
      p.z = p.z + o
    p.x = ifloor(mob.pos.x) + p.x
    p.y = ifloor(mob.pos.y) + p.y
    p.z = p.z + ifloor(mob.pos.z)
    if (mob.isSwimmer() or mob.canFly() or RandomPos.snapToGround(p, mob, yDist)) and
        (not restrict or mob.isWithinRestriction(p)):
      if mob.isSwimmer():
        if not nav.isStableDestination(p):
          continue
      let v = mob.getWalkTargetValue(p)
      if bestValue < v:
        best = p
        found = true
        bestValue = v
  if found:
    outPos = initVec3(best)
    return true
  false

proc getPosTowards(T: typedesc[RandomPos], outPos: var Vec3, mob: Mob, xzDist: int32, yDist: int32, towards: Vec3): bool {.impl: "randompos_getPosTowards".} =
  let mp = mob.getPos()
  var dir = Vec3(x: towards.x - mp.x, y: towards.y - mp.y, z: towards.z - mp.z)
  RandomPos.generateRandomPos(outPos, mob, xzDist, yDist, addr dir)

proc getPosAvoid(T: typedesc[RandomPos], outPos: var Vec3, mob: Mob, xzDist: int32, yDist: int32, avoid: Vec3): bool {.impl: "randompos_getPosAvoid".} =
  let mp = mob.getPos()
  var dir = Vec3(x: mp.x - avoid.x, y: mp.y - avoid.y, z: mp.z - avoid.z)
  RandomPos.generateRandomPos(outPos, mob, xzDist, yDist, addr dir)

proc snapToGround(T: typedesc[RandomPos], pos: var BlockPos, mob: Mob, maxDist: int32): bool {.impl: "randompos_snapToGround".} =
  let region = mob.getRegion()
  var p = pos
  let solidAt = region.isSolidBlockingBlock(p)
  let solidAbove = region.isSolidBlockingBlock(BlockPos(x: p.x, y: p.y + 1, z: p.z))
  if not solidAbove and solidAt:
    return true
  block search:
    let lo = ftoi(mob.pos.y) -% maxDist
    if lo <= p.y:
      var prev = solidAbove
      while true:
        let cur = region.isSolidBlockingBlock(p)
        if not prev and cur:
          break search
        let more = lo < p.y
        dec p.y
        prev = cur
        if not more: break
    let hi = ftoi(mob.pos.y) +% maxDist
    p.y = pos.y
    if not (p.y < hi):
      return false
    var prev = solidAt
    while true:
      inc p.y
      let cur = region.isSolidBlockingBlock(p)
      if prev and not cur:
        break search
      prev = cur
      if not (p.y < hi):
        return false
  pos.y = p.y + 1
  true
