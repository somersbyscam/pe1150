import api
import game/achievements/goals
import game/achievements/storage
import game/achievements/rules

{.push raises: [].}

const
  storeFileName = "local_achievements.txt"

  achOpenInventory* = achIndexOf("openInventory")
  achMineWood* = achIndexOf("mineWood")
  achBuildWorkBench* = achIndexOf("buildWorkBench")
  achBuildPickaxe* = achIndexOf("buildPickaxe")
  achBuildFurnace* = achIndexOf("buildFurnace")
  achAcquireIron* = achIndexOf("acquireIron")
  achBuildHoe* = achIndexOf("buildHoe")
  achMakeBread* = achIndexOf("makeBread")
  achBakeCake* = achIndexOf("bakeCake")
  achBuildBetterPickaxe* = achIndexOf("buildBetterPickaxe")
  achCookFish* = achIndexOf("cookFish")
  achOnARail* = achIndexOf("onARail")
  achBuildSword* = achIndexOf("buildSword")
  achKillEnemy* = achIndexOf("killEnemy")
  achKillCow* = achIndexOf("killCow")
  achFlyPig* = achIndexOf("flyPig")
  achSnipeSkeleton* = achIndexOf("snipeSkeleton")
  achDiamonds* = achIndexOf("diamonds")
  achDiamondsToYou* = achIndexOf("diamondsToYou")
  achPortal* = achIndexOf("portal")
  achGhast* = achIndexOf("ghast")
  achBlazeRod* = achIndexOf("blaze_rod")
  achPotion* = achIndexOf("potion")
  achTheEnd* = achIndexOf("theEnd")
  achTheEnd2* = achIndexOf("theEnd2")
  achEnchantments* = achIndexOf("enchantments")
  achOverkill* = achIndexOf("overkill")
  achBookcase* = achIndexOf("bookcase")
  achBreedCow* = achIndexOf("breedCow")
  achSpawnWither* = achIndexOf("spawnWither")
  achKillWither* = achIndexOf("killWither")
  achFullBeacon* = achIndexOf("fullBeacon")
  achExploreAllBiomes* = achIndexOf("exploreAllBiomes")
  achOverpowered* = achIndexOf("overpowered")

var
  achievementsActive* = false
  achievementsStore*: AchStore
  achievementVersion* = 0
  storePath = ""

proc saveStore() =
  if storePath.len == 0:
    return
  let text = serialize(achievementsStore)
  var bytes = newSeq[uint8](text.len)
  for i in 0 ..< text.len:
    bytes[i] = uint8(ord(text[i]))
  let temp = storePath & ".new"
  if McFile.writeFileData(temp, 0'u64, uint64(bytes.len), bytes, "w"):
    if McFile.exists(storePath):
      discard McFile.deleteFile(storePath)
    if McFile.rename(temp, storePath):
      return
  discard McFile.writeFileData(storePath, 0'u64, uint64(bytes.len), bytes, "w")

proc loadStore(path: string): AchStore =
  if not McFile.exists(path):
    return
  let size = McFile.getFileSize(path)
  if size <= 0 or size > 65536:
    return
  var data: seq[uint8]
  if McFile.getFileData(path, 0'u64, uint64(size), data) <= 0:
    return
  var text = newStringOfCap(data.len)
  for b in data:
    text.add char(b)
  parse(text)

proc achievementsStart*(settingsPath: string) =
  storePath = settingsPath & "/" & storeFileName
  achievementsStore = loadStore(storePath)
  achievementsActive = true

proc localAchievementsVisible*(trial: bool): bool =
  achStartButtonShown(achievementsActive, trial)

proc localAchievementsVisible*(xbl, trial: bool): bool =
  achPauseButtonShown(achievementsActive, xbl, trial)

proc achievementsWorldAllows*(level: Level): bool =
  if level == nil:
    return false
  let data = level.getLevelData()
  if data == nil:
    return false
  not data.achievementsWillBeDisabledOnLoad()

proc toastData(index: int): string =
  "{\"item_id_aux\":" & $achItemIdAux(index) & ",\"special\":" & (if achDefs[index].special: "true" else: "false") & "}"

proc unlockLocal(player: LocalPlayer, index: int) =
  if not achievementsStore.unlock(index):
    return
  inc achievementVersion
  saveStore()
  let client = player.clientInstance
  if client == nil:
    return
  let toasts = client.getToastManager()
  if toasts == nil:
    return
  toasts[].pushToast(ToastMessageType(0), I18n.get("achievement.get"), I18n.get(achNameKey(index)), toastData(index))

proc achievementsGrant*(player: Player, index: int) =
  if not achievementsActive or player == nil or index < 0 or index >= achCount:
    return
  let level = player.getLevel()
  if not achievementsWorldAllows(level):
    return
  if player.isLocalPlayer():
    unlockLocal(LocalPlayer(player), index)
  elif not level.isClientSide():
    player.sendEventPacket(newEventPacket(player, MinecraftEventingAchievementIds(achNetId(index)), true))

proc achievementsOnEventPacket*(player: Player, id: int32) =
  let index = achIndexOfNet(id)
  if not achievementsActive or index < 0 or player == nil or not player.isLocalPlayer():
    return
  if achievementsWorldAllows(player.getLevel()):
    unlockLocal(LocalPlayer(player), index)

proc hasItem(stack: ItemInstance): bool =
  stack.valid and stack.item != nil and stack.count > 0

proc isBlockItem(stack: ItemInstance, blk: Block): bool =
  hasItem(stack) and blk != nil and stack.getId() == int32(blk.blockId.value)

proc isItem(stack: ItemInstance, item: Item): bool =
  hasItem(stack) and item != nil and stack.item == item

proc isPickaxe(stack: ItemInstance): bool =
  stack.isItem(Item.mPickAxe_wood) or stack.isItem(Item.mPickAxe_stone) or stack.isItem(Item.mPickAxe_iron) or
    stack.isItem(Item.mPickAxe_diamond) or stack.isItem(Item.mPickAxe_gold)

proc isHoe(stack: ItemInstance): bool =
  stack.isItem(Item.mHoe_wood) or stack.isItem(Item.mHoe_stone) or stack.isItem(Item.mHoe_iron) or
    stack.isItem(Item.mHoe_diamond) or stack.isItem(Item.mHoe_gold)

proc isSword(stack: ItemInstance): bool =
  stack.isItem(Item.mSword_wood) or stack.isItem(Item.mSword_stone) or stack.isItem(Item.mSword_iron) or
    stack.isItem(Item.mSword_diamond) or stack.isItem(Item.mSword_gold)

proc achievementsOnItemAcquired*(player: Player, stack: ItemInstance) =
  if not achievementsActive or not hasItem(stack):
    return
  if isBlockItem(stack, Block.mLog) or isBlockItem(stack, Block.mLog2):
    achievementsGrant(player, achMineWood)
  if stack.isItem(Item.mLeather):
    achievementsGrant(player, achKillCow)
  if stack.isItem(Item.mDiamond):
    achievementsGrant(player, achDiamonds)
  if stack.isItem(Item.mBlazeRod):
    achievementsGrant(player, achBlazeRod)

proc achievementsOnItemCrafted*(player: Player, stack: ItemInstance) =
  if not achievementsActive or not hasItem(stack):
    return
  if isBlockItem(stack, Block.mWorkBench):
    achievementsGrant(player, achBuildWorkBench)
  if isPickaxe(stack):
    achievementsGrant(player, achBuildPickaxe)
    if not stack.isItem(Item.mPickAxe_wood):
      achievementsGrant(player, achBuildBetterPickaxe)
  if isBlockItem(stack, Block.mFurnace):
    achievementsGrant(player, achBuildFurnace)
  if isHoe(stack):
    achievementsGrant(player, achBuildHoe)
  if stack.isItem(Item.mBread):
    achievementsGrant(player, achMakeBread)
  if stack.isItem(Item.mCake):
    achievementsGrant(player, achBakeCake)
  if isSword(stack):
    achievementsGrant(player, achBuildSword)
  if isBlockItem(stack, Block.mEnchantingTable):
    achievementsGrant(player, achEnchantments)
  if isBlockItem(stack, Block.mBookshelf):
    achievementsGrant(player, achBookcase)
  if stack.isItem(Item.mApple_enchanted):
    achievementsGrant(player, achOverpowered)

proc achievementsOnItemSmelted*(player: Player, stack: ItemInstance) =
  if not achievementsActive or not hasItem(stack):
    return
  if stack.isItem(Item.mIronIngot):
    achievementsGrant(player, achAcquireIron)
  if stack.isItem(Item.mFish_cooked_cod) or stack.isItem(Item.mFish_cooked_salmon):
    achievementsGrant(player, achCookFish)

proc achievementsOnPotionBrewed*(player: Player, stack: ItemInstance) =
  if achievementsActive and hasItem(stack):
    achievementsGrant(player, achPotion)

proc achievementsOnMobKilled*(player: Player, victim: Mob) =
  if achievementsActive and victim != nil and victim.hasCategory(EntityCategory(monsterCategory)):
    achievementsGrant(player, achKillEnemy)

proc achievementsOnBossKilled*(player: Player, bossLegacyId: int32) =
  if bossLegacyId == witherLegacyId:
    achievementsGrant(player, achKillWither)
  elif bossLegacyId == dragonLegacyId:
    achievementsGrant(player, achTheEnd2)

proc achievementsOnPortalBuilt*(player: Player) =
  achievementsGrant(player, achPortal)

proc achievementsOnPortalUsed*(player: Player, entered: DimensionId) =
  if int32(entered) == endDimension:
    achievementsGrant(player, achTheEnd)

proc achievementsOnTravelled*(player: Player, biomeId: int32) =
  if not achievementsActive or player == nil or not player.isLocalPlayer() or not achievementsWorldAllows(player.getLevel()):
    return
  if achievementsStore.addBiome(biomeKey(biomeId)):
    inc achievementVersion
    saveStore()
  if biomesEnough(achievementsStore):
    achievementsGrant(player, achExploreAllBiomes)

proc achievementsOnMobPickup*(mob: Mob, item: ItemEntity) =
  if not achievementsActive or mob == nil or item == nil or not item.item.isItem(Item.mDiamond):
    return
  let thrower = mob.getLevel().getPlayer(item.getSourceUniqueID())
  if thrower != nil:
    achievementsGrant(thrower, achDiamondsToYou)

{.pop.}
