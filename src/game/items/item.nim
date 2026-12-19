import std/[strutils, tables]
import api, itemctors, itemutil
import game/components/componentstypes
import core/util/jsontext

staticinit 1045:

  construct(Item.mRandom)

proc destruct(self: Item) {.impl: "item_destruct".} =
  self.cameraComponent = nil
  self.seedComponent = nil
  self.foodComponent = nil

proc setUseAnimation(self: Item, anim: UseAnimation): Item {.impl: "item_setUseAnimation".} =
  self.useAnimation = anim
  self

proc setMaxUseDuration(self: Item, duration: int32): Item {.impl: "item_setMaxUseDuration".} =
  self.maxUseDuration = duration
  self

proc setExplodable(self: Item, v: bool): Item {.impl: "item_setExplodable".} =
  self.explodable = v
  self

proc setIsGlint(self: Item, v: bool): Item {.impl: "item_setIsGlint".} =
  self.glint = v
  self

proc setShouldDespawn(self: Item, v: bool): Item {.impl: "item_setShouldDespawn".} =
  self.shouldDespawn = v
  self

proc isLiquidClipItem(self: Item, aux: int32): bool {.impl: "item_isLiquidClipItem".} = false

proc requiresInteract(self: Item): bool {.impl: "item_requiresInteract".} = false

proc isValidAuxValue(self: Item, aux: int32): bool {.impl: "item_isValidAuxValue".} = true

proc uniqueAuxValues(self: Item): bool {.impl: "item_uniqueAuxValues".} = false

proc getAnimationFrameFor(self: Item, mob: Mob): int32 {.impl: "item_getAnimationFrameFor".} = 0

proc isEmissive(self: Item, aux: int32): bool {.impl: "item_isEmissive".} = false

proc getIconYOffset(self: Item): int32 {.impl: "item_getIconYOffset".} = 0

proc isValidRepairItem(self: Item, source: ItemInstance, repair: ItemInstance): bool {.impl: "item_isValidRepairItem".} = false

proc getColor(self: Item, inst: ItemInstance): Color {.impl: "item_getColor".} =
  Color.WHITE

proc isTintable(self: Item): bool {.impl: "item_isTintable".} = false

proc getTierItem(self: ItemTier): ItemInstance {.impl: "item_getTierItem".} =
  case self.level
  of 0:
    if zfEq(2.0'f32, self.speed):
      initItemInstance(Block.mWoodPlanks)
    else:
      initItemInstance(Item.mGoldIngot)
  of 1: initItemInstance(Block.mStone)
  of 2: initItemInstance(Item.mIronIngot)
  of 3: initItemInstance(Item.mDiamond)
  else: initItemInstance()

proc setTextureAtlas(T: typedesc[Item], atlas: TextureAtlas) {.impl: "item_setTextureAtlas".} =
  Item.mItemTextureAtlas = atlas

proc initServer(self: Item, data: var JsonValue): int32 {.impl: "item_initServer".} =
  if data.isObject():
    let blk = Block.lookupByName(data["block"].asString(""), true)
    if blk == nil:
      self.blockId = BlockID.AIR
    else:
      self.blockId = blk.blockId
    self.maxDamage = cast[int16](uint16(data["max_damage"].asInt(0) and 0xffff))
    self.handEquipped = data["hand_equipped"].asBool(false)
    self.stackedByData = data["stacked_by_data"].asBool(false)
    self.glint = data["foil"].asBool(false)
    self.maxUseDuration = data["use_duration"].asInt(0)
    self.maxStackSize = uint8(data["max_stack_size"].asInt(0x40) and 0xff)
    self.foodComponent = nil
    if not data["food"].isNull():
      var food = new(FoodItemComponent)
      food[] = initFoodItemComponent(self)
      if food[].init(data["food"]):
        self.foodComponent = food
    self.seedComponent = nil
    if not data["seed"].isNull():
      var seed = new(SeedItemComponent)
      seed[] = initSeedItemComponent(self)
      if seed[].init(data["seed"]):
        self.seedComponent = seed
    var camera: CameraItemComponent = nil
    if not data["camera"].isNull():
      camera = newCameraItemComponent(self)
      if not camera.init(data["camera"]):
        camera = nil
    self.cameraComponent = camera
  1

proc itemVarientFromString(name: string): int32 =
  case Util.toLower(name)
  of "wood": 0
  of "stone": 1
  of "iron": 2
  of "gold": 3
  of "diamond": 4
  else: 0

proc creativeItemCategoryFromString(name: string): CreativeItemCategory =
  case Util.toLower(name)
  of "all": CreativeItemCategory(0)
  of "buildingblocks": CreativeItemCategory(1)
  of "decorations": CreativeItemCategory(2)
  of "tools": CreativeItemCategory(3)
  of "miscellaneous": CreativeItemCategory(4)
  of "itemcommandonly": CreativeItemCategory(5)
  of "none": CreativeItemCategory(6)
  else: CreativeItemCategory(0)

proc useAnimationFromString(name: string): UseAnimation =
  case Util.toLower(name)
  of "none": UseAnimation(0)
  of "eat": UseAnimation(1)
  of "drink": UseAnimation(2)
  of "block": UseAnimation(3)
  of "bow": UseAnimation(4)
  of "camera": UseAnimation(5)
  else: UseAnimation(0)

proc initClient(self: Item, data: var JsonValue, clientData: var JsonValue): int32 {.impl: "item_initClient".} =
  if not data.isObject():
    return 1
  let iconName = data["icon"].asString("")
  let variant = itemVarientFromString(data["icon_varient"].asString(""))
  if iconName.len != 0:
    self.icon = firstUv(Item.getTextureItem(iconName)[], variant)
  let atlasName = data["icon_atlas"].asString("")
  if atlasName.len != 0:
    self.atlasItem = Item.getTextureItem(atlasName)
  let category = data["category"].asString("")
  if category.len != 0:
    self.category = creativeItemCategoryFromString(category)
  let animation = data["use_animation"].asString("")
  if animation.len != 0:
    self.useAnimation = useAnimationFromString(animation)
  let color = data["hover_text_color"].asString("")
  if color.len != 0:

    self.hoverTextColorFormat = ColorFormat.FromString(color)
  let offsets = data["render_offsets"].asString("")
  self.unk44 = false
  if not clientData.isNull() and offsets.len != 0:
    var entry = clientData[offsets]
    if entry.isNull():
      JsonUtil.errorMessage("Item referenced render_offset" & offsets & " that doesn't exist in items_offset_client.json")
    else:
      self.unk44 = true
      var position = Vec3(x: self.unk48, y: self.unk4c, z: self.unk50)
      let positionJson = entry["VR_hand_controller_position_adjust"]
      if positionJson.isNull():
        position = Vec3(x: 0.0, y: 0.0, z: 0.0)
      else:
        discard jsonParseVec3(positionJson, position)
      self.unk48 = position.x
      self.unk4c = position.y
      self.unk50 = position.z
      var rotation = Vec3(x: self.unk54, y: self.unk58, z: self.unk5c)
      let rotationJson = entry["VR_hand_controller_rotation_adjust"]
      if rotationJson.isNull():
        rotation = Vec3(x: 0.0, y: 0.0, z: 0.0)
      else:
        discard jsonParseVec3(rotationJson, rotation)
      self.unk54 = rotation.x
      self.unk58 = rotation.y
      self.unk5c = rotation.z
      let scale = entry["VR_hand_controller_scale"]
      if scale.isNull():
        self.unk60 = 1.0'f32
      else:
        discard jsonParseFloat(scale, self.unk60)
  1

proc registerItemObj(item: Item): Item =
  Item.mItems[item.id] = item
  Item.mItemLookupMap[Util.toLower(item.name)] = item
  item

proc registerItems(T: typedesc[Item]) {.impl: "item_registerItems".} =
  Item.mApple = registerItemObj(newItem("apple", 4))
  Item.mApple_gold = registerItemObj(newItem("golden_apple", 66))
  Item.mApple_enchanted = registerItemObj(newItem("appleEnchanted", 210))
  Item.mMushroomStew = registerItemObj(newItem("mushroom_stew", 26))
  Item.mBread = registerItemObj(newItem("bread", 41))
  Item.mPorkChop_raw = registerItemObj(newItem("porkchop", 63))
  Item.mPorkChop_cooked = registerItemObj(newItem("cooked_porkchop", 64))
  Item.mFish_raw_cod = registerItemObj(newItem("fish", 93))
  Item.mFish_raw_salmon = registerItemObj(newItem("salmon", 204))
  Item.mFish_raw_clownfish = registerItemObj(newItem("clownfish", 205))
  Item.mFish_raw_pufferfish = registerItemObj(newItem("pufferfish", 206))
  Item.mFish_cooked_cod = registerItemObj(newItem("cooked_fish", 94))
  Item.mFish_cooked_salmon = registerItemObj(newItem("cooked_salmon", 207))
  Item.mCookie = registerItemObj(newItem("cookie", 101))
  Item.mMelonSlice = registerItemObj(newItem("melon", 104))
  Item.mBeef_raw = registerItemObj(newItem("beef", 107))
  Item.mBeef_cooked = registerItemObj(newItem("cooked_beef", 108))
  Item.mChicken_raw = registerItemObj(newItem("chicken", 109))
  Item.mChicken_cooked = registerItemObj(newItem("cooked_chicken", 110))
  Item.mMutton_raw = registerItemObj(newItem("muttonRaw", 167))
  Item.mMutton_cooked = registerItemObj(newItem("muttonCooked", 168))
  Item.mRotten_flesh = registerItemObj(newItem("rotten_flesh", 111))
  Item.mSpider_eye = registerItemObj(newItem("spider_eye", 119))
  Item.mCarrot = registerItemObj(newItem("carrot", 135))
  Item.mPotato = registerItemObj(newItem("potato", 136))
  Item.mPotatoBaked = registerItemObj(newItem("baked_potato", 137))
  Item.mPoisonous_potato = registerItemObj(newItem("poisonous_potato", 138))
  Item.mGoldenCarrot = registerItemObj(newItem("golden_carrot", 140))
  Item.mPumpkinPie = registerItemObj(newItem("pumpkin_pie", 144))
  Item.mBeetroot = registerItemObj(newItem("beetroot", 201))
  Item.mBeetrootSoup = registerItemObj(newItem("beetroot_soup", 203))
  Item.mRabbitRaw = registerItemObj(newItem("rabbit", 155))
  Item.mRabbitCooked = registerItemObj(newItem("cooked_rabbit", 156))
  Item.mRabbitStew = registerItemObj(newItem("rabbit_stew", 157))
  Item.mSeeds_wheat = registerItemObj(newItem("wheat_seeds", 39))
  Item.mSeeds_pumpkin = registerItemObj(newItem("pumpkin_seeds", 105))
  Item.mSeeds_melon = registerItemObj(newItem("melon_seeds", 106))
  Item.mNether_wart = registerItemObj(newItem("nether_wart", 116))
  Item.mSeeds_beetroot = registerItemObj(newItem("beetroot_seeds", 202))
  Item.mShovel_iron = registerItemObj(newShovelItem("iron_shovel", 0, ItemTier.IRON))
  Item.mPickAxe_iron = registerItemObj(newPickaxeItem("iron_pickaxe", 1, ItemTier.IRON))
  Item.mHatchet_iron = registerItemObj(newHatchetItem("iron_axe", 2, ItemTier.IRON))
  Item.mFlintAndSteel = registerItemObj(newFlintAndSteelItem("flint_and_steel", 3))
  Item.mBow = registerItemObj(newBowItem("bow", 5))
  block:
    let arrow = registerItemObj(newArrowItem("arrow", 6))
    arrow.offhandAllowed = true
    Item.mArrow = arrow
  Item.mCoal = registerItemObj(newCoalItem("coal", 7))
  Item.mDiamond = registerItemObj(newItem("diamond", 8))
  Item.mIronIngot = registerItemObj(newItem("iron_ingot", 9))
  Item.mGoldIngot = registerItemObj(newItem("gold_ingot", 10))
  Item.mSword_iron = registerItemObj(newWeaponItem("iron_sword", 11, ItemTier.IRON))
  Item.mSword_wood = registerItemObj(newWeaponItem("wooden_sword", 12, ItemTier.WOOD))
  Item.mShovel_wood = registerItemObj(newShovelItem("wooden_shovel", 13, ItemTier.WOOD))
  Item.mPickAxe_wood = registerItemObj(newPickaxeItem("wooden_pickaxe", 14, ItemTier.WOOD))
  Item.mHatchet_wood = registerItemObj(newHatchetItem("wooden_axe", 15, ItemTier.WOOD))
  Item.mSword_stone = registerItemObj(newWeaponItem("stone_sword", 16, ItemTier.STONE))
  Item.mShovel_stone = registerItemObj(newShovelItem("stone_shovel", 17, ItemTier.STONE))
  Item.mPickAxe_stone = registerItemObj(newPickaxeItem("stone_pickaxe", 18, ItemTier.STONE))
  Item.mHatchet_stone = registerItemObj(newHatchetItem("stone_axe", 19, ItemTier.STONE))
  Item.mSword_diamond = registerItemObj(newWeaponItem("diamond_sword", 20, ItemTier.DIAMOND))
  Item.mShovel_diamond = registerItemObj(newShovelItem("diamond_shovel", 21, ItemTier.DIAMOND))
  Item.mPickAxe_diamond = registerItemObj(newPickaxeItem("diamond_pickaxe", 22, ItemTier.DIAMOND))
  Item.mHatchet_diamond = registerItemObj(newHatchetItem("diamond_axe", 23, ItemTier.DIAMOND))
  Item.mStick = registerItemObj(newItem("stick", 24)).setHandEquipped()
  Item.mBowl = registerItemObj(newItem("bowl", 25))
  Item.mSword_gold = registerItemObj(newWeaponItem("golden_sword", 27, ItemTier.GOLD))
  Item.mShovel_gold = registerItemObj(newShovelItem("golden_shovel", 28, ItemTier.GOLD))
  Item.mPickAxe_gold = registerItemObj(newPickaxeItem("golden_pickaxe", 29, ItemTier.GOLD))
  Item.mHatchet_gold = registerItemObj(newHatchetItem("golden_axe", 30, ItemTier.GOLD))
  Item.mString = registerItemObj(newBlockPlanterItem("string", 31, Block.mTripwire, false))
  Item.mFeather = registerItemObj(newItem("feather", 32))
  Item.mSulphur = registerItemObj(newItem("gunpowder", 33))
  Item.mHoe_wood = registerItemObj(newHoeItem("wooden_hoe", 34, ItemTier.WOOD))
  Item.mHoe_stone = registerItemObj(newHoeItem("stone_hoe", 35, ItemTier.STONE))
  Item.mHoe_iron = registerItemObj(newHoeItem("iron_hoe", 36, ItemTier.IRON))
  Item.mHoe_diamond = registerItemObj(newHoeItem("diamond_hoe", 37, ItemTier.DIAMOND))
  Item.mHoe_gold = registerItemObj(newHoeItem("golden_hoe", 38, ItemTier.GOLD))
  Item.mWheat = registerItemObj(newItem("wheat", 40))
  Item.mHelmet_leather = registerItemObj(newArmorItem("leather_helmet", 42, ArmorItem.LEATHER, 0, ArmorSlot(0)))
  Item.mChestplate_leather = registerItemObj(newArmorItem("leather_chestplate", 43, ArmorItem.LEATHER, 0, ArmorSlot(1)))
  Item.mLeggings_leather = registerItemObj(newArmorItem("leather_leggings", 44, ArmorItem.LEATHER, 0, ArmorSlot(2)))
  Item.mBoots_leather = registerItemObj(newArmorItem("leather_boots", 45, ArmorItem.LEATHER, 0, ArmorSlot(3)))
  Item.mHelmet_chain = registerItemObj(newArmorItem("chainmail_helmet", 46, ArmorItem.CHAIN, 1, ArmorSlot(0)))
  Item.mChestplate_chain = registerItemObj(newArmorItem("chainmail_chestplate", 47, ArmorItem.CHAIN, 1, ArmorSlot(1)))
  Item.mLeggings_chain = registerItemObj(newArmorItem("chainmail_leggings", 48, ArmorItem.CHAIN, 1, ArmorSlot(2)))
  Item.mBoots_chain = registerItemObj(newArmorItem("chainmail_boots", 49, ArmorItem.CHAIN, 1, ArmorSlot(3)))
  Item.mHelmet_iron = registerItemObj(newArmorItem("iron_helmet", 50, ArmorItem.IRON, 2, ArmorSlot(0)))
  Item.mChestplate_iron = registerItemObj(newArmorItem("iron_chestplate", 51, ArmorItem.IRON, 2, ArmorSlot(1)))
  Item.mLeggings_iron = registerItemObj(newArmorItem("iron_leggings", 52, ArmorItem.IRON, 2, ArmorSlot(2)))
  Item.mBoots_iron = registerItemObj(newArmorItem("iron_boots", 53, ArmorItem.IRON, 2, ArmorSlot(3)))
  Item.mHelmet_diamond = registerItemObj(newArmorItem("diamond_helmet", 54, ArmorItem.DIAMOND, 3, ArmorSlot(0)))
  Item.mChestplate_diamond = registerItemObj(newArmorItem("diamond_chestplate", 55, ArmorItem.DIAMOND, 3, ArmorSlot(1)))
  Item.mLeggings_diamond = registerItemObj(newArmorItem("diamond_leggings", 56, ArmorItem.DIAMOND, 3, ArmorSlot(2)))
  Item.mBoots_diamond = registerItemObj(newArmorItem("diamond_boots", 57, ArmorItem.DIAMOND, 3, ArmorSlot(3)))
  Item.mHelmet_gold = registerItemObj(newArmorItem("golden_helmet", 58, ArmorItem.GOLD, 4, ArmorSlot(0)))
  Item.mChestplate_gold = registerItemObj(newArmorItem("golden_chestplate", 59, ArmorItem.GOLD, 4, ArmorSlot(1)))
  Item.mLeggings_gold = registerItemObj(newArmorItem("golden_leggings", 60, ArmorItem.GOLD, 4, ArmorSlot(2)))
  Item.mBoots_gold = registerItemObj(newArmorItem("golden_boots", 61, ArmorItem.GOLD, 4, ArmorSlot(3)))
  Item.mFlint = registerItemObj(newItem("flint", 62))
  Item.mPainting = registerItemObj(newHangingEntityItem("painting", 65, EntityType(0x400053)))
  Item.mSign = registerItemObj(newSignItem("sign", 67))
  Item.mDoor_wood = registerItemObj(newDoorItem("wooden_door", 68, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(0)))
  Item.mBucket = registerItemObj(newBucketItem("bucket", 69))
  Item.mMinecart = registerItemObj(newMinecartItem("minecart", 72, MinecartType(0)))
  Item.mSaddle = registerItemObj(newItem("saddle", 73)).setMaxStackSize(1)
  Item.mDoor_iron = registerItemObj(newDoorItem("iron_door", 74, Material.getMaterial(MaterialType(4)), DoorBlockDoorType(6)))
  Item.mRedStone = registerItemObj(newRedStoneDustItem("redstone", 75))
  Item.mSnowBall = registerItemObj(newSnowballItem("snowball", 76))
  Item.mBoat = registerItemObj(newBoatItem("boat", 77))
  Item.mLeather = registerItemObj(newItem("leather", 78))
  Item.mBrick = registerItemObj(newItem("brick", 80))
  Item.mClay = registerItemObj(newItem("clay_ball", 81))
  Item.mReeds = registerItemObj(newBlockPlanterItem("reeds", 82, Block.mReeds, false))
  Item.mPaper = registerItemObj(newItem("paper", 83))
  Item.mBook = registerItemObj(newItem("book", 84))
  Item.mSlimeBall = registerItemObj(newItem("slime_ball", 85))
  Item.mChestMinecart = registerItemObj(newMinecartItem("chest_minecart", 86, MinecartType(1)))
  Item.mEgg = registerItemObj(newEggItem("egg", 88))
  Item.mCompass = registerItemObj(newCompassItem("compass", 89))
  Item.mFishingRod = registerItemObj(newFishingRodItem("fishing_rod", 90))
  Item.mClock = registerItemObj(newClockItem("clock", 91))
  Item.mYellowDust = registerItemObj(newItem("glowstone_dust", 92))
  Item.mDye_powder = registerItemObj(newDyePowderItem("dye", 95))
  Item.mBone = registerItemObj(newItem("bone", 96)).setHandEquipped()
  Item.mSugar = registerItemObj(newItem("sugar", 97))
  Item.mCake = registerItemObj(newBlockPlanterItem("cake", 98, Block.mCake, false)).setMaxStackSize(1)
  Item.mBed = registerItemObj(newBedItem("bed", 99)).setMaxStackSize(1)
  Item.mRepeater = registerItemObj(newBlockPlanterItem("repeater", 100, Block.mUnpoweredRepeater, false))
  Item.mFilledMap = registerItemObj(newMapItem())
  Item.mShears = registerItemObj(newShearsItem("shears", 103))
  Item.mEnderpearl = registerItemObj(newEnderpearlItem("ender_pearl", 112))
  Item.mBlazeRod = registerItemObj(newItem("blaze_rod", 113)).setHandEquipped()
  Item.mGhast_tear = registerItemObj(newItem("ghast_tear", 114))
  Item.mGold_nugget = registerItemObj(newItem("gold_nugget", 115))
  Item.mPotion = registerItemObj(newPotionItem("potion", 117))
  Item.mGlass_bottle = registerItemObj(newBottleItem("glass_bottle", 118))
  Item.mFermented_spider_eye = registerItemObj(newItem("fermented_spider_eye", 120))
  Item.mBlazePowder = registerItemObj(newItem("blaze_powder", 121))
  Item.mMagma_cream = registerItemObj(newItem("magma_cream", 122))
  Item.mBrewing_stand = registerItemObj(newBlockPlanterItem("brewing_stand", 123, Block.mBrewingStand, false))
  Item.mCauldron = registerItemObj(newBlockPlanterItem("cauldron", 124, Block.mCauldron, false))
  Item.mEnderEye = registerItemObj(newEnderEyeItem("ender_eye", 125))
  Item.mSpeckled_melon = registerItemObj(newItem("speckled_melon", 126))
  Item.mMobPlacer = registerItemObj(newMonsterPlacerItem("spawn_egg", 127))
  Item.mExperiencePotionItem = registerItemObj(newExperiencePotionItem("experience_bottle", 128))
  Item.mFireCharge = registerItemObj(newFireChargeItem("fireball", 129))
  Item.mEmerald = registerItemObj(newItem("emerald", 132))
  Item.mItemFrame = registerItemObj(newBlockPlanterItem("frame", 133, Block.mItemFrame, false))
  Item.mFlowerPot = registerItemObj(newBlockPlanterItem("flower_pot", 134, Block.mFlowerPot, false))
  Item.mEmptyMap = registerItemObj(newEmptyMapItem())
  Item.mSkull = registerItemObj(newSkullItem("skull", 141))
  Item.mCarrotOnAStick = registerItemObj(newCarrotOnAStickItem("carrotOnAStick", 142))
  Item.mNetherStar = registerItemObj(newItem("netherStar", 143))
  Item.mEnchanted_book = registerItemObj(newEnchantedBookItem("enchanted_book", 147))
  Item.mComparator = registerItemObj(newBlockPlanterItem("comparator", 148, Block.mUnpoweredComparator, false))
  Item.mNetherbrick = registerItemObj(newItem("netherbrick", 149))
  Item.mNetherQuartz = registerItemObj(newItem("quartz", 150))
  Item.mTNTMinecart = registerItemObj(newMinecartItem("tnt_minecart", 151, MinecartType(3)))
  Item.mHopperMinecart = registerItemObj(newMinecartItem("hopper_minecart", 152, MinecartType(5)))
  Item.mHopper = registerItemObj(newBlockPlanterItem("hopper", 154, Block.mHopper, true))
  Item.mRabbitFoot = registerItemObj(newItem("rabbit_foot", 158))
  Item.mRabbitHide = registerItemObj(newItem("rabbit_hide", 159))
  Item.mLeatherHorseArmor = registerItemObj(newHorseArmorItem("horsearmorleather", 160, 0, HorseArmorItemHorseArmorTier(1))).setMaxStackSize(1)
  Item.mIronHorseArmor = registerItemObj(newHorseArmorItem("horsearmoriron", 161, 1, HorseArmorItemHorseArmorTier(2))).setMaxStackSize(1)
  Item.mGoldHorseArmor = registerItemObj(newHorseArmorItem("horsearmorgold", 162, 2, HorseArmorItemHorseArmorTier(3))).setMaxStackSize(1)
  Item.mDiamondHorseArmor = registerItemObj(newHorseArmorItem("horsearmordiamond", 163, 3, HorseArmorItemHorseArmorTier(4))).setMaxStackSize(1)
  Item.mLead = registerItemObj(newLeadItem("lead", 164))
  Item.mNameTag = registerItemObj(newItem("nameTag", 165))
  Item.mEndCrystal = registerItemObj(newEndCrystalItem("end_crystal", 170))
  Item.mDoor_spruce = registerItemObj(newDoorItem("spruce_door", 171, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(1)))
  Item.mDoor_birch = registerItemObj(newDoorItem("birch_door", 172, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(2)))
  Item.mDoor_jungle = registerItemObj(newDoorItem("jungle_door", 173, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(3)))
  Item.mDoor_acacia = registerItemObj(newDoorItem("acacia_door", 174, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(4)))
  Item.mDoor_darkoak = registerItemObj(newDoorItem("dark_oak_door", 175, Material.getMaterial(MaterialType(2)), DoorBlockDoorType(5)))
  Item.mChorusFruit = registerItemObj(newChorusFruit("chorus_fruit", 176))
  Item.mChorusFruitPopped = registerItemObj(newItem("chorus_fruit_popped", 177))
  Item.mDragon_breath = registerItemObj(newItem("dragon_breath", 181))
  Item.mSplash_potion = registerItemObj(newSplashPotionItem("splash_potion", 182))
  Item.mLingering_potion = registerItemObj(newLingeringPotionItem("lingering_potion", 185))
  Item.mCommandBlockMinecart = registerItemObj(newMinecartItem("command_block_minecart", 187, MinecartType(6))).setCategory(CreativeItemCategory(5))
  Item.mElytra = registerItemObj(newArmorItem("elytra", 188, ArmorItem.ELYTRA, 5, ArmorSlot(1)))
  Item.mPrismarineShard = registerItemObj(newItem("prismarine_shard", 153))
  Item.mPrismarineCrystals = registerItemObj(newItem("prismarine_crystals", 166))
  Item.mShulkerShell = registerItemObj(newItem("shulker_shell", 189))
  Item.mIron_nugget = registerItemObj(newItem("iron_nugget", 196))
  block:
    let totem = registerItemObj(newItem("totem", 194)).setMaxStackSize(1)
    totem.offhandAllowed = true
    Item.mTotem = totem
  Item.initCreativeItems()

proc setAllowOffhand(self: Item, v: bool): Item {.impl: "item_setAllowOffhand".} =
  self.offhandAllowed = v
  self

proc initCreativeItems(T: typedesc[Item]) {.impl: "item_initCreativeItems".} =
  Item.mCreativeList.setLen(0)
  Item.addCreativeItem(Block.mBeacon, 0)
  Item.addCreativeItem(Block.mRail, 0)
  Item.addCreativeItem(Block.mGoldenRail, 0)
  Item.addCreativeItem(Block.mDetectorRail, 0)
  Item.addCreativeItem(Block.mActivatorRail, 0)
  Item.addCreativeItem(Block.mCobblestone, 0)
  Item.addCreativeItem(Block.mStoneBrick, 0)
  Item.addCreativeItem(Block.mStoneBrick, 1)
  Item.addCreativeItem(Block.mStoneBrick, 2)
  Item.addCreativeItem(Block.mStoneBrick, 3)
  Item.addCreativeItem(Block.mMossyCobblestone, 0)
  Item.addCreativeItem(Block.mWoodPlanks, 0)
  Item.addCreativeItem(Block.mWoodPlanks, 1)
  Item.addCreativeItem(Block.mWoodPlanks, 2)
  Item.addCreativeItem(Block.mWoodPlanks, 3)
  Item.addCreativeItem(Block.mWoodPlanks, 4)
  Item.addCreativeItem(Block.mWoodPlanks, 5)
  Item.addCreativeItem(Block.mBrick, 0)
  Item.addCreativeItem(Block.mStone, 0)
  Item.addCreativeItem(Block.mStone, 1)
  Item.addCreativeItem(Block.mStone, 2)
  Item.addCreativeItem(Block.mStone, 3)
  Item.addCreativeItem(Block.mStone, 4)
  Item.addCreativeItem(Block.mStone, 5)
  Item.addCreativeItem(Block.mStone, 6)
  Item.addCreativeItem(Block.mDirt, 0)
  Item.addCreativeItem(Block.mPodzol, 0)
  Item.addCreativeItem(Block.mGrass, 0)
  Item.addCreativeItem(Block.mMycelium, 0)
  Item.addCreativeItem(Block.mClay, 0)
  Item.addCreativeItem(Block.mHardenedClay, 0)
  Item.addCreativeItem(Block.mStainedClay, 0)
  Item.addCreativeItem(Block.mStainedClay, 8)
  Item.addCreativeItem(Block.mStainedClay, 7)
  Item.addCreativeItem(Block.mStainedClay, 15)
  Item.addCreativeItem(Block.mStainedClay, 12)
  Item.addCreativeItem(Block.mStainedClay, 14)
  Item.addCreativeItem(Block.mStainedClay, 1)
  Item.addCreativeItem(Block.mStainedClay, 4)
  Item.addCreativeItem(Block.mStainedClay, 5)
  Item.addCreativeItem(Block.mStainedClay, 13)
  Item.addCreativeItem(Block.mStainedClay, 9)
  Item.addCreativeItem(Block.mStainedClay, 3)
  Item.addCreativeItem(Block.mStainedClay, 11)
  Item.addCreativeItem(Block.mStainedClay, 10)
  Item.addCreativeItem(Block.mStainedClay, 2)
  Item.addCreativeItem(Block.mStainedClay, 6)
  Item.addCreativeItem(Block.mSandStone, 0)
  Item.addCreativeItem(Block.mSandStone, 1)
  Item.addCreativeItem(Block.mSandStone, 2)
  Item.addCreativeItem(Block.mRedSandstone, 0)
  Item.addCreativeItem(Block.mRedSandstone, 1)
  Item.addCreativeItem(Block.mRedSandstone, 2)
  Item.addCreativeItem(Block.mSand, 0)
  Item.addCreativeItem(Block.mSand, 1)
  Item.addCreativeItem(Block.mGravel, 0)
  Item.addCreativeItem(Block.mCobblestoneWall, 0)
  Item.addCreativeItem(Block.mCobblestoneWall, 1)
  Item.addCreativeItem(Block.mLog, 0)
  Item.addCreativeItem(Block.mLog, 1)
  Item.addCreativeItem(Block.mLog, 2)
  Item.addCreativeItem(Block.mLog, 3)
  Item.addCreativeItem(Block.mLog2, 0)
  Item.addCreativeItem(Block.mLog2, 1)
  Item.addCreativeItem(Block.mNetherBrick, 0)
  Item.addCreativeItem(Block.mRedNetherBrick, 0)
  Item.addCreativeItem(Block.mNetherWartBlock, 0)
  Item.addCreativeItem(Block.mNetherrack, 0)
  Item.addCreativeItem(Block.mSoulSand, 0)
  Item.addCreativeItem(Block.mBedrock, 0)
  Item.addCreativeItem(Block.mStoneStairs, 0)
  Item.addCreativeItem(Block.mOakStairs, 0)
  Item.addCreativeItem(Block.mSpruceStairs, 0)
  Item.addCreativeItem(Block.mBirchStairs, 0)
  Item.addCreativeItem(Block.mJungleStairs, 0)
  Item.addCreativeItem(Block.mAcaciaStairs, 0)
  Item.addCreativeItem(Block.mDarkOakStairs, 0)
  Item.addCreativeItem(Block.mBrickStairs, 0)
  Item.addCreativeItem(Block.mSandstoneStairs, 0)
  Item.addCreativeItem(Block.mRedSandstoneStairs, 0)
  Item.addCreativeItem(Block.mStoneBrickStairs, 0)
  Item.addCreativeItem(Block.mNetherBrickStairs, 0)
  Item.addCreativeItem(Block.mQuartzStairs, 0)
  Item.addCreativeItem(Block.mPurpurStairs, 0)
  Item.addCreativeItem(Block.mStoneSlab, 0)
  Item.addCreativeItem(Block.mStoneSlab, 3)
  Item.addCreativeItem(Block.mWaterlily, 0)
  Item.addCreativeItem(Block.mWoodenSlab, 0)
  Item.addCreativeItem(Block.mWoodenSlab, 1)
  Item.addCreativeItem(Block.mWoodenSlab, 2)
  Item.addCreativeItem(Block.mWoodenSlab, 3)
  Item.addCreativeItem(Block.mWoodenSlab, 4)
  Item.addCreativeItem(Block.mWoodenSlab, 5)
  Item.addCreativeItem(Block.mStoneSlab, 4)
  Item.addCreativeItem(Block.mStoneSlab, 1)
  Item.addCreativeItem(Block.mStoneSlab2, 0)
  Item.addCreativeItem(Block.mStoneSlab, 5)
  Item.addCreativeItem(Block.mStoneSlab, 7)
  Item.addCreativeItem(Block.mStoneSlab, 6)
  Item.addCreativeItem(Block.mStoneSlab2, 1)
  Item.addCreativeItem(Block.mBoneBlock, 0)
  Item.addCreativeItem(Block.mQuartzBlock, 0)
  Item.addCreativeItem(Block.mQuartzBlock, 2)
  Item.addCreativeItem(Block.mQuartzBlock, 1)
  Item.addCreativeItem(Block.mPrismarine, 0)
  Item.addCreativeItem(Block.mPrismarine, 2)
  Item.addCreativeItem(Block.mPrismarine, 1)
  Item.addCreativeItem(Block.mSeaLantern, 0)
  Item.addCreativeItem(Block.mPurpurBlock, 0)
  Item.addCreativeItem(Block.mPurpurBlock, 2)
  Item.addCreativeItem(Block.mChorusPlantBlock, 0)
  Item.addCreativeItem(Block.mChorusFlowerBlock, 0)
  Item.addCreativeItem(Item.mCoal, 0)
  Item.addCreativeItem(Item.mCoal, 1)
  Item.addCreativeItem(Item.mDiamond, 0)
  Item.addCreativeItem(Item.mIronIngot, 0)
  Item.addCreativeItem(Item.mGoldIngot, 0)
  Item.addCreativeItem(Item.mEmerald, 0)
  Item.addCreativeItem(Item.mStick, 0)
  Item.addCreativeItem(Item.mBowl, 0)
  Item.addCreativeItem(Item.mString, 0)
  Item.addCreativeItem(Item.mFeather, 0)
  Item.addCreativeItem(Item.mFlint, 0)
  Item.addCreativeItem(Item.mLeather, 0)
  Item.addCreativeItem(Item.mRabbitHide, 0)
  Item.addCreativeItem(Item.mClay, 0)
  Item.addCreativeItem(Item.mSugar, 0)
  Item.addCreativeItem(Item.mBrick, 0)
  Item.addCreativeItem(Item.mNetherbrick, 0)
  Item.addCreativeItem(Block.mCoalOre, 0)
  Item.addCreativeItem(Block.mIronOre, 0)
  Item.addCreativeItem(Block.mGoldOre, 0)
  Item.addCreativeItem(Block.mDiamondOre, 0)
  Item.addCreativeItem(Block.mLapisOre, 0)
  Item.addCreativeItem(Block.mRedStoneOre, 0)
  Item.addCreativeItem(Block.mEmeraldOre, 0)
  Item.addCreativeItem(Block.mQuartzOre, 0)
  Item.addCreativeItem(Block.mGoldBlock, 0)
  Item.addCreativeItem(Block.mIronBlock, 0)
  Item.addCreativeItem(Block.mDiamondBlock, 0)
  Item.addCreativeItem(Block.mLapisBlock, 0)
  Item.addCreativeItem(Block.mCoalBlock, 0)
  Item.addCreativeItem(Block.mEmeraldBlock, 0)
  Item.addCreativeItem(Block.mRedstoneBlock, 0)
  Item.addCreativeItem(Item.mNetherQuartz, 0)
  Item.addCreativeItem(Block.mObsidian, 0)
  Item.addCreativeItem(Block.mIce, 0)
  Item.addCreativeItem(Block.mPackedIce, 0)
  Item.addCreativeItem(Block.mSnow, 0)
  Item.addCreativeItem(Block.mTopSnow, 0)
  Item.addCreativeItem(Block.mGlass, 0)
  Item.addCreativeItem(Block.mGlowStone, 0)
  Item.addCreativeItem(Block.mVine, 0)
  Item.addCreativeItem(Block.mLadder, 0)
  Item.addCreativeItem(Block.mSponge, 0)
  Item.addCreativeItem(Block.mSponge, 1)
  Item.addCreativeItem(Block.mTorch, 0)
  Item.addCreativeItem(Block.mGlassPane, 0)
  Item.addCreativeItem(Item.mBucket, 0)
  Item.addCreativeItem(Item.mBucket, 1)
  Item.addCreativeItem(Item.mBucket, int16(Block.mFlowingWater.blockId.value))
  Item.addCreativeItem(Item.mBucket, int16(Block.mFlowingLava.blockId.value))
  Item.addCreativeItem(Item.mPaper, 0)
  Item.addCreativeItem(Item.mBook, 0)
  Item.addCreativeItem(Item.mArrow, 0)
  Item.addCreativeItem(Item.mBone, 0)
  Item.addCreativeItem(Item.mDoor_wood, 0)
  Item.addCreativeItem(Item.mDoor_spruce, 0)
  Item.addCreativeItem(Item.mDoor_birch, 0)
  Item.addCreativeItem(Item.mDoor_jungle, 0)
  Item.addCreativeItem(Item.mDoor_acacia, 0)
  Item.addCreativeItem(Item.mDoor_darkoak, 0)
  Item.addCreativeItem(Item.mDoor_iron, 0)
  Item.addCreativeItem(Item.mEmptyMap, 0)
  Item.addCreativeItem(Item.mEmptyMap, 2)
  Item.addCreativeItem(Block.mTrapdoor, 0)
  Item.addCreativeItem(Block.mIronTrapdoor, 0)
  Item.addCreativeItem(Block.mFence, 0)
  Item.addCreativeItem(Block.mFence, 1)
  Item.addCreativeItem(Block.mFence, 2)
  Item.addCreativeItem(Block.mFence, 3)
  Item.addCreativeItem(Block.mFence, 4)
  Item.addCreativeItem(Block.mFence, 5)
  Item.addCreativeItem(Block.mNetherFence, 0)
  Item.addCreativeItem(Block.mFenceGateOak, 0)
  Item.addCreativeItem(Block.mSpuceFenceGate, 0)
  Item.addCreativeItem(Block.mBirchFenceGate, 0)
  Item.addCreativeItem(Block.mJungleFenceGate, 0)
  Item.addCreativeItem(Block.mAcaciaFenceGate, 0)
  Item.addCreativeItem(Block.mDarkOakFenceGate, 0)
  Item.addCreativeItem(Block.mIronFence, 0)
  Item.addCreativeItem(Item.mBed, 0)
  Item.addCreativeItem(Item.mBed, 8)
  Item.addCreativeItem(Item.mBed, 7)
  Item.addCreativeItem(Item.mBed, 15)
  Item.addCreativeItem(Item.mBed, 12)
  Item.addCreativeItem(Item.mBed, 14)
  Item.addCreativeItem(Item.mBed, 1)
  Item.addCreativeItem(Item.mBed, 4)
  Item.addCreativeItem(Item.mBed, 5)
  Item.addCreativeItem(Item.mBed, 13)
  Item.addCreativeItem(Item.mBed, 9)
  Item.addCreativeItem(Item.mBed, 3)
  Item.addCreativeItem(Item.mBed, 11)
  Item.addCreativeItem(Item.mBed, 10)
  Item.addCreativeItem(Item.mBed, 2)
  Item.addCreativeItem(Item.mBed, 6)
  Item.addCreativeItem(Block.mBookshelf, 0)
  Item.addCreativeItem(Item.mSign, 0)
  Item.addCreativeItem(Item.mPainting, 0)
  Item.addCreativeItem(Item.mItemFrame, 0)
  Item.addCreativeItem(Block.mWorkBench, 0)
  Item.addCreativeItem(Block.mStonecutterBench, 0)
  Item.addCreativeItem(Block.mChest, 0)
  Item.addCreativeItem(Block.mTrappedChest, 0)
  Item.addCreativeItem(Block.mFurnace, 0)
  Item.addCreativeItem(Item.mBrewing_stand, 0)
  Item.addCreativeItem(Item.mCauldron, 0)
  Item.addCreativeItem(Block.mNote, 0)
  Item.addCreativeItem(Block.mTNT, 0)
  Item.addCreativeItem(Block.mEndBrick, 0)
  Item.addCreativeItem(Block.mEndStone, 0)
  Item.addCreativeItem(Block.mEndRod, 0)
  Item.addCreativeItem(Block.mEndPortalFrame, 0)
  Item.addCreativeItem(Block.mShulkerBox, 0)
  Item.addCreativeItem(Block.mShulkerBox, 8)
  Item.addCreativeItem(Block.mShulkerBox, 7)
  Item.addCreativeItem(Block.mShulkerBox, 15)
  Item.addCreativeItem(Block.mShulkerBox, 12)
  Item.addCreativeItem(Block.mShulkerBox, 14)
  Item.addCreativeItem(Block.mShulkerBox, 1)
  Item.addCreativeItem(Block.mShulkerBox, 4)
  Item.addCreativeItem(Block.mShulkerBox, 5)
  Item.addCreativeItem(Block.mShulkerBox, 13)
  Item.addCreativeItem(Block.mShulkerBox, 9)
  Item.addCreativeItem(Block.mShulkerBox, 3)
  Item.addCreativeItem(Block.mShulkerBox, 11)
  Item.addCreativeItem(Block.mShulkerBox, 10)
  Item.addCreativeItem(Block.mShulkerBox, 2)
  Item.addCreativeItem(Block.mShulkerBox, 6)
  Item.addCreativeItem(Block.mAnvil, 0)
  Item.addCreativeItem(Block.mAnvil, 1)
  Item.addCreativeItem(Block.mAnvil, 2)
  Item.addCreativeItem(Block.mYellowFlower, 0)
  Item.addCreativeItem(Block.mRedFlower, 0)
  Item.addCreativeItem(Block.mRedFlower, 1)
  Item.addCreativeItem(Block.mRedFlower, 2)
  Item.addCreativeItem(Block.mRedFlower, 3)
  Item.addCreativeItem(Block.mRedFlower, 4)
  Item.addCreativeItem(Block.mRedFlower, 5)
  Item.addCreativeItem(Block.mRedFlower, 6)
  Item.addCreativeItem(Block.mRedFlower, 7)
  Item.addCreativeItem(Block.mRedFlower, 8)
  Item.addCreativeItem(Block.mDoublePlant, 0)
  Item.addCreativeItem(Block.mDoublePlant, 1)
  Item.addCreativeItem(Block.mDoublePlant, 2)
  Item.addCreativeItem(Block.mDoublePlant, 3)
  Item.addCreativeItem(Block.mDoublePlant, 4)
  Item.addCreativeItem(Block.mDoublePlant, 5)
  Item.addCreativeItem(Block.mBrownMushroom, 0)
  Item.addCreativeItem(Block.mRedMushroom, 0)
  Item.addCreativeItem(Block.mBrownMushroomBlock, 14)
  Item.addCreativeItem(Block.mRedMushroomBlock, 14)
  Item.addCreativeItem(Block.mBrownMushroomBlock, 0)
  Item.addCreativeItem(Block.mBrownMushroomBlock, 15)
  Item.addCreativeItem(Block.mCactus, 0)
  Item.addCreativeItem(Block.mMelon, 0)
  Item.addCreativeItem(Block.mPumpkin, 0)
  Item.addCreativeItem(Block.mLitPumpkin, 0)
  Item.addCreativeItem(Block.mWeb, 0)
  Item.addCreativeItem(Block.mHayBlock, 0)
  Item.addCreativeItem(Item.mReeds, 0)
  Item.addCreativeItem(Item.mWheat, 0)
  Item.addCreativeItem(Block.mTallgrass, 1)
  Item.addCreativeItem(Block.mTallgrass, 2)
  Item.addCreativeItem(Block.mDeadBush, 0)
  Item.addCreativeItem(Block.mSapling, 0)
  Item.addCreativeItem(Block.mSapling, 1)
  Item.addCreativeItem(Block.mSapling, 2)
  Item.addCreativeItem(Block.mSapling, 3)
  Item.addCreativeItem(Block.mSapling, 4)
  Item.addCreativeItem(Block.mSapling, 5)
  Item.addCreativeItem(Block.mLeaves, 0)
  Item.addCreativeItem(Block.mLeaves, 1)
  Item.addCreativeItem(Block.mLeaves, 2)
  Item.addCreativeItem(Block.mLeaves, 3)
  Item.addCreativeItem(Block.mLeaves2, 0)
  Item.addCreativeItem(Block.mLeaves2, 1)
  if 5 < Potion.getPotionCount():
    var i = 5'i32
    while true:
      inc i
      Item.addCreativeItem(Item.mArrow, int16(i))
      if not (i < Potion.getPotionCount()):
        break
  Item.addCreativeItem(Block.mGlazedTerracottaWhite, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaSilver, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaGray, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaBlack, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaBrown, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaRed, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaOrange, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaYellow, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaLime, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaGreen, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaCyan, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaLightBlue, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaBlue, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaPurple, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaMagenta, 0)
  Item.addCreativeItem(Block.mGlazedTerracottaPink, 0)
  Item.addCreativeItem(Item.mSeeds_wheat, 0)
  Item.addCreativeItem(Item.mSeeds_pumpkin, 0)
  Item.addCreativeItem(Item.mSeeds_melon, 0)
  Item.addCreativeItem(Item.mSeeds_beetroot, 0)
  Item.addCreativeItem(Item.mEgg, 0)
  Item.addCreativeItem(Item.mApple, 0)
  Item.addCreativeItem(Item.mApple_gold, 0)
  Item.addCreativeItem(Item.mApple_enchanted, 0)
  Item.addCreativeItem(Item.mFish_raw_cod, 0)
  Item.addCreativeItem(Item.mFish_raw_salmon, 0)
  Item.addCreativeItem(Item.mFish_raw_clownfish, 0)
  Item.addCreativeItem(Item.mFish_raw_pufferfish, 0)
  Item.addCreativeItem(Item.mFish_cooked_cod, 0)
  Item.addCreativeItem(Item.mFish_cooked_salmon, 0)
  Item.addCreativeItem(Item.mRotten_flesh, 0)
  Item.addCreativeItem(Item.mMushroomStew, 0)
  Item.addCreativeItem(Item.mBread, 0)
  Item.addCreativeItem(Item.mPorkChop_raw, 0)
  Item.addCreativeItem(Item.mPorkChop_cooked, 0)
  Item.addCreativeItem(Item.mChicken_raw, 0)
  Item.addCreativeItem(Item.mChicken_cooked, 0)
  Item.addCreativeItem(Item.mMutton_raw, 0)
  Item.addCreativeItem(Item.mMutton_cooked, 0)
  Item.addCreativeItem(Item.mBeef_raw, 0)
  Item.addCreativeItem(Item.mBeef_cooked, 0)
  Item.addCreativeItem(Item.mMelonSlice, 0)
  Item.addCreativeItem(Item.mCarrot, 0)
  Item.addCreativeItem(Item.mPotato, 0)
  Item.addCreativeItem(Item.mPotatoBaked, 0)
  Item.addCreativeItem(Item.mPoisonous_potato, 0)
  Item.addCreativeItem(Item.mBeetroot, 0)
  Item.addCreativeItem(Item.mBeetrootSoup, 0)
  Item.addCreativeItem(Item.mCake, 0)
  Item.addCreativeItem(Item.mCookie, 0)
  Item.addCreativeItem(Item.mPumpkinPie, 0)
  Item.addCreativeItem(Item.mRabbitRaw, 0)
  Item.addCreativeItem(Item.mRabbitCooked, 0)
  Item.addCreativeItem(Item.mRabbitStew, 0)
  Item.addCreativeItem(Item.mChorusFruit, 0)
  Item.addCreativeItem(Item.mChorusFruitPopped, 0)
  Item.addCreativeItem(Item.mNetherStar, 0)
  Item.addCreativeItem(Item.mLead, 0)
  Item.addCreativeItem(Item.mNameTag, 0)
  Item.addCreativeItem(Item.mMagma_cream, 0)
  Item.addCreativeItem(Item.mBlazeRod, 0)
  Item.addCreativeItem(Item.mGold_nugget, 0)
  Item.addCreativeItem(Item.mIron_nugget, 0)
  Item.addCreativeItem(Item.mGoldenCarrot, 0)
  Item.addCreativeItem(Item.mSpeckled_melon, 0)
  Item.addCreativeItem(Item.mRabbitFoot, 0)
  Item.addCreativeItem(Item.mGhast_tear, 0)
  Item.addCreativeItem(Item.mSlimeBall, 0)
  Item.addCreativeItem(Item.mBlazePowder, 0)
  Item.addCreativeItem(Item.mNether_wart, 0)
  Item.addCreativeItem(Item.mSulphur, 0)
  Item.addCreativeItem(Item.mRedStone, 0)
  Item.addCreativeItem(Item.mYellowDust, 0)
  Item.addCreativeItem(Item.mSpider_eye, 0)
  Item.addCreativeItem(Item.mFermented_spider_eye, 0)
  Item.addCreativeItem(Item.mDragon_breath, 0)
  Item.addCreativeItem(Item.mSkull, 0)
  Item.addCreativeItem(Item.mSkull, 1)
  Item.addCreativeItem(Item.mSkull, 2)
  Item.addCreativeItem(Item.mSkull, 3)
  Item.addCreativeItem(Item.mSkull, 4)
  Item.addCreativeItem(Item.mSkull, 5)
  Item.addCreativeItem(Item.mBow, 0)
  Item.addCreativeItem(Item.mFishingRod, 0)
  Item.addCreativeItem(Item.mFlintAndSteel, 0)
  Item.addCreativeItem(Item.mShears, 0)
  Item.addCreativeItem(Item.mClock, 0)
  Item.addCreativeItem(Item.mCompass, 0)
  Item.addCreativeItem(Item.mCarrotOnAStick, 0)
  Item.addCreativeItem(Item.mMinecart, 0)
  Item.addCreativeItem(Item.mChestMinecart, 0)
  Item.addCreativeItem(Item.mHopperMinecart, 0)
  Item.addCreativeItem(Item.mTNTMinecart, 0)
  Item.addCreativeItem(Item.mBoat, 0)
  Item.addCreativeItem(Item.mBoat, 1)
  Item.addCreativeItem(Item.mBoat, 2)
  Item.addCreativeItem(Item.mBoat, 3)
  Item.addCreativeItem(Item.mBoat, 4)
  Item.addCreativeItem(Item.mBoat, 5)
  Item.addCreativeItem(Item.mSaddle, 0)
  Item.addCreativeItem(Item.mLeatherHorseArmor, 0)
  Item.addCreativeItem(Item.mIronHorseArmor, 0)
  Item.addCreativeItem(Item.mGoldHorseArmor, 0)
  Item.addCreativeItem(Item.mDiamondHorseArmor, 0)
  Item.addCreativeItem(Item.mFlowerPot, 0)
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x30f))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x130a))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x130b))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x130c))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x130d))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x530e))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x131c))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x5316))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x1310))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x8113))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x1312))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x131d))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x205317))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x205318))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x205319))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x215b1a))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x215b1b))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb21))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb26))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x40b27))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x110b22))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x110b30))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x110b2e))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb25))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x40b23))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x30b20))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x10b24))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x30b2f))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x2311))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x40b28))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb2d))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb31))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb32))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0x40b37))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb2a))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb29))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb2b))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb36))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb39))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb68))))
  Item.addCreativeItem(Item.mMobPlacer, int16(EntityClassTree.getEntityTypeIdLegacy(EntityType(0xb69))))
  Item.addCreativeItem(Block.mMonsterStoneEgg, 0)
  Item.addCreativeItem(Block.mMonsterStoneEgg, 1)
  Item.addCreativeItem(Block.mMonsterStoneEgg, 2)
  Item.addCreativeItem(Block.mMonsterStoneEgg, 3)
  Item.addCreativeItem(Block.mMonsterStoneEgg, 4)
  Item.addCreativeItem(Block.mMonsterStoneEgg, 5)
  Item.addCreativeItem(Item.mExperiencePotionItem, 0)
  Item.addCreativeItem(Item.mFireCharge, 0)
  Item.addCreativeItem(Item.mSword_wood, 0)
  Item.addCreativeItem(Item.mHoe_wood, 0)
  Item.addCreativeItem(Item.mShovel_wood, 0)
  Item.addCreativeItem(Item.mPickAxe_wood, 0)
  Item.addCreativeItem(Item.mHatchet_wood, 0)
  Item.addCreativeItem(Item.mSword_stone, 0)
  Item.addCreativeItem(Item.mHoe_stone, 0)
  Item.addCreativeItem(Item.mShovel_stone, 0)
  Item.addCreativeItem(Item.mPickAxe_stone, 0)
  Item.addCreativeItem(Item.mHatchet_stone, 0)
  Item.addCreativeItem(Item.mSword_iron, 0)
  Item.addCreativeItem(Item.mHoe_iron, 0)
  Item.addCreativeItem(Item.mShovel_iron, 0)
  Item.addCreativeItem(Item.mPickAxe_iron, 0)
  Item.addCreativeItem(Item.mHatchet_iron, 0)
  Item.addCreativeItem(Item.mSword_diamond, 0)
  Item.addCreativeItem(Item.mHoe_diamond, 0)
  Item.addCreativeItem(Item.mShovel_diamond, 0)
  Item.addCreativeItem(Item.mPickAxe_diamond, 0)
  Item.addCreativeItem(Item.mHatchet_diamond, 0)
  Item.addCreativeItem(Item.mSword_gold, 0)
  Item.addCreativeItem(Item.mHoe_gold, 0)
  Item.addCreativeItem(Item.mShovel_gold, 0)
  Item.addCreativeItem(Item.mPickAxe_gold, 0)
  Item.addCreativeItem(Item.mHatchet_gold, 0)
  Item.addCreativeItem(Item.mHelmet_leather, 0)
  Item.addCreativeItem(Item.mChestplate_leather, 0)
  Item.addCreativeItem(Item.mLeggings_leather, 0)
  Item.addCreativeItem(Item.mBoots_leather, 0)
  Item.addCreativeItem(Item.mHelmet_chain, 0)
  Item.addCreativeItem(Item.mChestplate_chain, 0)
  Item.addCreativeItem(Item.mLeggings_chain, 0)
  Item.addCreativeItem(Item.mBoots_chain, 0)
  Item.addCreativeItem(Item.mHelmet_iron, 0)
  Item.addCreativeItem(Item.mChestplate_iron, 0)
  Item.addCreativeItem(Item.mLeggings_iron, 0)
  Item.addCreativeItem(Item.mBoots_iron, 0)
  Item.addCreativeItem(Item.mHelmet_diamond, 0)
  Item.addCreativeItem(Item.mChestplate_diamond, 0)
  Item.addCreativeItem(Item.mLeggings_diamond, 0)
  Item.addCreativeItem(Item.mBoots_diamond, 0)
  Item.addCreativeItem(Item.mHelmet_gold, 0)
  Item.addCreativeItem(Item.mChestplate_gold, 0)
  Item.addCreativeItem(Item.mLeggings_gold, 0)
  Item.addCreativeItem(Item.mBoots_gold, 0)
  Item.addCreativeItem(Item.mElytra, 0)
  Item.addCreativeItem(Item.mShulkerShell, 0)
  Item.addCreativeItem(Item.mTotem, 0)
  Item.addCreativeItem(Block.mLever, 0)
  Item.addCreativeItem(Block.mUnlitRedStoneLamp, 0)
  Item.addCreativeItem(Block.mLitRedStoneTorch, 0)
  Item.addCreativeItem(Block.mWoodPressurePlate, 0)
  Item.addCreativeItem(Block.mStonePressurePlate, 0)
  Item.addCreativeItem(Block.mLightWeightedPressurePlate, 0)
  Item.addCreativeItem(Block.mHeavyWeightedPressurePlate, 0)
  Item.addCreativeItem(Block.mWoodButton, 5)
  Item.addCreativeItem(Block.mStoneButton, 5)
  Item.addCreativeItem(Block.mDaylightDetector, 0)
  Item.addCreativeItem(Block.mTripwireHook, 0)
  Item.addCreativeItem(Item.mRepeater, 0)
  Item.addCreativeItem(Item.mComparator, 0)
  Item.addCreativeItem(Block.mDispenser, 3)
  Item.addCreativeItem(Block.mDropper, 3)
  Item.addCreativeItem(Block.mPiston, 1)
  Item.addCreativeItem(Block.mStickyPiston, 1)
  Item.addCreativeItem(Block.mObserver, 0)
  Item.addCreativeItem(Block.mDragonEgg, 0)
  Item.addCreativeItem(Item.mHopper, 0)
  Item.addCreativeItem(Item.mSnowBall, 0)
  Item.addCreativeItem(Item.mEnderpearl, 0)
  Item.addCreativeItem(Item.mEnderEye, 0)
  Item.addCreativeItem(Item.mEndCrystal, 0)
  Item.addCreativeItem(Item.mPrismarineShard, 0)
  Item.addCreativeItem(Item.mPrismarineCrystals, 0)
  Item.addCreativeItem(Block.mMobSpawner, 0)
  Item.addCreativeItem(Block.mEnchantingTable, 0)
  Item.addCreativeItem(Block.mSlimeBlock, 0)
  Item.addCreativeItem(Block.mMagmaBlock, 0)
  Item.addCreativeItem(Block.mEnderChest, 0)
  for id in 0'i32 ..< 0x1b:
    var lvl = Enchant.mEnchants[id].getMinLevel()
    if lvl <= Enchant.mEnchants[id].getMaxLevel():
      while true:
        Item.mCreativeList.add(EnchantUtils.generateEnchantedBook(initEnchantmentInstance(id, lvl)))
        let more = lvl < Enchant.mEnchants[id].getMaxLevel()
        inc lvl
        if not more:
          break
  Item.addCreativeItem(Block.mWool, 0)
  Item.addCreativeItem(Block.mWool, 8)
  Item.addCreativeItem(Block.mWool, 7)
  Item.addCreativeItem(Block.mWool, 15)
  Item.addCreativeItem(Block.mWool, 12)
  Item.addCreativeItem(Block.mWool, 14)
  Item.addCreativeItem(Block.mWool, 1)
  Item.addCreativeItem(Block.mWool, 4)
  Item.addCreativeItem(Block.mWool, 5)
  Item.addCreativeItem(Block.mWool, 13)
  Item.addCreativeItem(Block.mWool, 9)
  Item.addCreativeItem(Block.mWool, 3)
  Item.addCreativeItem(Block.mWool, 11)
  Item.addCreativeItem(Block.mWool, 10)
  Item.addCreativeItem(Block.mWool, 2)
  Item.addCreativeItem(Block.mWool, 6)
  Item.addCreativeItem(Block.mWoolCarpet, 0)
  Item.addCreativeItem(Block.mWoolCarpet, 8)
  Item.addCreativeItem(Block.mWoolCarpet, 7)
  Item.addCreativeItem(Block.mWoolCarpet, 15)
  Item.addCreativeItem(Block.mWoolCarpet, 12)
  Item.addCreativeItem(Block.mWoolCarpet, 14)
  Item.addCreativeItem(Block.mWoolCarpet, 1)
  Item.addCreativeItem(Block.mWoolCarpet, 4)
  Item.addCreativeItem(Block.mWoolCarpet, 5)
  Item.addCreativeItem(Block.mWoolCarpet, 13)
  Item.addCreativeItem(Block.mWoolCarpet, 9)
  Item.addCreativeItem(Block.mWoolCarpet, 3)
  Item.addCreativeItem(Block.mWoolCarpet, 11)
  Item.addCreativeItem(Block.mWoolCarpet, 10)
  Item.addCreativeItem(Block.mWoolCarpet, 2)
  Item.addCreativeItem(Block.mWoolCarpet, 6)
  Item.addCreativeItem(Item.mDye_powder, 0)
  Item.addCreativeItem(Item.mDye_powder, 8)
  Item.addCreativeItem(Item.mDye_powder, 7)
  Item.addCreativeItem(Item.mDye_powder, 15)
  Item.addCreativeItem(Item.mDye_powder, 12)
  Item.addCreativeItem(Item.mDye_powder, 14)
  Item.addCreativeItem(Item.mDye_powder, 1)
  Item.addCreativeItem(Item.mDye_powder, 4)
  Item.addCreativeItem(Item.mDye_powder, 5)
  Item.addCreativeItem(Item.mDye_powder, 13)
  Item.addCreativeItem(Item.mDye_powder, 9)
  Item.addCreativeItem(Item.mDye_powder, 3)
  Item.addCreativeItem(Item.mDye_powder, 11)
  Item.addCreativeItem(Item.mDye_powder, 10)
  Item.addCreativeItem(Item.mDye_powder, 2)
  Item.addCreativeItem(Item.mDye_powder, 6)
  Item.addCreativeItem(Block.mConcretePowder, 0)
  Item.addCreativeItem(Block.mConcretePowder, 8)
  Item.addCreativeItem(Block.mConcretePowder, 7)
  Item.addCreativeItem(Block.mConcretePowder, 15)
  Item.addCreativeItem(Block.mConcretePowder, 12)
  Item.addCreativeItem(Block.mConcretePowder, 14)
  Item.addCreativeItem(Block.mConcretePowder, 1)
  Item.addCreativeItem(Block.mConcretePowder, 4)
  Item.addCreativeItem(Block.mConcretePowder, 5)
  Item.addCreativeItem(Block.mConcretePowder, 13)
  Item.addCreativeItem(Block.mConcretePowder, 9)
  Item.addCreativeItem(Block.mConcretePowder, 3)
  Item.addCreativeItem(Block.mConcretePowder, 11)
  Item.addCreativeItem(Block.mConcretePowder, 10)
  Item.addCreativeItem(Block.mConcretePowder, 2)
  Item.addCreativeItem(Block.mConcretePowder, 6)
  Item.addCreativeItem(Block.mConcrete, 0)
  Item.addCreativeItem(Block.mConcrete, 8)
  Item.addCreativeItem(Block.mConcrete, 7)
  Item.addCreativeItem(Block.mConcrete, 15)
  Item.addCreativeItem(Block.mConcrete, 12)
  Item.addCreativeItem(Block.mConcrete, 14)
  Item.addCreativeItem(Block.mConcrete, 1)
  Item.addCreativeItem(Block.mConcrete, 4)
  Item.addCreativeItem(Block.mConcrete, 5)
  Item.addCreativeItem(Block.mConcrete, 13)
  Item.addCreativeItem(Block.mConcrete, 9)
  Item.addCreativeItem(Block.mConcrete, 3)
  Item.addCreativeItem(Block.mConcrete, 11)
  Item.addCreativeItem(Block.mConcrete, 10)
  Item.addCreativeItem(Block.mConcrete, 2)
  Item.addCreativeItem(Block.mConcrete, 6)
  Item.addCreativeItem(Item.mGlass_bottle, 0)
  block:
    var i = 0'i32
    while Potion.getPotion(i) != nil:
      Item.addCreativeItem(Item.mPotion, int16(Potion.getPotion(i)[].getPotionId()))
      inc i
  block:
    var i = 0'i32
    while Potion.getPotion(i) != nil:
      Item.addCreativeItem(Item.mSplash_potion, int16(Potion.getPotion(i)[].getPotionId()))
      inc i
  block:
    var i = 0'i32
    while Potion.getPotion(i) != nil:
      Item.addCreativeItem(Item.mLingering_potion, int16(Potion.getPotion(i)[].getPotionId()))
      inc i

proc initServerData(T: typedesc[Item], packs: ResourcePackManager) {.impl: "item_initServerData".} =
  var root = jsonNull()
  var text = ""
  if packs.load(ResourceLocation(path: "items.json", fileSystem: ResourceFileSystem(5), unk8: ""), text):
    if jsonParse(text, root, true):
      var items = mget(root, "items")
      if not items.isNull:
        for i in 0 ..< 0x200:
          let item = Item.mItems[i]
          if item != nil:
            var data = mget(items, item.name)
            if not data.isNull and data.isObject:
              discard item.initServer(data)

proc initClientData(T: typedesc[Item]) {.impl: "item_initClientData".} =
  discard Item.mShovel_iron.setIcon("shovel", 2).setCategory(CreativeItemCategory(3))
  discard Item.mPickAxe_iron.setIcon("pickaxe", 2).setCategory(CreativeItemCategory(3))
  discard Item.mHatchet_iron.setIcon("axe", 2).setCategory(CreativeItemCategory(3))
  discard Item.mFlintAndSteel.setIcon("flint_and_steel", 0).setCategory(CreativeItemCategory(3))
  discard Item.mBow.setIcon("bow_standby", 0).setCategory(CreativeItemCategory(3))
  discard Item.mArrow.setIcon("arrow", 0).setCategory(CreativeItemCategory(4))
  discard Item.mCoal.setIcon("coal", 0).setCategory(CreativeItemCategory(4))
  discard Item.mDiamond.setIcon("diamond", 0).setCategory(CreativeItemCategory(4))
  discard Item.mIronIngot.setIcon("iron_ingot", 0).setCategory(CreativeItemCategory(4))
  discard Item.mGoldIngot.setIcon("gold_ingot", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSword_iron.setIcon("sword", 2).setCategory(CreativeItemCategory(3))
  discard Item.mSword_wood.setIcon("sword", 0).setCategory(CreativeItemCategory(3))
  discard Item.mShovel_wood.setIcon("shovel", 0).setCategory(CreativeItemCategory(3))
  discard Item.mPickAxe_wood.setIcon("pickaxe", 0).setCategory(CreativeItemCategory(3))
  discard Item.mHatchet_wood.setIcon("axe", 0).setCategory(CreativeItemCategory(3))
  discard Item.mSword_stone.setIcon("sword", 1).setCategory(CreativeItemCategory(3))
  discard Item.mShovel_stone.setIcon("shovel", 1).setCategory(CreativeItemCategory(3))
  discard Item.mPickAxe_stone.setIcon("pickaxe", 1).setCategory(CreativeItemCategory(3))
  discard Item.mHatchet_stone.setIcon("axe", 1).setCategory(CreativeItemCategory(3))
  discard Item.mSword_diamond.setIcon("sword", 4).setCategory(CreativeItemCategory(3))
  discard Item.mShovel_diamond.setIcon("shovel", 4).setCategory(CreativeItemCategory(3))
  discard Item.mPickAxe_diamond.setIcon("pickaxe", 4).setCategory(CreativeItemCategory(3))
  discard Item.mHatchet_diamond.setIcon("axe", 4).setCategory(CreativeItemCategory(3))
  discard Item.mStick.setIcon("stick", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBowl.setIcon("bowl", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSword_gold.setIcon("sword", 3).setCategory(CreativeItemCategory(3))
  discard Item.mShovel_gold.setIcon("shovel", 3).setCategory(CreativeItemCategory(3))
  discard Item.mPickAxe_gold.setIcon("pickaxe", 3).setCategory(CreativeItemCategory(3))
  discard Item.mHatchet_gold.setIcon("axe", 3).setCategory(CreativeItemCategory(3))
  discard Item.mString.setIcon("string", 0).setCategory(CreativeItemCategory(4))
  discard Item.mFeather.setIcon("feather", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSulphur.setIcon("gunpowder", 0).setCategory(CreativeItemCategory(4))
  discard Item.mHoe_wood.setIcon("hoe", 0).setCategory(CreativeItemCategory(3))
  discard Item.mHoe_stone.setIcon("hoe", 1).setCategory(CreativeItemCategory(3))
  discard Item.mHoe_iron.setIcon("hoe", 2).setCategory(CreativeItemCategory(3))
  discard Item.mHoe_diamond.setIcon("hoe", 4).setCategory(CreativeItemCategory(3))
  discard Item.mHoe_gold.setIcon("hoe", 3).setCategory(CreativeItemCategory(3))
  discard Item.mWheat.setIcon("wheat", 0).setCategory(CreativeItemCategory(4))
  discard Item.mHelmet_leather.setIcon("helmet", 0).setCategory(CreativeItemCategory(3))
  discard Item.mChestplate_leather.setIcon("chestplate", 0).setCategory(CreativeItemCategory(3))
  discard Item.mLeggings_leather.setIcon("leggings", 0).setCategory(CreativeItemCategory(3))
  discard Item.mBoots_leather.setIcon("boots", 0).setCategory(CreativeItemCategory(3))
  discard Item.mHelmet_chain.setIcon("helmet", 1).setCategory(CreativeItemCategory(3))
  discard Item.mChestplate_chain.setIcon("chestplate", 1).setCategory(CreativeItemCategory(3))
  discard Item.mLeggings_chain.setIcon("leggings", 1).setCategory(CreativeItemCategory(3))
  discard Item.mBoots_chain.setIcon("boots", 1).setCategory(CreativeItemCategory(3))
  discard Item.mHelmet_iron.setIcon("helmet", 2).setCategory(CreativeItemCategory(3))
  discard Item.mChestplate_iron.setIcon("chestplate", 2).setCategory(CreativeItemCategory(3))
  discard Item.mLeggings_iron.setIcon("leggings", 2).setCategory(CreativeItemCategory(3))
  discard Item.mBoots_iron.setIcon("boots", 2).setCategory(CreativeItemCategory(3))
  discard Item.mHelmet_diamond.setIcon("helmet", 4).setCategory(CreativeItemCategory(3))
  discard Item.mChestplate_diamond.setIcon("chestplate", 4).setCategory(CreativeItemCategory(3))
  discard Item.mLeggings_diamond.setIcon("leggings", 4).setCategory(CreativeItemCategory(3))
  discard Item.mBoots_diamond.setIcon("boots", 4).setCategory(CreativeItemCategory(3))
  discard Item.mHelmet_gold.setIcon("helmet", 3).setCategory(CreativeItemCategory(3))
  discard Item.mChestplate_gold.setIcon("chestplate", 3).setCategory(CreativeItemCategory(3))
  discard Item.mLeggings_gold.setIcon("leggings", 3).setCategory(CreativeItemCategory(3))
  discard Item.mBoots_gold.setIcon("boots", 3).setCategory(CreativeItemCategory(3))
  discard Item.mFlint.setIcon("flint", 0).setCategory(CreativeItemCategory(4))
  discard Item.mPainting.setIcon("painting", 0).setCategory(CreativeItemCategory(2))
  discard Item.mSign.setIcon("sign", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_wood.setIcon("wooden_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mBucket.setIcon("bucket", 0).setCategory(CreativeItemCategory(3))
  discard Item.mMinecart.setIcon("minecart_normal", 0).setCategory(CreativeItemCategory(3))
  discard Item.mSaddle.setIcon("saddle", 0).setCategory(CreativeItemCategory(3))
  discard Item.mDoor_iron.setIcon("iron_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mRedStone.setIcon("redstone_dust", 0).setCategory(CreativeItemCategory(3))
  discard Item.mSnowBall.setIcon("snowball", 0).setCategory(CreativeItemCategory(3))
  discard Item.mBoat.setIcon("boat", 0).setCategory(CreativeItemCategory(3))
  discard Item.mLeather.setIcon("leather", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBrick.setIcon("brick", 0).setCategory(CreativeItemCategory(4))
  discard Item.mClay.setIcon("clay_ball", 0).setCategory(CreativeItemCategory(4))
  discard Item.mReeds.setIcon("reeds", 0).setCategory(CreativeItemCategory(4))
  discard Item.mPaper.setIcon("paper", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBook.setIcon("book_normal", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSlimeBall.setIcon("slimeball", 0).setCategory(CreativeItemCategory(4))
  discard Item.mChestMinecart.setIcon("minecart_chest", 0).setCategory(CreativeItemCategory(3))
  discard Item.mEgg.setIcon("egg", 0).setCategory(CreativeItemCategory(4))
  discard Item.mCompass.setIcon("compass_item", 0).setCategory(CreativeItemCategory(3))
  discard Item.mFishingRod.setIcon("fishing_rod", 0).setCategory(CreativeItemCategory(3))
  discard Item.mClock.setIcon("clock_item", 0).setCategory(CreativeItemCategory(3))
  discard Item.mYellowDust.setIcon("glowstone_dust", 0).setCategory(CreativeItemCategory(4))
  discard Item.mDye_powder.setIcon("dye_powder", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBone.setIcon("bone", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSugar.setIcon("sugar", 0).setCategory(CreativeItemCategory(4))
  discard Item.mCake.setIcon("cake", 0).setMaxStackSize(1).setCategory(CreativeItemCategory(2))
  discard Item.mBed.setIcon("bed", 0).setMaxStackSize(1).setCategory(CreativeItemCategory(2))
  discard Item.mRepeater.setIcon("repeater", 0).setCategory(CreativeItemCategory(3))
  discard Item.mFilledMap.setIcon("map_filled", 0).setCategory(CreativeItemCategory(6))
  discard Item.mShears.setIcon("shears", 0).setCategory(CreativeItemCategory(3))
  discard Item.mEnderpearl.setIcon("ender_pearl", 0).setCategory(CreativeItemCategory(3))
  discard Item.mBlazeRod.setIcon("blaze_rod", 0).setCategory(CreativeItemCategory(4))
  discard Item.mGhast_tear.setIcon("ghast_tear", 0).setCategory(CreativeItemCategory(4))
  discard Item.mGold_nugget.setIcon("gold_nugget", 0).setCategory(CreativeItemCategory(4))
  discard Item.mIron_nugget.setIcon("iron_nugget", 0).setCategory(CreativeItemCategory(4))
  discard Item.mPotion.setIcon("potion_overlay", 0).setCategory(CreativeItemCategory(4))
  discard Item.mGlass_bottle.setIcon("potion_bottle_empty", 0).setCategory(CreativeItemCategory(4))
  discard Item.mFermented_spider_eye.setIcon("spider_eye_fermented", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBlazePowder.setIcon("blaze_powder", 0).setCategory(CreativeItemCategory(4))
  discard Item.mMagma_cream.setIcon("magma_cream", 0).setCategory(CreativeItemCategory(4))
  discard Item.mBrewing_stand.setIcon("brewing_stand", 0).setCategory(CreativeItemCategory(2))
  discard Item.mCauldron.setIcon("cauldron", 0).setCategory(CreativeItemCategory(2))
  discard Item.mEnderEye.setIcon("ender_eye", 0).setCategory(CreativeItemCategory(3))
  discard Item.mSpeckled_melon.setIcon("melon_speckled", 0).setCategory(CreativeItemCategory(4))
  discard Item.mMobPlacer.setIcon("spawn_egg", 0).setCategory(CreativeItemCategory(3))
  discard Item.mExperiencePotionItem.setIcon("experience_bottle", 0).setCategory(CreativeItemCategory(4))
  discard Item.mFireCharge.setIcon("fireball", 0).setCategory(CreativeItemCategory(3))
  discard Item.mEmerald.setIcon("emerald", 0).setCategory(CreativeItemCategory(4))
  discard Item.mItemFrame.setIcon("item_frame", 0).setCategory(CreativeItemCategory(2))
  discard Item.mFlowerPot.setIcon("flower_pot", 0).setCategory(CreativeItemCategory(2))
  discard Item.mEmptyMap.setIcon("map_empty", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSkull.setIcon("skull_skeleton", 0).setCategory(CreativeItemCategory(2))
  discard Item.mCarrotOnAStick.setIcon("carrot_on_a_stick", 0).setCategory(CreativeItemCategory(4))
  discard Item.mNetherStar.setIcon("nether_star", 0).setCategory(CreativeItemCategory(4)).setExplodable(false).setIsGlint(true).setShouldDespawn(false)
  discard Item.mEnchanted_book.setIcon("book_enchanted", 0).setCategory(CreativeItemCategory(4))
  discard Item.mComparator.setIcon("comparator", 0).setCategory(CreativeItemCategory(3))
  discard Item.mNetherbrick.setIcon("netherbrick", 0).setCategory(CreativeItemCategory(4))
  discard Item.mNetherQuartz.setIcon("quartz", 0).setCategory(CreativeItemCategory(4))
  discard Item.mTNTMinecart.setIcon("minecart_tnt", 0).setCategory(CreativeItemCategory(3))
  discard Item.mHopperMinecart.setIcon("minecart_hopper", 0).setCategory(CreativeItemCategory(3))
  discard Item.mHopper.setIcon("hopper", 0).setCategory(CreativeItemCategory(3))
  discard Item.mRabbitFoot.setIcon("rabbit_foot", 0).setCategory(CreativeItemCategory(4))
  discard Item.mRabbitHide.setIcon("rabbit_hide", 0).setCategory(CreativeItemCategory(4))
  discard Item.mLeatherHorseArmor.setIcon("leather_horse_armor", 0).setCategory(CreativeItemCategory(3))
  discard Item.mIronHorseArmor.setIcon("iron_horse_armor", 0).setCategory(CreativeItemCategory(3))
  discard Item.mGoldHorseArmor.setIcon("gold_horse_armor", 0).setCategory(CreativeItemCategory(3))
  discard Item.mDiamondHorseArmor.setIcon("diamond_horse_armor", 0).setCategory(CreativeItemCategory(3))
  discard Item.mLead.setIcon("lead", 0).setCategory(CreativeItemCategory(3))
  discard Item.mNameTag.setIcon("name_tag", 0).setCategory(CreativeItemCategory(3))
  discard Item.mEndCrystal.setIcon("end_crystal", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_spruce.setIcon("spruce_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_birch.setIcon("birch_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_jungle.setIcon("jungle_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_acacia.setIcon("acacia_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mDoor_darkoak.setIcon("dark_oak_door", 0).setCategory(CreativeItemCategory(2))
  discard Item.mChorusFruit.setIcon("chorus_fruit", 0).setCategory(CreativeItemCategory(4))
  discard Item.mChorusFruitPopped.setIcon("chorus_fruit_popped", 0).setCategory(CreativeItemCategory(4))
  discard Item.mDragon_breath.setIcon("dragon_breath", 0).setCategory(CreativeItemCategory(4))
  discard Item.mSplash_potion.setIcon("potion_bottle_splash", 0).setCategory(CreativeItemCategory(4))
  discard Item.mLingering_potion.setIcon("potion_bottle_lingering", 0).setCategory(CreativeItemCategory(4))
  discard Item.mPrismarineShard.setIcon("prismarine_shard", 0).setCategory(CreativeItemCategory(4))
  discard Item.mPrismarineCrystals.setIcon("prismarine_crystals", 0).setCategory(CreativeItemCategory(4))
  discard Item.mCommandBlockMinecart.setIcon("minecart_command_block", 0)
  discard Item.mElytra.setIcon("elytra", 0).setCategory(CreativeItemCategory(3))
  discard Item.mShulkerShell.setIcon("shulker_shell", 0).setCategory(CreativeItemCategory(4))
  discard Item.mTotem.setIcon("totem", 0).setCategory(CreativeItemCategory(3))
  var root = jsonNull()
  var text = ""
  var scope = initJsonUtilScopeMarker("items_client.json")
  if Resource.load(ResourceLocation(path: "items_client.json", fileSystem: ResourceFileSystem(0), unk8: ""), text):
    if jsonParse(text, root, true):
      var items = mget(root, "items")
      var itemsScope = initJsonUtilScopeMarker("items")
      if not items.isNull:
        var offsetsRoot = jsonNull()
        if Resource.load(ResourceLocation(path: "items_offsets_client.json", fileSystem: ResourceFileSystem(0), unk8: ""), text):
          discard jsonParse(text, offsetsRoot, true)
        var offsets = mget(offsetsRoot, "render_offsets")
        for i in 0 ..< 0x200:
          let item = Item.mItems[i]
          if item != nil:
            var data = mget(items, item.name)
            if not data.isNull and data.isObject:
              var itemScope = initJsonUtilScopeMarker(item.name)
              discard item.initClient(data, offsets)
              destruct(itemScope)
      destruct(itemsScope)
  destruct(scope)

proc addCreativeItem(T: typedesc[Item], id: int16, aux: int16) {.impl: "item_addCreativeItem".} =
  Item.mCreativeList.add(initItemInstance(int32(id), 1, int32(aux)))

proc addCreativeItem(T: typedesc[Item], inst: ItemInstance) {.impl: "item_addCreativeItemV2".} =
  Item.mCreativeList.add(initItemInstance(inst))

proc addCreativeItem(T: typedesc[Item], blk: Block, aux: int16) {.impl: "item_addCreativeItemV3".} =
  Item.mCreativeList.add(initItemInstance(int32(blk.blockId.value), 1, int32(aux)))

proc addCreativeItem(T: typedesc[Item], item: Item, aux: int16) {.impl: "item_addCreativeItemV4".} =
  Item.mCreativeList.add(initItemInstance(int32(item.id), 1, int32(aux)))

proc blockItemId(blk: Block): int32 =
  cast[int32](0xffffff00'u32 or uint32(blk.blockId.value))

proc addBlockItems(T: typedesc[Item]) {.impl: "item_addBlockItems".} =
  discard registerItemObj(newAuxDataBlockItem("stone", blockItemId(Block.mStone), Block.mStone)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("dirt", blockItemId(Block.mDirt), Block.mDirt)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("sand", blockItemId(Block.mSand), Block.mSand)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("stained_hardened_clay", blockItemId(Block.mStainedClay), Block.mStainedClay)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newClothBlockItem("wool", blockItemId(Block.mWool), Block.mWool)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newClothBlockItem("carpet", blockItemId(Block.mWoolCarpet), Block.mWoolCarpet)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("log", blockItemId(Block.mLog), Block.mLog)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("fence", blockItemId(Block.mFence), Block.mFence)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("stonebrick", blockItemId(Block.mStoneBrick), Block.mStoneBrick)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newStoneSlabBlockItem("double_stone_slab", blockItemId(Block.mStoneSlab))).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newStoneSlabBlockItem("double_stone_slab2", blockItemId(Block.mStoneSlab2))).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newSaplingBlockItem("sapling", blockItemId(Block.mSapling))).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newLeafBlockItem("leaves", blockItemId(Block.mLeaves), Block.mLeaves)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newLeafBlockItem("leaves2", blockItemId(Block.mLeaves2), Block.mLeaves2)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("sandstone", blockItemId(Block.mSandStone), Block.mSandStone)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("red_sandstone", blockItemId(Block.mRedSandstone), Block.mRedSandstone)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newWoodSlabBlockItem("wooden_slab", blockItemId(Block.mWoodenSlab))).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("yellow_flower", blockItemId(Block.mYellowFlower), Block.mYellowFlower)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("red_flower", blockItemId(Block.mRedFlower), Block.mRedFlower)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("double_plant", blockItemId(Block.mDoublePlant), Block.mDoublePlant)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newWaterLilyBlockItem("waterlily", blockItemId(Block.mWaterlily))).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("sponge", blockItemId(Block.mSponge), Block.mSponge)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newTopSnowBlockItem("snow_layer", blockItemId(Block.mTopSnow))).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("planks", blockItemId(Block.mWoodPlanks), Block.mWoodPlanks)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("quartz_block", blockItemId(Block.mQuartzBlock), Block.mQuartzBlock)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("purpur_block", blockItemId(Block.mPurpurBlock), Block.mPurpurBlock)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("cobblestone_wall", blockItemId(Block.mCobblestoneWall), Block.mCobblestoneWall)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("tallgrass", blockItemId(Block.mTallgrass), Block.mTallgrass)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("brown_mushroom_block", blockItemId(Block.mBrownMushroomBlock), Block.mBrownMushroomBlock)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("red_mushroom_block", blockItemId(Block.mRedMushroomBlock), Block.mRedMushroomBlock)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("log2", blockItemId(Block.mLog2), Block.mLog2)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("end_portal_frame", blockItemId(Block.mEndPortalFrame), Block.mEndPortalFrame)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("anvil", blockItemId(Block.mAnvil), Block.mAnvil)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("monster_egg", blockItemId(Block.mMonsterStoneEgg), Block.mMonsterStoneEgg)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newBlockItem("brewingStandBlock", blockItemId(Block.mBrewingStand))).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newBlockItem("beacon", blockItemId(Block.mBeacon))).setCategory(CreativeItemCategory(4))
  discard registerItemObj(newAuxDataBlockItem("prismarine", blockItemId(Block.mPrismarine), Block.mPrismarine)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newBlockItem("seaLantern", blockItemId(Block.mSeaLantern))).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("concrete", blockItemId(Block.mConcrete), Block.mConcrete)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("concrete_powder", blockItemId(Block.mConcretePowder), Block.mConcretePowder)).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newBlockItem("magma", blockItemId(Block.mMagmaBlock))).setCategory(CreativeItemCategory(1))
  discard registerItemObj(newAuxDataBlockItem("stained_glass", blockItemId(Block.mStainedGlass), Block.mStainedGlass)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newAuxDataBlockItem("stained_glass_pane", blockItemId(Block.mStainedGlassPane), Block.mStainedGlassPane)).setCategory(CreativeItemCategory(2))
  discard registerItemObj(newShulkerBoxBlockItem("shulker_box", blockItemId(Block.mShulkerBox), Block.mShulkerBox)).setCategory(CreativeItemCategory(2)).setMaxStackSize(1)
  for i in 1 .. 255:
    let blk = Block.mBlocks[i]
    if blk != nil:
      let desc = blk.getDescriptionId()
      if desc != "" and Item.mItems[i] == nil:
        let category = blk.getCreativeCategory()
        let item = registerItemObj(newBlockItem(desc, int32(i - 256))).setRequiresWorldBuilder(blk.hasProperty(BlockProperty(0x10000000)))
        item.category = category

proc teardownItems(T: typedesc[Item]) {.impl: "item_teardownItems".} =
  for i in 0 ..< Item.mItems.len:
    Item.mItems[i] = nil
  Item.mItemLookupMap.clear()

proc destroySpeedBonus(self: Item, inst: ItemInstance): float32 {.impl: "item_destroySpeedBonus".} =
  result = 1.0
  if inst.valid and inst.item != nil and not inst.isNull():
    let lvl = EnchantUtils.getEnchantLevel(15, inst)
    result = 0.0
    if lvl > 0:
      result = float32(lvl) * float32(lvl) + 1.0'f32

proc construct(self: Item, name: string, id: int16) {.impl: "item_construct".} =
  self.maxStackSize = 64
  self.textureAtlasFile = "atlas.items"
  self.frameCount = 1
  self.animatesInToolbar = false
  self.id = id + 0x100
  self.descriptionId = Item.ICON_DESCRIPTION_PREFIX & name
  self.name = name
  self.mirroredArt = false
  self.maxDamage = 0
  self.glint = false
  self.handEquipped = false
  self.stackedByData = false
  self.requiresWorldBuilder = false
  self.maxUseDuration = 0
  self.explodable = true
  self.shouldDespawn = true
  self.offhandAllowed = false
  self.unk2b = false
  self.blockId = BlockID.AIR
  self.useAnimation = UseAnimation(0)
  self.category = CreativeItemCategory(4)
  self.unk34 = 0
  self.hoverTextColorFormat = nil
  self.icon = nil
  self.atlasItem = nil
  self.unk44 = false
  self.unk48 = 0.0
  self.unk4c = 0.0
  self.unk50 = 0.0
  self.unk54 = 0.0
  self.unk58 = 0.0
  self.unk5c = 0.0
  self.unk60 = 1.0
  self.foodComponent = nil
  self.seedComponent = nil
  self.cameraComponent = nil

proc getMaxStackSize(self: Item, inst: ItemInstance): uint8 {.impl: "item_getMaxStackSize".} =
  self.maxStackSize

proc inventoryTick(self: Item, inst: var ItemInstance, level: Level, owner: Entity, slot: int32, selected: bool) {.impl: "item_inventoryTick".} =
  discard

proc onCraftedBy(self: Item, inst: var ItemInstance, level: Level, player: Player) {.impl: "item_onCraftedBy".} =
  discard

proc getCooldownType(self: Item): int32 {.impl: "item_getCooldownType".} = -1

proc getCooldownTime(self: Item): int32 {.impl: "item_getCooldownTime".} = 0

proc getInteractText(self: Item, player: Player): string {.impl: "item_getInteractText".} =
  result = ""
  if player.isRiding():
    let boost = player.getRide().getBoostableComponent()
    if boost != nil:
      discard boost[].itemUseText(player, result)

proc setMaxStackSize(self: Item, size: uint8): Item {.impl: "item_setMaxStackSize".} =
  self.maxStackSize = size
  self

proc setRequiresWorldBuilder(self: Item, v: bool): Item {.impl: "item_setRequiresWorldBuilder".} =
  self.requiresWorldBuilder = v
  self

proc canBeDepleted(self: Item): bool {.impl: "item_canBeDepleted".} =
  if self.maxDamage < 1:
    return false
  not self.stackedByData

proc getIcon(self: Item, aux: int32, frame: int32, inventory: bool): ptr TextureUVCoordinateSet {.impl: "item_getIcon".} =
  if self.atlasItem == nil:
    return self.icon
  var f = if aux > -1: aux else: 0
  if aux >= 0x10:
    f = 0xf
  addr self.atlasItem.uvs[f][0]

proc setIcon(self: Item, uv: var TextureUVCoordinateSet): Item {.impl: "item_setIcon".} =
  self.icon = addr uv
  self

proc setIcon(self: Item, name: string, index: int32): Item {.impl: "item_setIconV2".} =
  self.icon = firstUv(Item.getTextureItem(name)[], index)
  self

proc getBlockShape(self: Item): int32 {.impl: "item_getBlockShape".} = -1

proc isMirroredArt(self: Item): bool {.impl: "item_isMirroredArt".} =
  self.mirroredArt

proc setIsMirroredArt(self: Item, v: bool) {.impl: "item_setIsMirroredArt".} =
  self.mirroredArt = v

proc updateCustomBlockEntityTag(self: Item, region: BlockSource, inst: var ItemInstance, pos: var BlockPos): bool {.impl: "item_updateCustomBlockEntityTag".} =
  let be = region.getBlockEntity(pos)
  if be == nil:
    return false
  if not inst.hasUserData():
    return false
  let data = inst.getUserData()
  let tag = data.clone()
  tag.putInt("x", pos.x)
  tag.putInt("y", pos.y)
  tag.putInt("z", pos.z)
  if data.contains("BlockEntityTag", TagType(10)):
    let custom = data.getCompound("BlockEntityTag")
    for key, value in custom.tags.pairs:
      tag.put(key, value.copy())
  if be.isCustomNameSaved():
    if inst.hasCustomHoverName():
      tag.putString("CustomName", inst.getCustomName())
  be.load(tag)
  be.loadBlockData(tag, region)
  be.setChanged()
  true

proc use(self: Item, inst: var ItemInstance, player: Player): ptr ItemInstance {.impl: "item_use".} =
  if self.foodComponent != nil:
    self.foodComponent[].use(inst, player)
  if self.cameraComponent != nil:
    self.cameraComponent.use(inst, player)
  if player.isRiding():
    if player.ride.getBoostableComponent() != nil:
      discard player.ride.getBoostableComponent()[].onItemInteract(inst, player)
  inst.startCoolDown(player)
  addr inst

proc useOn(self: Item, inst: var ItemInstance, entity: Entity, x: int32, y: int32, z: int32, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "item_useOn".} =
  var f = face
  if self.requiresWorldBuilder and not entity.isWorldBuilder():
    return false
  var placePos = BlockPos(x: x, y: y, z: z)
  if not self.calculatePlacePos(inst, entity, f, placePos):
    return false
  if not self.unk2b:
    if not self.checkUseOnPermissions(entity, inst, f, BlockPos(x: x, y: y, z: z)):
      return false
  self.useOn(inst, entity, placePos, f, clickX, clickY, clickZ)

proc checkUseOnPermissions(self: Item, entity: Entity, inst: var ItemInstance, face: int8, pos: BlockPos): bool {.impl: "item_checkUseOnPermissions".} =
  entity.getRegion().checkBlockPermissions(entity, pos, face, addr inst, false)

proc calculatePlacePos(self: Item, inst: var ItemInstance, entity: Entity, face: var int8, pos: var BlockPos): bool {.impl: "item_calculatePlacePos".} = true

proc useOn(self: Item, inst: var ItemInstance, entity: Entity, pos: BlockPos, face: int8, clickX: float32, clickY: float32, clickZ: float32): bool {.impl: "item_useOnV2".} =
  if self.foodComponent != nil:
    result = self.foodComponent[].useOn(inst, entity, pos, face, Vec3(x: clickX, y: clickY, z: clickZ))
  if self.seedComponent != nil:
    if self.seedComponent[].useOn(inst, entity, pos, face, Vec3(x: clickX, y: clickY, z: clickZ)):
      result = true
  if self.cameraComponent != nil:
    if self.cameraComponent.useOn(inst, entity, pos, face, Vec3(x: clickX, y: clickY, z: clickZ)):
      result = true

proc dispense(self: Item, region: BlockSource, container: Container, slot: int32, pos: Vec3, face: int8): bool {.impl: "item_dispense".} = false

proc useTimeDepleted(self: Item, inst: var ItemInstance, level: Level, player: Player) {.impl: "item_useTimeDepleted".} =
  if self.foodComponent != nil:
    let res = self.foodComponent[].useTimeDepleted(inst, player, level)
    if res != nil:
      discard inst.assign(initItemInstance(res))

proc releaseUsing(self: Item, inst: var ItemInstance, player: Player, durationLeft: int32) {.impl: "item_releaseUsing".} =
  if self.cameraComponent != nil:
    self.cameraComponent.releaseUsing(inst, player, durationLeft)

proc getDestroySpeed(self: Item, inst: ItemInstance, blk: Block): float32 {.impl: "item_getDestroySpeed".} = 1.0

proc canDestroySpecial(self: Item, blk: Block): bool {.impl: "item_canDestroySpecial".} = false

proc getLevelDataForAuxValue(self: Item, aux: int32): int32 {.impl: "item_getLevelDataForAuxValue".} = 0

proc isStackedByData(self: Item): bool {.impl: "item_isStackedByData".} =
  self.stackedByData

proc setCategory(self: Item, category: CreativeItemCategory): Item {.impl: "item_setCategory".} =
  self.category = category
  self

proc getMaxDamage(self: Item): int32 {.impl: "item_getMaxDamage".} =
  int32(self.maxDamage)

proc getAttackDamage(self: Item): int32 {.impl: "item_getAttackDamage".} = 0

proc hurtEnemy(self: Item, inst: var ItemInstance, target: Mob, attacker: Mob) {.impl: "item_hurtEnemy".} =
  inst.hurtAndBreak(2, attacker)

proc interactEnemy(self: Item, inst: var ItemInstance, target: Mob, player: Player): bool {.impl: "item_interactEnemy".} = false

proc mineBlock(self: Item, inst: var ItemInstance, blockId: BlockID, x: int32, y: int32, z: int32, owner: Entity): bool {.impl: "item_mineBlock".} =
  let blk = Block.mBlocks[blockId.value]
  if blk != nil and blk.canHurtAndBreakItem():
    inst.hurtAndBreak(2, owner)
  true

proc setHandEquipped(self: Item): Item {.impl: "item_setHandEquipped".} =
  self.handEquipped = true
  self

proc isHandEquipped(self: Item): bool {.impl: "item_isHandEquipped".} =
  self.handEquipped

proc isArmor(self: Item): bool {.impl: "item_isArmor".} = false

proc isDye(self: Item): bool {.impl: "item_isDye".} = false

proc allowOffhand(self: Item): bool {.impl: "item_allowOffhand".} =
  self.offhandAllowed

proc isGlint(self: Item, inst: ItemInstance): bool {.impl: "item_isGlint".} =
  if inst.isEnchanted():
    return true
  self.glint

proc isThrowable(self: Item): bool {.impl: "item_isThrowable".} = false

proc canDestroyInCreative(self: Item): bool {.impl: "item_canDestroyInCreative".} = true

proc isDestructive(self: Item, aux: int32): bool {.impl: "item_isDestructive".} = false

proc buildDescriptionName(self: Item, inst: ItemInstance): string {.impl: "item_buildDescriptionName".} =
  I18n.get(self.descriptionId & ".name")

proc buildEffectDescriptionName(self: Item, inst: ItemInstance): string {.impl: "item_buildEffectDescriptionName".} =
  result = ""
  if not inst.isEnchanted():
    return
  let names = inst.getEnchantsFromUserData().getEnchantNames()
  var first = true
  for name in names:
    if first:
      first = false
    else:
      result.add("\n")
    result.add(formatGray & name)
  result.add(formatReset)

proc appendFormattedHovertext(self: Item, inst: ItemInstance, level: Level, text: var string, showCategory: bool) {.impl: "item_appendFormattedHovertext".} =
  let enchanted = inst.isEnchanted()

  var color = ""
  if inst.isEnchantingBook():
    color = formatYellow
  elif enchanted:
    color = formatAqua
  else:
    color = formatWhite
  text.add(color & inst.getHoverName())
  if enchanted:
    let names = inst.getEnchantsFromUserData().getEnchantNames()
    text.add(formatGray)
    for name in names:
      text.add(Util.NEW_LINE & name)
    text.add(formatReset)

proc readUserData(self: Item, inst: var ItemInstance, input: IDataInput) {.impl: "item_readUserData".} =
  var n = int(cast[uint16](input.readShort()))
  # a length beyond the remaining bytes cannot be real
  if n > int(input.numBytesLeft()): n = 0
  if n != 0:
    var buf = newString(n)
    discard input.readBytes(addr buf[0], uint32(n))
    let sin = StringByteInput(idx: 0, size: int32(buf.len), buffer: addr buf)
    let tag = NbtIo.read(sin)
    if tag != nil:
      inst.setUserData(tag)
  inst.deserializeComponents(input)

proc writeUserData(self: Item, inst: ItemInstance, output: IDataOutput) {.impl: "item_writeUserData".} =
  if inst.getUserData() == nil:
    output.writeShort(0)
  else:
    var buf = ""
    let sout = StringByteOutput(buffer: addr buf)
    let tag = inst.getUserData()
    if tag != nil:
      Tag.writeNamedTag(tag.getName(), tag, sout)
    output.writeShort(cast[int16](uint16(buf.len and 0xffff)))
    output.writeBytes(if buf.len > 0: addr buf[0] else: nil, uint32(buf.len))
  inst.serializeComponents(output)

proc setStackedByData(self: Item, v: bool): Item {.impl: "item_setStackedByData".} =
  self.stackedByData = v
  self

proc setMaxDamage(self: Item, damage: int32): Item {.impl: "item_setMaxDamage".} =
  self.maxDamage = cast[int16](uint16(damage and 0xffff))
  self

proc getTextureUVCoordinateSet(T: typedesc[Item], name: string, index: int32): TextureUVCoordinateSet {.impl: "item_getTextureUVCoordinateSet".} =
  Item.mItemTextureAtlas.getTextureItem(name).uvs[index][0]

proc getTextureItem(T: typedesc[Item], name: string): ptr TextureAtlasItem {.impl: "item_getTextureItem".} =
  addr Item.mItemTextureAtlas.getTextureItem(name)

proc getEnchantSlot(self: Item): int32 {.impl: "item_getEnchantSlot".} =
  if self.id == Item.mBook.id or self.id == Item.mEnchanted_book.id:
    return 0x7fff
  0

proc getEnchantValue(self: Item): int32 {.impl: "item_getEnchantValue".} =
  int32(self.id == Item.mBook.id)

proc isComplex(self: Item): bool {.impl: "item_isComplex".} = false

proc getDamageChance(self: Item, unbreaking: int32): int32 {.impl: "item_getDamageChance".} =
  100 div (unbreaking +% 1)

proc lookupByName(T: typedesc[Item], name: string, ignoreCase: bool): Item {.impl: "item_lookupByName".} =
  if name.len == 0:
    return nil
  var key = name
  if ignoreCase:
    key = Util.toLower(name)
  if Item.mItemLookupMap.contains(key):
    return Item.mItemLookupMap.getOrDefault(key)
  if key.find("minecraft:") == 0:
    key = key[10 .. ^1]
    if Item.mItemLookupMap.contains(key):
      return Item.mItemLookupMap.getOrDefault(key)
  if key.find("item.") == -1:
    let prefixed = "item." & key
    if Item.mItemLookupMap.contains(prefixed):
      return Item.mItemLookupMap.getOrDefault(prefixed)
  if key.find("tile.") == -1:
    let prefixed = "tile." & key
    if Item.mItemLookupMap.contains(prefixed):
      return Item.mItemLookupMap.getOrDefault(prefixed)
  nil

proc textMatch(T: typedesc[Item], a: string, b: string, ignoreCase: bool): bool {.impl: "item_textMatch".} =
  if ignoreCase:
    return Util.toLower(a) == b
  a == b
