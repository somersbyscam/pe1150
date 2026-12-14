import api

const
  maxUpdateTime = 0.25'f32
  sampleTime = 0.05000000074505806'f32
  sampleRate = 20.0'f32
  maxStepTime = 0.009999999776482582'f32
  frictionForce = 200.0'f32
  endSpring = 300.0'f32
  endDamper = -34.64101791381836'f32
  targetSpring = 1000.0'f32
  targetDamper = 63.24555206298828'f32
  maxVelocity = 2000.0'f32
  minVelocity = -2000.0'f32

proc accumulate(self: var ScrollbarDynamicsTargetPosDeltaSim, delta: float32, dt: float32, whole: bool): float32 =
  var elapsed = sampleTime
  var previous, current: float32
  if whole:
    previous = self.unkc
    current = delta
    self.unk8 = previous
    self.unkc = current
    self.unk4 = sampleTime
  else:
    elapsed = self.unk4 + dt
    if not (elapsed > sampleTime):
      self.unk0 = delta + self.unk0
      self.unk4 = elapsed
      previous = self.unk8
      current = self.unkc
    else:
      var share = sampleTime - self.unk4
      elapsed = dt - share
      share = share * sampleRate
      let rest = (1.0'f32 - share) * delta
      current = share * delta + self.unk0
      previous = self.unkc
      self.unk8 = previous
      self.unkc = current
      self.unk0 = rest
      self.unk4 = elapsed
  let fraction = elapsed * sampleRate
  result = ((1.0'f32 - fraction) * previous + current * fraction) * sampleRate

proc frictionTerm(velocity: float32, dt: float32): float32 =
  let speed = abs(velocity)
  result = frictionForce
  if dt * frictionForce > speed:
    result = speed / dt
  if (cast[uint32](velocity) and 0x80000000'u32) == 0:
    result = -result

proc outsideRange(self: ScrollbarDynamics, pos: float32): bool =
  not (pos >= self.minRange) or pos > self.maxRange

proc clampVelocity(velocity: float32): float32 =
  if maxVelocity < velocity:
    maxVelocity
  elif velocity > minVelocity:
    velocity
  else:
    minVelocity

proc takeFlick(self: var ScrollbarDynamics, velocity: float32) =
  var chosen = velocity
  if self.unk3c:
    let flick = self.deltaSim.getMaxDeltaPos()
    let pick = if flick >= 0.0'f32: flick > velocity else: not (flick >= velocity)
    if pick:
      chosen = flick
    self.velocity = chosen
    self.deltaSim = ScrollbarDynamicsTargetPosDeltaSim()
    self.unk3c = false
  self.unk20 = chosen
  self.targetPosDelta = 0

proc getCurrentPos(self: ScrollbarDynamics): float32 {.impl: "scrollbardynamics_getCurrentPos".} = self.currentPos

proc getLastPos(self: var ScrollbarDynamics): float32 {.impl: "scrollbardynamics_getLastPos".} = self.lastPos

proc update(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_update".} =
  let time = if maxUpdateTime < dt: maxUpdateTime else: dt
  let sampled = self.deltaSim.accumulate(self.targetPosDelta, time, time >= sampleTime)
  self.unk1c = sampled * time + self.unk1c
  self.takeFlick(sampled)
  if time > 0.0'f32:
    let low = self.minRange - self.maxDisplacementPastMinMax
    let high = self.maxDisplacementPastMinMax + self.maxRange
    let targetVelocity = self.unk20
    let targetPos = self.unk1c
    var pos = self.currentPos
    var velocity = self.velocity
    var force = 0.0'f32
    var remaining = time
    while remaining > 0.0'f32:
      let step = if remaining < maxStepTime: remaining else: maxStepTime
      force = 0.0'f32
      if pos >= self.minRange and not (pos > self.maxRange):
        force = frictionTerm(velocity, step)
      if self.outsideRange(pos):
        let target = if pos < self.minRange: self.minRange else: self.maxRange
        force = force + (target - pos) * endSpring
        force = force + velocity * endDamper
      if self.targetPointActive:
        force = (targetVelocity - velocity) * targetDamper + force + (targetPos - pos) * targetSpring
      velocity = force * step + velocity
      pos = step * velocity + pos
      velocity = clampVelocity(velocity)
      if pos >= low:
        if pos > high:
          velocity = if velocity < 0.0'f32: velocity else: 0.0'f32
          pos = high
      else:
        velocity = if velocity > 0.0'f32: velocity else: 0.0'f32
        pos = low
      remaining = remaining + -maxStepTime
    self.acceleration = force
    self.currentPos = pos
    self.velocity = velocity
  if not self.targetPointActive:
    self.unk1c = self.currentPos
  self.lastPos = self.currentPos

proc applyTargetDeltaAndFlicks(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_applyTargetDeltaAndFlicks".} =
  let sampled = self.deltaSim.accumulateDeltaPos(self.targetPosDelta, dt)
  self.unk1c = dt * sampled + self.unk1c
  self.takeFlick(sampled)

proc computeForces(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_computeForces".} =
  self.acceleration = 0
  var force = 0.0'f32
  if self.currentPos >= self.minRange and not (self.currentPos > self.maxRange):
    force = frictionTerm(self.velocity, dt)
    self.acceleration = force
  if self.outsideRange(self.currentPos):
    let target = if not (self.currentPos >= self.minRange): self.minRange else: self.maxRange
    force = (target - self.currentPos) * endSpring + force
    force = self.velocity * endDamper + force
    self.acceleration = force
  if self.targetPointActive:
    force = force + (self.unk1c - self.currentPos) * targetSpring
    self.acceleration = (self.unk20 - self.velocity) * targetDamper + force

proc integrate(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_integrate".} =
  let velocity = self.acceleration * dt + self.velocity
  self.currentPos = dt * velocity + self.currentPos
  self.velocity = clampVelocity(velocity)

proc applyConstraints(self: var ScrollbarDynamics) {.impl: "scrollbardynamics_applyConstraints".} =
  let low = self.minRange - self.maxDisplacementPastMinMax
  if low > self.currentPos:
    self.velocity = if 0.0'f32 > self.velocity: 0.0'f32 else: self.velocity
    self.currentPos = low
    return
  let high = self.maxDisplacementPastMinMax + self.maxRange
  if self.currentPos > high:
    self.velocity = if 0.0'f32 < self.velocity: 0.0'f32 else: self.velocity
    self.currentPos = high

proc setMinMaxRange(self: var ScrollbarDynamics, minRange: float32, maxRange: float32) {.impl: "scrollbardynamics_setMinMaxRange".} =
  self.minRange = minRange
  self.maxRange = maxRange

proc setMaxDisplacementPastMinMax(self: var ScrollbarDynamics, value: float32) {.impl: "scrollbardynamics_setMaxDisplacementPastMinMax".} = self.maxDisplacementPastMinMax = value

proc setPos(self: var ScrollbarDynamics, pos: float32) {.impl: "scrollbardynamics_setPos".} =
  self.currentPos = pos
  self.unk1c = pos
  self.velocity = 0
  self.unk20 = 0

proc adjustTargetPos(self: var ScrollbarDynamics, delta: float32) {.impl: "scrollbardynamics_adjustTargetPos".} =
  self.targetPosDelta += delta
  self.targetPointMoved += abs(delta)

proc setTargetPointActive(self: var ScrollbarDynamics, active: bool) {.impl: "scrollbardynamics_setTargetPointActive".} =
  if active != self.targetPointActive:
    if active:
      self.unk20 = 0
      self.targetPosDelta = 0
      self.deltaSim = ScrollbarDynamicsTargetPosDeltaSim()
      self.targetPointMoved = 0
    else:
      self.unk3c = true
  self.targetPointActive = active

proc reset(self: var ScrollbarDynamicsTargetPosDeltaSim) {.impl: "scrollbardynamics_reset".} = self = ScrollbarDynamicsTargetPosDeltaSim()

proc targetPointMovedDistance(self: var ScrollbarDynamics): float32 {.impl: "scrollbardynamics_targetPointMovedDistance".} = self.targetPointMoved

proc isMoving(self: var ScrollbarDynamics): bool {.impl: "scrollbardynamics_isMoving".} = abs(self.velocity) > 1.0'f32

proc getMaxRange(self: ScrollbarDynamics): float32 {.impl: "scrollbardynamics_getMaxRange".} = self.maxRange

proc applyCoulombFriction(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_applyCoulombFriction".} =
  if self.currentPos >= self.minRange and not (self.currentPos > self.maxRange):
    self.acceleration = frictionTerm(self.velocity, dt) + self.acceleration

proc applyEndSpringDamper(self: var ScrollbarDynamics) {.impl: "scrollbardynamics_applyEndSpringDamper".} =
  if self.outsideRange(self.currentPos):
    let target = if not (self.currentPos >= self.minRange): self.minRange else: self.maxRange
    let force = (target - self.currentPos) * endSpring + self.acceleration
    self.acceleration = self.velocity * endDamper + force

proc applyTargetPosSpringDamper(self: var ScrollbarDynamics, dt: float32) {.impl: "scrollbardynamics_applyTargetPosSpringDamper".} =
  let force = (self.unk1c - self.currentPos) * targetSpring + self.acceleration
  self.acceleration = (self.unk20 - self.velocity) * targetDamper + force

proc accumulateDeltaPos(self: var ScrollbarDynamicsTargetPosDeltaSim, delta: float32, dt: float32): float32 {.impl: "scrollbardynamics_accumulateDeltaPos".} =
  self.accumulate(delta, dt, not (sampleTime > dt))

proc getMaxDeltaPos(self: var ScrollbarDynamicsTargetPosDeltaSim): float32 {.impl: "scrollbardynamics_getMaxDeltaPos".} = self.unkc * 20.0'f32
