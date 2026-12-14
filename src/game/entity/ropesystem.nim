import gamemath
import api
import "entitydatautil"

const
  ropeEpsilon = 1.1920928955078125e-07'f32
  ropeBucketLength = 0.949999988079071'f32

proc ropeBox(box: RopeAABB): AABB =
  box.box

proc ropeBlocked(box: RopeAABB): bool =
  box.blocked

proc ropeSet(box: var RopeAABB, bounds: AABB, blocked: bool) =
  box.box = bounds
  box.blocked = blocked

proc blacklistLess(a, b: AABB): bool =
  if zfNe(a.min.x, b.min.x):
    return a.min.x < b.min.x
  if zfNe(a.min.y, b.min.y):
    return a.min.y < b.min.y

  not (a.min.z >= b.min.z)

proc blacklistAdd(self: RopeSystem, box: AABB) =
  var at = 0
  while at < self.blacklist.len and blacklistLess(self.blacklist[at], box):
    inc at
  if at < self.blacklist.len and not blacklistLess(box, self.blacklist[at]):
    return
  self.blacklist.insert(box, at)

proc construct(self: RopeSystem) {.impl: "ropesystem_construct".} =
  self.unk0 = false
  self.points.points = @[]
  self.nodes = @[]
  self.buckets = @[]
  self.waves = @[]
  construct(self.params)
  self.blacklist = @[]
  self.prevStartPin = default(Vec3)
  self.prevEndPin = default(Vec3)
  self.endPinEntity = EntityUniqueID(id: -1)
  self.mutex = 0
  self.tickStartPin = default(Vec3)
  self.tickEndPin = default(Vec3)

proc initialize(self: RopeSystem, params: RopeParams) {.impl: "ropesystem_initialize".} =
  self.params = params
  self.initializePins()

proc initializePins(self: RopeSystem) {.impl: "ropesystem_initializePins".} =
  self.prevStartPin = self.params.startPin
  self.prevEndPin = self.params.endPin
  let dx = self.params.endPin.x - self.params.startPin.x
  let dy = self.params.endPin.y - self.params.startPin.y
  let dz = self.params.endPin.z - self.params.startPin.z
  var length = self.params.unk44
  if zfEq(length, 0'f32):
    length = sqrt(dz * dz + dx * dx + dy * dy) + self.params.unk0[3]
  let count = uint32(ftoi64(length / self.params.unk0[0]) and 0xffffffff)
  self.unkb8 = count
  self.nodes.setLen(int(count))
  self.points.reserve(count)
  self.toCutNode = 0xffffffff'u32
  self.cutNode = 0xffffffff'u32
  self.unkbc = 0
  if count != 0:
    let last = float32(float64(count - 1))
    var i = 0'u32
    while i < count:
      let t = float32(float64(i)) / last
      let x = t * dx + self.params.startPin.x + Vec3.UNIT_Y.x
      let y = t * dy + self.params.startPin.y + Vec3.UNIT_Y.y
      let z = t * dz + self.params.startPin.z + Vec3.UNIT_Y.z
      self.nodes[int(i)].pos = Vec3(x: x, y: y, z: z)
      self.nodes[int(i)].prevPos = Vec3(x: x, y: y, z: z)
      self.nodes[int(i)].frictionAxis = 0xff
      inc i

proc initializePins(self: RopeSystem, startPin: Vec3, endPin: Vec3) {.impl: "ropesystem_initializePinsV2".} =
  self.params.startPin = startPin
  self.params.endPin = endPin
  self.initializePins()

proc updatePins(self: RopeSystem, startPin: Vec3, endPin: Vec3) {.impl: "ropesystem_updatePins".} =
  self.params.startPin = startPin
  self.params.endPin = endPin

proc getPoints(self: RopeSystem): RopePointsRef {.impl: "ropesystem_getPoints".} =
  construct(result, self.points, cast[pointer](addr self.mutex))

proc queueTick(self: RopeSystem, region: BlockSource, system: var RopeSystem) {.impl: "ropesystem_queueTick".} =
  if not RopeSystem.sEnabled:
    return
  let busy = threadAtomicXchg8(addr self.ticking, 1) != 0
  if busy:
    threadMutexLock(addr self.mutex)
    let still = threadAtomicXchg8(addr self.ticking, 1) != 0
    if still:
      self.points.freezeInterpolation()
      threadMutexUnlock(addr self.mutex)
      return
    threadMutexUnlock(addr self.mutex)
  self.cutNode = self.toCutNode
  self.tickStartPin = self.params.startPin
  self.tickEndPin = self.params.endPin
  self.unkd0 = not self.cacheColliders(region)
  self.tickWaves()
  let target = weak(system)
  region.getDimension2().taskGroup.queue(
    proc (): bool {.closure, raises: [].} =
      let rope = target.lock()
      if rope != nil:
        rope.tick()
        discard threadAtomicXchg8(addr rope.ticking, 0)
      true,
    nil, 1, -1)

proc cacheColliders(self: RopeSystem, region: BlockSource): bool {.impl: "ropesystem_cacheColliders".} =
  if (self.params.unk40 and 8) == 0:
    return false
  var any = false
  for i in 0 ..< self.buckets.len:
    if not self.buckets[i].isDirty():
      if not any:
        any = self.buckets[i].boxes.len != 0
    else:
      let size = self.buckets[i].bounds.getBounds()
      if 100'f32 < size.z * size.z + size.x * size.x + size.y * size.y:
        return false
      let found = region.fetchAABBs(self.buckets[i].bounds, true)
      if not any:
        any = found[].len != 0
      self.buckets[i].boxes.setLen(0)
      self.buckets[i].needsFinalizeFlag = true
      for box in found[]:
        var entry: RopeAABB
        ropeSet(entry, box, false)
        self.buckets[i].boxes.add entry
      self.buckets[i].clearDirty()
  any

proc tickWaves(self: RopeSystem) {.impl: "ropesystem_tickWaves".} =
  let count = self.waves.len
  if count == 0:
    return
  let segment = self.params.unk0[0]
  var i = 0
  while true:
    var gone = uint32(self.nodes.len) <= self.waves[i].node
    if not gone:
      let n = int(self.waves[i].node)
      self.nodes[n].pos.x = self.nodes[n].pos.x + self.waves[i].force.x
      self.nodes[n].pos.y = self.nodes[n].pos.y + self.waves[i].force.y
      self.nodes[n].pos.z = self.nodes[n].pos.z + self.waves[i].force.z
    let keep = 1'f32 - self.waves[i].damping
    self.waves[i].force.x = self.waves[i].force.x * keep
    self.waves[i].force.y = self.waves[i].force.y * keep
    self.waves[i].force.z = keep * self.waves[i].force.z
    var travelled = self.waves[i].distance + self.waves[i].speed
    self.waves[i].distance = travelled
    while travelled > segment:
      if self.waves[i].direction == 1:
        gone = self.waves[i].node == 0
        self.waves[i].node = self.waves[i].node - 1
      elif self.waves[i].direction == 0:
        self.waves[i].node = self.waves[i].node + 1
        gone = uint32(self.nodes.len) <= self.waves[i].node
      let rest = self.waves[i].distance - self.params.unk0[0]
      travelled = if 0'f32 < rest: rest else: 0'f32
      self.waves[i].distance = travelled
      if gone:
        break
    if gone:

      self.waves[i] = self.waves[^1]
      self.waves.setLen(self.waves.len - 1)
      return
    inc i
    if not (i < count):
      break

proc tick(self: RopeSystem) {.impl: "ropesystem_tick".} =
  if self.nodes.len == 0:
    return
  if self.cutNode < uint32(self.nodes.len):
    self.unkbc = self.unkbc + 1
  elif (self.params.unk40 and 2) != 0:
    self.resizeRope()
  self.pruneBlacklist()
  discard self.solveCollisions(true)
  self.integrate()
  self.nodes[0].pos = self.tickStartPin
  self.nodes[^1].pos = self.tickEndPin
  self.nodes[0].prevPos = self.nodes[0].pos
  self.nodes[^1].prevPos = self.nodes[^1].pos
  var i = 0'u32
  while i < cast[uint32](self.params.unk38):
    self.solveFrictionConstraints()
    discard self.solveDistanceConstraints3()
    discard self.solveDistanceConstraints1()
    self.nodes[0].pos = self.tickStartPin
    self.nodes[^1].pos = self.tickEndPin
    if not self.unkd0:
      discard self.solveCollisions(false)
    inc i
  self.updateRenderPoints()
  self.prevStartPin = self.tickStartPin
  self.prevEndPin = self.tickEndPin
  self.prepareAABBBuckets()

proc isCut(self: RopeSystem): bool {.impl: "ropesystem_isCut".} =
  self.cutNode < uint32(self.nodes.len)

proc resizeRope(self: RopeSystem) {.impl: "ropesystem_resizeRope".} =
  let count = uint32(self.nodes.len)
  let segment = self.params.unk0[0]
  let dx = self.params.endPin.x - self.params.startPin.x
  let dy = self.params.endPin.y - self.params.startPin.y
  let dz = self.params.endPin.z - self.params.startPin.z
  let slack = (-(float32(float64(count - 1)) * segment) - self.params.unk0[4]) + sqrt(dz * dz + dx * dx + dy * dy)
  if segment <= abs(slack):
    var wanted = cast[uint32](truncToInt(slack / segment)) + count
    if cast[int32](wanted) <= cast[int32](self.unkb8):
      wanted = self.unkb8
    if wanted < count:
      self.nodes.setLen(int(wanted))
    elif count < wanted:
      var x = self.nodes[^1].pos.x
      var y = self.nodes[^1].pos.y
      var z = self.nodes[^1].pos.z
      let stepX = x - self.nodes[^2].pos.x
      let stepY = y - self.nodes[^2].pos.y
      let stepZ = z - self.nodes[^2].pos.z
      while true:
        x = x + stepX
        y = y + stepY
        z = z + stepZ
        self.nodes.add RopeNode(pos: Vec3(x: x, y: y, z: z), prevPos: Vec3(x: x, y: y, z: z), frictionAxis: 0xff)
        if not (uint32(self.nodes.len) < wanted):
          break

proc pruneBlacklist(self: RopeSystem) {.impl: "ropesystem_pruneBlacklist".} =
  var k = 0
  while k < self.blacklist.len:
    var found = false
    var i = 0'u8
    while true:
      found = self.getBucket(i)[].bounds.intersects(self.blacklist[k])
      if found:
        break
      i = i + 1

      if not (i <= uint8(self.buckets.len and 0xff)):
        break
    if found:
      inc k
    else:
      self.blacklist.delete(k)

proc startNewBucketInl(self: RopeSystem, index: uint32, a1: float32): bool =
  var n: uint32
  if a1 >= 0.95'f32:
    n = index + 2
    if n != self.cutNode:
      return true
  else:
    n = self.cutNode
  index + 1 == n

proc solveCollisions(self: RopeSystem, a0: bool): float32 {.impl: "ropesystem_solveCollisions".} =
  result = 0
  if self.buckets.len == 0:
    return
  var bucket = 0'u8
  if self.buckets[0].needsFinalize():
    self.finalizeBucket(self.buckets[0])
  if self.nodes.len == 0:
    return
  var travelled = -self.params.unk0[0]
  var i = 0'u32
  while true:
    var j = 0
    while j < self.buckets[int(bucket)].boxes.len:
      let moved = self.solveCollision(self.nodes[int(i)], self.buckets[int(bucket)].boxes[j])
      if a0 and self.params.unk0[1] < moved:
        self.blacklistAdd(ropeBox(self.buckets[int(bucket)].boxes[j]))
      result = result + moved
      inc j
    if self.startNewBucketInl(i, travelled):
      travelled = -self.params.unk0[0]
      bucket = bucket + 1
      if self.getBucket(bucket)[].needsFinalize():
        self.finalizeBucket(self.buckets[int(bucket)])
    else:
      travelled = travelled + self.params.unk0[0]
    inc i
    if not (i < uint32(self.nodes.len)):
      break

proc integrate(self: RopeSystem) {.impl: "ropesystem_integrate".} =
  var bucket = 0'u8
  discard self.getBucket(0)
  let radius = self.params.unk0[1]
  let nodeBox = initAABB(Vec3(x: -radius, y: -radius, z: -radius), Vec3(x: radius, y: radius, z: radius))
  if self.nodes.len == 0:
    return
  var travelled = -self.params.unk0[0]
  var i = 0'u32
  while true:
    let n = int(i)
    let drag = self.params.unk0[5]
    var motion: Vec3
    motion.x = (self.nodes[n].pos.x - self.nodes[n].prevPos.x) * drag
    motion.z = (self.nodes[n].pos.z - self.nodes[n].prevPos.z) * drag
    let fall = (self.nodes[n].pos.y - self.nodes[n].prevPos.y) * drag + self.params.unk0[2]
    motion.y = fall
    self.nodes[n].frictionAxis = 0xff
    var j = 0
    while j < self.buckets[int(bucket)].boxes.len:
      let clipped = ropeBox(self.buckets[int(bucket)].boxes[j]).clipCollide(nodeBox.cloneMove(self.nodes[n].pos), motion, false, nil)
      if not ropeBlocked(self.buckets[int(bucket)].boxes[j]):
        motion = clipped
      elif motion.y < clipped.y:
        motion.y = clipped.y
      inc j
    if fall < motion.y or motion.y < fall:
      self.nodes[n].frictionAxis = 1
    let x = self.nodes[n].pos.x
    let y = self.nodes[n].pos.y
    let z = self.nodes[n].pos.z
    self.nodes[n].prevPos = Vec3(x: x, y: y, z: z)
    self.nodes[n].pos.x = x + motion.x
    self.nodes[n].pos.y = y + motion.y
    self.nodes[n].pos.z = z + motion.z
    if self.startNewBucketInl(i, travelled):
      travelled = -self.params.unk0[0]
      bucket = bucket + 1
      discard self.getBucket(bucket)
    else:
      travelled = self.params.unk0[0] + travelled
    inc i
    if not (i < uint32(self.nodes.len)):
      break

proc solvePinConstraints(self: RopeSystem) {.impl: "ropesystem_solvePinConstraints".} =
  self.nodes[0].pos = self.tickStartPin
  self.nodes[^1].pos = self.tickEndPin

proc solveFrictionConstraints(self: RopeSystem) {.impl: "ropesystem_solveFrictionConstraints".} =
  if self.buckets.len == 0:
    return
  for i in 0 ..< self.nodes.len:
    let axis = self.nodes[i].frictionAxis
    if axis < 3:
      self.applyFriction1D(self.nodes[i], int32(axis))

proc solveDistanceConstraints3(self: RopeSystem): float32 {.impl: "ropesystem_solveDistanceConstraints3".} =
  result = 0
  let count = uint32(self.nodes.len)
  if not (3'u32 < count):
    return
  let limit = if self.cutNode < count: self.cutNode else: count
  if 2'u32 < limit:
    result = self.solveStartBlocks()
    var k = 3'u32
    while k < limit:
      result = result + self.solveDistanceConstraintBlock(self.nodes[int(k) - 3].pos, self.nodes[int(k) - 2].pos, self.nodes[int(k) - 1].pos, self.nodes[int(k)].pos, self.params.unk0[0])
      inc k
  var k = limit + 3
  while k < uint32(self.nodes.len):
    result = result + self.solveDistanceConstraintBlock(self.nodes[int(k) - 3].pos, self.nodes[int(k) - 2].pos, self.nodes[int(k) - 1].pos, self.nodes[int(k)].pos, self.params.unk0[0])
    inc k
  let total = uint32(self.nodes.len)
  if limit == total or limit < total - 3:
    result = result + self.solveEndBlocks()

proc solveDistanceConstraints1(self: RopeSystem): float32 {.impl: "ropesystem_solveDistanceConstraints1".} =
  result = 0
  let count = uint32(self.nodes.len)
  if not (1'u32 < count):
    return
  let limit = if self.cutNode < count: self.cutNode else: count
  var k = 1'u32
  while k < limit:
    result = self.solveDistanceConstraint(self.nodes[int(k) - 1].pos, self.nodes[int(k)].pos, self.params.unk0[0]) + result
    inc k
  k = limit + 1
  while k < count:
    result = result + self.solveDistanceConstraint(self.nodes[int(k) - 1].pos, self.nodes[int(k)].pos, self.params.unk0[0])
    inc k

proc updateRenderPoints(self: RopeSystem) {.impl: "ropesystem_updateRenderPoints".} =
  threadMutexLock(addr self.mutex)
  self.points.beginRope()
  let count = uint32(self.nodes.len)
  if self.cutNode < count:
    self.pushRange(0, self.cutNode)
    self.unkb4 = self.points.size()
    self.pushRange(self.cutNode, uint32(self.nodes.len))
  else:
    self.pushRange(0, count)
  self.points.endRope()
  threadMutexUnlock(addr self.mutex)

proc prepareAABBBuckets(self: RopeSystem) {.impl: "ropesystem_prepareAABBBuckets".} =
  if (self.params.unk40 and 8) == 0:
    self.buckets.setLen(0)
    return
  var box = initAABB()
  var used = 0'u32
  if self.nodes.len != 0:
    let sx = self.prevStartPin.x - self.tickStartPin.x
    let sy = self.prevStartPin.y - self.tickStartPin.y
    let sz = self.prevStartPin.z - self.tickStartPin.z
    let ex = self.prevEndPin.x - self.tickEndPin.x
    let ey = self.prevEndPin.y - self.tickEndPin.y
    let ez = self.prevEndPin.z - self.tickEndPin.z
    let startSqr = sz * sz + sx * sx + sy * sy
    let movedSqr = maxss(ez * ez + ex * ex + ey * ey, startSqr)
    var speed = sqrt(movedSqr)
    speed = minss(speed, 1'f32)
    var travelled = 0'f32
    var first = true
    var i = 0'u32
    while true:
      let n = int(i)
      if first:
        box.min = self.nodes[n].pos
        box.max = self.nodes[n].pos
        first = false
      else:
        let p = self.nodes[n].pos
        let q = self.nodes[n].prevPos
        box.expand(Vec3(x: (p.x + p.x) - q.x, y: (p.y + p.y) - q.y, z: (p.z + p.z) - q.z))
        if self.startNewBucketInl(i, travelled) or i + 1 == uint32(self.nodes.len):
          let margin = self.params.unk0[1] + self.params.unk0[1] + speed
          box.max.x = box.max.x + margin
          box.max.y = box.max.y + margin
          box.max.z = box.max.z + margin
          box.min.x = box.min.x - margin
          box.min.y = (box.min.y + self.params.unk0[2]) - margin
          box.min.z = box.min.z - margin
          let slot = self.getBucket(uint8(used))
          if not slot[].bounds.contains(box):
            slot[].markDirty()
            slot[].bounds = box.grow(Vec3(x: 0.1'f32, y: 0.1'f32, z: 0.1'f32))
          used = (used + 1) and 0xff
          first = true
          travelled = 0
        else:
          travelled = travelled + self.params.unk0[0]
      inc i
      if not (i < uint32(self.nodes.len)):
        break
  if used < uint32(self.buckets.len):
    self.buckets.setLen(int(used))

proc getBucket(self: RopeSystem, index: uint8): ptr AABBBucket {.impl: "ropesystem_getBucket".} =
  let wanted = int(index) + 1
  if self.buckets.len < wanted:
    let old = self.buckets.len
    self.buckets.setLen(wanted)
    for i in old ..< wanted:
      construct(self.buckets[i])
  addr self.buckets[int(index)]

proc startNewBucket(self: RopeSystem, index: uint32, a1: float32): bool {.impl: "ropesystem_startNewBucket".} =
  var n: uint32
  if not (0.95'f32 > a1):
    n = index + 2
    if n != self.cutNode:
      return true
  else:
    n = self.cutNode
  index + 1 == n

proc solveDistanceConstraintBlock(self: RopeSystem, a0: var Vec3, a1: var Vec3, a2: var Vec3, a3: var Vec3, a4: float32): float32 {.impl: "ropesystem_solveDistanceConstraintBlock".} =
  let x1 = a0.x
  let y1 = a0.y
  let z1 = a0.z
  let x2 = a1.x
  let y2 = a1.y
  let z2 = a1.z
  let ax = x2 - x1
  let az = z2 - z1
  let ay = y2 - y1
  let cx = a3.x - a2.x
  let bx = a2.x - x2
  let cz = a3.z - a2.z
  let bz = a2.z - z2
  let cy = a3.y - a2.y
  let by = a2.y - y2
  let la = sqrt(az * az + ax * ax + ay * ay)
  let lb = sqrt(bz * bz + bx * bx + by * by)
  var nax = 0'f32
  var nay = 0'f32
  var naz = 0'f32
  if ropeEpsilon <= abs(la):
    let inv = 1'f32 / la
    nax = ax * inv
    nay = ay * inv
    naz = inv * az
  let lc = sqrt(cz * cz + cx * cx + cy * cy)
  var nbx = 0'f32
  var nby = 0'f32
  var nbz = 0'f32
  if ropeEpsilon <= abs(lb):
    let inv = 1'f32 / lb
    nbx = bx * inv
    nby = by * inv
    nbz = inv * bz
  var ncx = 0'f32
  var ncy = 0'f32
  var ncz = 0'f32
  if ropeEpsilon <= abs(lc):
    let inv = 1'f32 / lc
    ncx = cx * inv
    ncy = cy * inv
    ncz = inv * cz
  let aa = naz * naz + nax * nax + nay * nay
  let bb = nbz * nbz + nbx * nbx + nby * nby
  let cc = ncz * ncz + ncx * ncx + ncy * ncy
  let dA = float64(aa + aa)
  let dAB = float64(-(nbz * naz + nby * nay + nbx * nax))
  let dB = float64(bb + bb)
  let dC = float64(cc + cc)
  let dCB = dC * dB
  let dBC = float64(-(ncz * nbz + ncy * nby + ncx * nbx))
  let det = (dCB * dA - dC * dAB * dAB) - dBC * dA * dBC
  var head: float32
  var tail: float32
  if 1.1920928955078125e-07 <= abs(det):
    let invDet = 1.0 / det
    let ea = la - a4
    let eb = lb - a4
    let ec = lc - a4
    let m01 = float32(dC * dAB * invDet)
    let m02 = float32(dBC * dAB * invDet)
    let pa = m02 * ec + (float32((dCB - dBC * dBC) * invDet) * ea - eb * m01)
    let m12 = float32(dBC * dA * invDet)
    let pb = (float32(dC * dA * invDet) * eb - m01 * ea) - ec * m12
    let pc = float32((dB * dA - dAB * dAB) * invDet) * ec + (m02 * ea - m12 * eb)
    a0.x = x1 + nax * pa
    a0.y = y1 + nay * pa
    a0.z = z1 + pa * naz
    a1.x = (nbx * pb - nax * pa) + a1.x
    a1.y = (nby * pb - nay * pa) + a1.y
    a1.z = (pb * nbz - pa * naz) + a1.z
    a2.x = (ncx * pc - nbx * pb) + a2.x
    a2.y = (ncy * pc - nby * pb) + a2.y
    a2.z = (pc * ncz - pb * nbz) + a2.z
    a3.x = a3.x - ncx * pc
    a3.y = a3.y - ncy * pc
    a3.z = a3.z - pc * ncz
    tail = abs(eb)
    head = abs(ec) + abs(ea)
  else:
    var dx = x1 - x2
    var dy = y1 - y2
    var dz = z1 - z2
    let length = sqrt(dz * dz + dx * dx + dy * dy)
    var inv: float32
    if ropeEpsilon <= length:
      inv = 1'f32 / length
    else:
      dx = Vec3.UNIT_Y.x
      dy = Vec3.UNIT_Y.y
      dz = Vec3.UNIT_Y.z
      inv = 1'f32

    let push = (inv * self.params.unk0[6]) * (0.5'f32 * (length - a4))
    a0.x = x1 - dx * push
    a0.y = y1 - dy * push
    a0.z = z1 - dz * push
    a1.x = dx * push + a1.x
    a1.y = dy * push + a1.y
    a1.z = dz * push + a1.z
    head = abs(length - a4)
    head = self.solveDistanceConstraint(a1, a2, a4) + head
    tail = self.solveDistanceConstraint(a2, a3, a4)
  head + tail

proc solveDistanceConstraint(self: RopeSystem, a0: var Vec3, a1: var Vec3, a2: float32): float32 {.impl: "ropesystem_solveDistanceConstraint".} =
  var dx = a0.x - a1.x
  var dy = a0.y - a1.y
  var dz = a0.z - a1.z
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  var inv: float32
  if ropeEpsilon <= length:
    inv = 1'f32 / length
  else:
    dx = Vec3.UNIT_Y.x
    dy = Vec3.UNIT_Y.y
    dz = Vec3.UNIT_Y.z
    inv = 1'f32
  let push = 0.5'f32 * (length - a2) * inv * self.params.unk0[6]
  a0.x = a0.x - dx * push
  a0.y = a0.y - dy * push
  a0.z = a0.z - dz * push
  a1.x = dx * push + a1.x
  a1.y = dy * push + a1.y
  a1.z = dz * push + a1.z
  abs(length - a2)

proc propagateDistanceConstraint(self: RopeSystem, a0: Vec3, a1: var Vec3, a2: float32): float32 {.impl: "ropesystem_propagateDistanceConstraint".} =
  var dx = a0.x - a1.x
  var dy = a0.y - a1.y
  var dz = a0.z - a1.z
  let length = sqrt(dz * dz + dx * dx + dy * dy)
  var inv: float32
  if ropeEpsilon <= length:
    inv = 1'f32 / length
  else:
    dx = Vec3.UNIT_Y.x
    dy = Vec3.UNIT_Y.y
    dz = Vec3.UNIT_Y.z
    inv = 1'f32
  let pull = inv * (length - a2)
  a1.x = dx * pull + a1.x
  a1.y = a1.y + dy * pull
  a1.z = a1.z + dz * pull
  abs(length - a2)

proc solveStartBlocks(self: RopeSystem): float32 {.impl: "ropesystem_solveStartBlocks".} =
  let first = self.propagateDistanceConstraint(self.nodes[0].pos, self.nodes[1].pos, self.params.unk0[0])
  self.solveDistanceConstraint(self.nodes[1].pos, self.nodes[2].pos, self.params.unk0[0]) + first

proc solveEndBlocks(self: RopeSystem): float32 {.impl: "ropesystem_solveEndBlocks".} =
  let n = self.nodes.len
  let first = self.solveDistanceConstraint(self.nodes[n - 3].pos, self.nodes[n - 2].pos, self.params.unk0[0])
  self.propagateDistanceConstraint(self.nodes[n - 1].pos, self.nodes[n - 2].pos, self.params.unk0[0]) + first

proc finalizeBucket(self: RopeSystem, bucket: var AABBBucket) {.impl: "ropesystem_finalizeBucket".} =
  var i = 0
  while i < bucket.boxes.len:
    var bounds = ropeBox(bucket.boxes[i])
    var blocked = ropeBlocked(bucket.boxes[i])

    if not (abs((bounds.max.y + -1.5'f32) - bounds.min.y) >= ropeEpsilon):
      bounds.max.y = bounds.min.y + 1'f32
    for listed in self.blacklist:
      if bounds.intersects(listed):
        blocked = true
        break
    ropeSet(bucket.boxes[i], bounds, blocked)
    inc i
  bucket.mergeAABBs()
  bucket.clearNeedsFinalize()

proc applyFriction1D(self: RopeSystem, node: var RopeNode, axis: int32) {.impl: "ropesystem_applyFriction1D".} =
  let x = node.pos.x
  let y = node.pos.y
  let z = node.pos.z
  var dx = x - node.prevPos.x
  var dy = y - node.prevPos.y
  var dz = z - node.prevPos.z
  if axis == 2:
    dz = 0
  elif axis == 1:
    dy = 0
  else:
    dx = 0
  var slide = sqrt(dz * dz + dx * dx + dy * dy)
  if ropeEpsilon < slide:
    let inv = 1'f32 / slide
    slide = minss(slide, self.params.unk0[7])
    node.pos.x = x - dx * inv * slide
    node.pos.y = y - dy * inv * slide
    node.pos.z = z - inv * dz * slide

proc solveCollision(self: RopeSystem, node: var RopeNode, aabb: RopeAABB): float32 {.impl: "ropesystem_solveCollision".} =
  var contact: AABBContactPoint
  contact.normal = Vec3()
  if not aabb.getContactPoint(node.pos, self.params.unk0[1], contact):
    return 0
  let blocked = ropeBlocked(aabb)
  if contact.axis == -1:
    if blocked and not (ropeBucketLength <= contact.normal.y):
      return 0
    node.pos.x = contact.normal.x * contact.depth + node.pos.x
    node.pos.y = contact.normal.y * contact.depth + node.pos.y
    node.pos.z = contact.normal.z * contact.depth + node.pos.z
  else:
    if contact.axis != 1 and blocked:
      return 0
    if contact.axis == 2:
      node.pos.z = node.pos.z + contact.depth
    elif contact.axis == 1:
      node.pos.y = node.pos.y + contact.depth
      node.frictionAxis = 1
    else:
      node.pos.x = node.pos.x + contact.depth
  abs(contact.depth)

proc pushRange(self: RopeSystem, first: uint32, last: uint32) {.impl: "ropesystem_pushRange".} =
  var i = first
  while i < last:
    self.points.pushBack(self.nodes[i].pos)
    inc i

proc cutAtPercent(self: RopeSystem, percent: float32) {.impl: "ropesystem_cutAtPercent".} =
  self.toCutNode = uint32(ftoi64(float32(float64(uint32(self.nodes.len - 1))) * percent) and 0xffffffff)

proc getCutNode(self: RopeSystem): uint32 {.impl: "ropesystem_getCutNode".} =
  self.unkb4

proc isDestroyed(self: RopeSystem): bool {.impl: "ropesystem_isDestroyed".} =
  cast[uint32](self.params.unk3c) < self.unkbc

proc getPins(self: RopeSystem, startPin: var Vec3, endPin: var Vec3) {.impl: "ropesystem_getPins".} =
  startPin = self.params.startPin
  endPin = self.params.endPin

proc storeEndPinEntity(self: RopeSystem, id: EntityUniqueID) {.impl: "ropesystem_storeEndPinEntity".} =
  self.endPinEntity = id

proc getEndPinEntity(self: RopeSystem): EntityUniqueID {.impl: "ropesystem_getEndPinEntity".} =
  self.endPinEntity

proc addWave(self: RopeSystem, wave: RopeWave) {.impl: "ropesystem_addWave".} =
  var w = wave
  if w.direction == 1:
    w.node = uint32(self.nodes.len - 1)
  self.waves.add w
