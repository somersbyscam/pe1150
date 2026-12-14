import api

proc destruct(self: var AchievementData) {.impl: "achievementdata_destruct".} =
  discard

proc achievementComparisonForSorting(T: typedesc[AchievementData], a: AchievementData, b: AchievementData): bool {.impl: "achievementdata_achievementComparisonForSorting".} =
  if a.unk20 > b.unk20:
    return true
  if zfEq(a.unk20, b.unk20):
    let ia = (int64(a.unk28) shl 32) or int64(uint32(a.unk24))
    let ib = (int64(b.unk28) shl 32) or int64(uint32(b.unk24))
    if ib < ia:
      return true
    if ia == ib:
      var na = 0'i32
      var nb = 0'i32
      discard Util.toInt(a.unk0, na)
      discard Util.toInt(b.unk0, nb)
      if nb < na:
        return true
  false

proc construct(self: var AchievementData, other: AchievementData) {.impl: "achievementdata_construct".} =
  self = other
