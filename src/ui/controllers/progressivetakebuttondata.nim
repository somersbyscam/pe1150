import api

proc construct(self: var ProgressiveTakeButtonData) {.impl: "progressivetakebuttondata_construct".} =
  self.releaseBehavior = ProgressiveTakeReleaseBehavior(0)
  self.collectionName = ""
  self.totalStackCount = 0
  self.collectionIndex = -1
  self.heldTime = 0
  self.unk10 = 0
  self.startHeldTime = 0
  self.startTimeSet = false

proc reset(self: var ProgressiveTakeButtonData) {.impl: "progressivetakebuttondata_reset".} =
  self.releaseBehavior = ProgressiveTakeReleaseBehavior(0)
  self.collectionName = ""
  self.totalStackCount = 0
  self.collectionIndex = -1
  self.heldTime = 0
  self.unk10 = 0
  self.startHeldTime = 0
  self.startTimeSet = false

proc getHoldReleaseBehavior(self: ProgressiveTakeButtonData): ProgressiveTakeReleaseBehavior {.impl: "progressivetakebuttondata_getHoldReleaseBehavior".} =
  self.releaseBehavior

proc setHoldReleaseBehavior(self: var ProgressiveTakeButtonData, behavior: ProgressiveTakeReleaseBehavior) {.impl: "progressivetakebuttondata_setHoldReleaseBehavior".} =
  self.releaseBehavior = behavior

proc getCollectionName(self: ProgressiveTakeButtonData): string {.impl: "progressivetakebuttondata_getCollectionName".} =
  self.collectionName

proc setCollectionName(self: var ProgressiveTakeButtonData, name: string) {.impl: "progressivetakebuttondata_setCollectionName".} =
  self.collectionName = name

proc getTotalStackCount(self: ProgressiveTakeButtonData): int32 {.impl: "progressivetakebuttondata_getTotalStackCount".} =
  self.totalStackCount

proc setTotalStackCount(self: var ProgressiveTakeButtonData, count: int32) {.impl: "progressivetakebuttondata_setTotalStackCount".} =
  self.totalStackCount = count

proc getCollectionIndex(self: ProgressiveTakeButtonData): int32 {.impl: "progressivetakebuttondata_getCollectionIndex".} =
  self.collectionIndex

proc setCollectionIndex(self: var ProgressiveTakeButtonData, index: int32) {.impl: "progressivetakebuttondata_setCollectionIndex".} =
  self.collectionIndex = index

proc getAmountTaken(self: ProgressiveTakeButtonData): int32 {.impl: "progressivetakebuttondata_getAmountTaken".} =
  let total = self.totalStackCount
  let taken = ftoi(float32(total) * (float32(self.heldTime) / float32(total * 10 + 700)))
  if total <= taken: total else: taken

proc getHeldTime(self: ProgressiveTakeButtonData): int32 {.impl: "progressivetakebuttondata_getHeldTime".} =
  self.heldTime

proc calculateHeldTime(self: var ProgressiveTakeButtonData) {.impl: "progressivetakebuttondata_calculateHeldTime".} =
  self.heldTime = getTimeMs() -% self.startHeldTime

proc getStartHeldTime(self: var ProgressiveTakeButtonData): int32 {.impl: "progressivetakebuttondata_getStartHeldTime".} =
  self.startHeldTime

proc setStartHeldTime(self: var ProgressiveTakeButtonData, time: int32) {.impl: "progressivetakebuttondata_setStartHeldTime".} =
  self.startHeldTime = time
  self.startTimeSet = true

proc hasStartTimeSet(self: ProgressiveTakeButtonData): bool {.impl: "progressivetakebuttondata_hasStartTimeSet".} =
  self.startTimeSet
