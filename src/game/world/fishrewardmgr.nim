import api

proc GetPtr(T: typedesc[FishRewardMgr]): ptr FishRewardMgr {.impl: "fishrewardmgr_GetPtr".} =
  if FishRewardMgr.g_fishRewardMgr == nil:
    let manager = create(FishRewardMgr)
    construct(manager[])
    FishRewardMgr.g_fishRewardMgr = manager
  FishRewardMgr.g_fishRewardMgr

proc DeletePtr(T: typedesc[FishRewardMgr]) {.impl: "fishrewardmgr_DeletePtr".} =
  let manager = FishRewardMgr.g_fishRewardMgr
  if manager != nil:
    destruct(manager[])
    dealloc(manager)
    FishRewardMgr.g_fishRewardMgr = nil

proc getTrashList(self: var FishRewardMgr): ptr seq[FishReward] {.impl: "fishrewardmgr_getTrashList".} =
  addr self.trash

proc getTreasureList(self: var FishRewardMgr): ptr seq[FishReward] {.impl: "fishrewardmgr_getTreasureList".} =
  addr self.treasure

proc getFishList(self: var FishRewardMgr): ptr seq[FishReward] {.impl: "fishrewardmgr_getFishList".} =
  addr self.fish

proc construct(self: var FishRewardMgr) {.impl: "fishrewardmgr_construct".} =
  self.trash = @[]
  self.treasure = @[]
  self.fish = @[]
  self.init()

proc addReward(list: var seq[FishReward], item: ItemInstance, weight: int32, damage: float32, enchanted: bool) =
  let reward = newFishReward(item, weight)
  reward.damage = damage
  reward.enchanted = enchanted
  list.add reward

proc init(self: var FishRewardMgr) {.impl: "fishrewardmgr_init".} =
  self.trash.addReward(initItemInstance(Item.mLeggings_leather), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mLeggings_leather), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mLeather), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mBone), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mString), 5, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mFishingRod), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mBowl), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mStick), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mDye_powder, 1, 0), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mRotten_flesh), 10, 0'f32, false)
  self.trash.addReward(initItemInstance(Item.mPotion), 10, 0'f32, false)
  self.treasure.addReward(initItemInstance(Block.mWaterlily), 1, 0'f32, false)
  self.treasure.addReward(initItemInstance(Item.mSaddle), 1, 0'f32, false)
  self.treasure.addReward(initItemInstance(Item.mNameTag), 1, 0'f32, false)
  self.treasure.addReward(initItemInstance(Item.mBow), 1, 0.25'f32, true)
  self.treasure.addReward(initItemInstance(Item.mFishingRod), 1, 0.25'f32, true)
  self.treasure.addReward(initItemInstance(Item.mBook), 1, 0'f32, true)
  self.fish.addReward(initItemInstance(Item.mFish_raw_cod), 60, 0'f32, false)
  self.fish.addReward(initItemInstance(Item.mFish_raw_salmon), 25, 0'f32, false)
  self.fish.addReward(initItemInstance(Item.mFish_raw_clownfish), 2, 0'f32, false)
  self.fish.addReward(initItemInstance(Item.mFish_raw_pufferfish), 13, 0'f32, false)

proc destruct(self: var FishRewardMgr) {.impl: "fishrewardmgr_destruct".} =
  self.fish = @[]
  self.treasure = @[]
  self.trash = @[]
