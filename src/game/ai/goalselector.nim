import api

proc construct(self: var GoalSelectorInternalGoal, priority: int32, goal: Goal) {.impl: "goalselector_construct".} =
  self.goal = goal
  self.priority = priority
  self.used = false
  self.toStart = false

proc construct(self: var GoalSelectorInternalGoal, other: var GoalSelectorInternalGoal) {.impl: "goalselector_constructV2".} =
  self.goal = other.goal
  other.goal = nil
  self.priority = other.priority
  self.used = other.used
  self.toStart = other.toStart

proc destruct(self: var GoalSelectorInternalGoal) {.impl: "goalselector_destruct".} =
  if self.goal != nil:
    self.goal.destruct()
  self.goal = nil

proc getPriority(self: GoalSelectorInternalGoal): int32 {.impl: "goalselector_getPriority".} =
  self.priority

proc setPriority(self: var GoalSelectorInternalGoal, priority: int32) {.impl: "goalselector_setPriority".} =
  self.priority = priority

proc getUsed(self: GoalSelectorInternalGoal): bool {.impl: "goalselector_getUsed".} =
  self.used

proc setUsed(self: var GoalSelectorInternalGoal, used: bool) {.impl: "goalselector_setUsed".} =
  self.used = used

proc getToStart(self: GoalSelectorInternalGoal): bool {.impl: "goalselector_getToStart".} =
  self.toStart

proc setToStart(self: var GoalSelectorInternalGoal, toStart: bool) {.impl: "goalselector_setToStart".} =
  self.toStart = toStart

proc assign(self: var GoalSelectorInternalGoal, other: var GoalSelectorInternalGoal): ptr GoalSelectorInternalGoal {.impl: "goalselector_assign".} =
  let old = self.goal
  self.goal = other.goal
  other.goal = nil
  if old != nil:
    old.destruct()
  self.priority = other.priority
  self.used = other.used
  self.toStart = other.toStart
  addr self

proc addGoal(self: var GoalSelector, priority: int32, goal: Goal) {.impl: "goalselector_addGoal".} =
  self.goals.add GoalSelectorInternalGoal(goal: goal, priority: priority)

proc removeGoal(self: var GoalSelector, goal: Goal) {.impl: "goalselector_removeGoal".} =
  if goal.isNil:
    return
  for i in 0 ..< self.goals.len:
    if self.goals[i].goal == goal:
      goal.destruct()
      self.goals.delete(i)
      return

proc clearGoals(self: var GoalSelector) {.impl: "goalselector_clearGoals".} =
  for g in self.goals.mitems:
    if g.goal != nil:
      g.goal.destruct()
    g.goal = nil
  self.goals.setLen(0)

proc tick(self: var GoalSelector) {.impl: "goalselector_tick".} =
  let n = self.goals.len
  for i in 0 ..< n:
    if self.goals[i].used:
      if not self.canUseInSystem(self.goals[i]) or not self.goals[i].goal.canContinueToUse():
        self.goals[i].goal.stop()
        self.goals[i].used = false
    else:
      if self.canUseInSystem(self.goals[i]) and self.goals[i].goal.canUse():
        self.goals[i].used = true
        self.goals[i].toStart = true
  if n == 0:
    return
  for i in 0 ..< self.goals.len:
    if self.goals[i].toStart:
      self.goals[i].goal.start()
      self.goals[i].toStart = false
    if self.goals[i].used:
      self.goals[i].goal.tick()

proc canUseInSystem(self: var GoalSelector, goal: var GoalSelectorInternalGoal): bool {.impl: "goalselector_canUseInSystem".} =
  let g = addr goal
  for i in 0 ..< self.goals.len:
    let o = addr self.goals[i]
    if g != o and o.used:
      if g.priority < o.priority:
        if not o.goal.canInterrupt():
          return false
      else:
        if (o.goal.getRequiredControlFlags() and g.goal.getRequiredControlFlags()) != 0:
          return false
  true

proc stopGoals(self: var GoalSelector) {.impl: "goalselector_stopGoals".} =
  for g in self.goals.mitems:
    if g.used:
      g.goal.stop()
      g.used = false

proc canCoExist(self: var GoalSelector, a: var GoalSelectorInternalGoal, b: var GoalSelectorInternalGoal): bool {.impl: "goalselector_canCoExist".} =
  (a.goal.getRequiredControlFlags() and b.goal.getRequiredControlFlags()) == 0

proc buildDebugInfo(self: GoalSelector, info: var string) {.impl: "goalselector_buildDebugInfo".} =
  var count = 0
  for g in self.goals:
    if g.used:
      if count > 0:
        info.add ", "
      g.goal.appendDebugInfo(info)
      inc count

proc onPlayerDimensionChanged(self: var GoalSelector, player: Player, dimension: DimensionId) {.impl: "goalselector_onPlayerDimensionChanged".} =
  for g in self.goals:
    g.goal.onPlayerDimensionChanged(player, dimension)
