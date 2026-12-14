import api

proc timerRange(self: TimerComponent): uint32 =
  result = 1
  if self.maxTime -% self.minTime != 0 and self.minTime <= self.maxTime:
    result = cast[uint32](self.maxTime -% self.minTime)

proc rollInterval(self: var TimerComponent): int32 =
  let range = self.timerRange()
  var r = 0'u32
  if range != 0:
    r = self.entity.random.genrand_int32() mod range
  cast[int32](cast[uint32](self.minTime) + r)

proc construct(self: var TimerComponent, entity: Entity) {.impl: "timercomponent_construct".} =
  self.entity = entity
  self.looping = true
  self.hasExecuted = false
  self.randomInterval = true
  self.countTime = 0
  self.fixedTime = 0
  self.minTime = 0
  self.maxTime = 1

proc initFromDefinition(self: var TimerComponent) {.impl: "timercomponent_initFromDefinition".} =
  let d = self.entity.description.timer
  self.hasExecuted = false
  self.looping = d.looping
  self.randomInterval = d.randomInterval
  self.minTime = ftoi(d.time.min * 20'f32)
  self.maxTime = ftoi(20'f32 * d.time.max)
  if not self.randomInterval:
    self.fixedTime = self.rollInterval()
    self.countTime = self.fixedTime
  else:
    self.countTime = self.rollInterval()

proc restartTimer(self: var TimerComponent) {.impl: "timercomponent_restartTimer".} =
  if not self.randomInterval:
    self.countTime = self.fixedTime
  else:
    self.countTime = self.rollInterval()

proc tick(self: var TimerComponent) {.impl: "timercomponent_tick".} =
  if not self.hasExecuted or self.looping:
    let t = self.countTime
    self.countTime = t -% 1
    if t < 2:
      self.hasExecuted = true
      self.restartTimer()
      var params: VariantParameterList
      self.entity.initParams(params)
      let description = self.entity.description
      discard description[].executeTrigger(self.entity, description.timer.timeDownEvent, params)

proc addAdditionalSaveData(self: var TimerComponent, tag: CompoundTag) {.impl: "timercomponent_addAdditionalSaveData".} =
  tag.putInt("CountTime", self.countTime)
  tag.putBoolean("HasExecuted", self.hasExecuted)

proc readAdditionalSaveData(self: var TimerComponent, tag: CompoundTag) {.impl: "timercomponent_readAdditionalSaveData".} =
  if tag.contains("CountTime"):
    self.countTime = tag.getInt("CountTime")
    if self.maxTime < self.countTime:
      self.countTime = self.maxTime
  if tag.contains("HasExecuted"):
    self.hasExecuted = tag.getBoolean("HasExecuted")
