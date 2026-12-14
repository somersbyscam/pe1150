import api, structurestypes

proc construct(self: var MineshaftData, isMesa: bool) {.impl: "mineshaftdata_construct".} =
  let data = if isMesa: 5'u8 else: 0'u8
  self.plankId = bid(mWoodPlanks)
  self.plankData = data
  self.fenceId = bid(mFence)
  self.fenceData = data
  self.unk04 = if isMesa: 0.5'f32 else: 1.0'f32
