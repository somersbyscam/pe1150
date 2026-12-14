import api
import game/blocks/blockstypes

proc construct(self: CauldronBlock, name: string, id: int32) {.impl: "cauldronblock_construct".} =
  construct(EntityBlock(self), name, id, Material.getMaterial(MaterialType(4)))
  self.renderLayer = BlockRenderLayer(3)
  self.setSolid(false)
  self.setTicking(false)
  self.properties = BlockProperty(0)
  self.unk20 = true
  self.blockEntityType = BlockEntityType(0x10)
  let t = self.material.getTranslucency()
  Block.mTranslucency[id] = if 0.8'f32 < t: t else: 0.8'f32

proc addCollisionShapes(self: CauldronBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB], entity: Entity): bool {.impl: "cauldronblock_addCollisionShapes".} =
  self.addAABBs(region, pos, intersectTestBox, shapes)
  true

proc addAABBs(self: CauldronBlock, region: BlockSource, pos: BlockPos, intersectTestBox: ptr AABB, shapes: var seq[AABB]) {.impl: "cauldronblock_addAABBs".} =
  var box = initAABB(Vec3.ZERO, Vec3(x: 1'f32, y: 0.3125'f32, z: 1'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3.ZERO, Vec3(x: 0.125'f32, y: 1'f32, z: 1'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3.ZERO, Vec3(x: 1'f32, y: 1'f32, z: 0.125'f32))
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3(x: 0.875'f32, y: 0'f32, z: 0'f32), Vec3.ONE)
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)
  box.set(Vec3(x: 0'f32, y: 0'f32, z: 0.875'f32), Vec3.ONE)
  box.move(initVec3(pos))
  discard self.addAABB(box, intersectTestBox, shapes)

proc updateShape(self: CauldronBlock, region: BlockSource, pos: BlockPos) {.impl: "cauldronblock_updateShape".} =
  self.setVisualShape(Vec3.ZERO, Vec3.ONE)

proc canProvideSupport(self: CauldronBlock, region: BlockSource, pos: BlockPos, face: int8, supportType: BlockSupportType): bool {.impl: "cauldronblock_canProvideSupport".} =
  face == 1 and (int32(supportType) == 1 or int32(supportType) == 2)

proc clampLevel(level: int32): int32 =
  result = CauldronBlock.MIN_FILL_LEVEL
  if result < level:
    result = level
  if CauldronBlock.MAX_FILL_LEVEL < level:
    result = CauldronBlock.MAX_FILL_LEVEL

proc handleEntityInside(self: CauldronBlock, region: BlockSource, pos: BlockPos, entity: Entity, current: var Vec3) {.impl: "cauldronblock_handleEntityInside".} =
  let data = region.getData(pos)
  let base = CauldronBlock.BASE_WATER_PIXEL
  let perLevel = CauldronBlock.PIXEL_PER_LEVEL
  if not region.getLevel2().isClientSide():
    let level = int32(stateValue(self, 0x10, data))
    let burning = entity.isOnFire()
    if 0 < level and burning and
        entity.aabb.min.y <= (float32(perLevel * level) + float32(base)) * 0.0625'f32 + float32(pos.y):
      current.y = 0.1'f32
      let lowered = clampLevel(level - 1)
      let st = self.getBlockState(BlockStateBlockStates(0x10))

      let d = uint8(not st.getMask() and uint32(uint8(level and 0xff)) and 0xff) or blockStateShift(st, cast[uint32](lowered))
      discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: d), 3, entity)

proc setWaterLevel(self: CauldronBlock, region: BlockSource, pos: BlockPos, aux: uint8, level: int32, entity: Entity) {.impl: "cauldronblock_setWaterLevel".} =
  let st = self.getBlockState(BlockStateBlockStates(0x10))
  let d = uint8(not st.getMask() and uint32(aux) and 0xff) or blockStateShift(st, cast[uint32](clampLevel(level)))
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: d), 3, entity)

proc clearContents(be: CauldronBlockEntity) =
  be.potionId = -1
  be.setChanged()
  be.setCustomColor(Color.NIL)

proc use(self: CauldronBlock, player: Player, pos: BlockPos): bool {.impl: "cauldronblock_use".} =
  let region = player.getRegion()
  if region.getLevel2().isClientSide():
    return true
  var cur = initItemInstance(player.getSelectedItem()[])
  let found = region.getBlockEntity(pos)
  if found == nil:
    return false
  let be = CauldronBlockEntity(found)
  let data = region.getData(pos)
  let level = int32(stateValue(self, 0x10, data))
  let maxFill = CauldronBlock.MAX_FILL_LEVEL
  let hasWater = level != 0
  let hasPotion = if level == 0: false else: -1 < be.potionId
  let custom = be.unkb4
  let shown = if custom: -2'i16 else: cast[int16](uint16(cast[uint32](be.potionId) and 0xffff'u32))
  let packet = newEventPacket(player, shown, cast[uint32](be.getCustomColor().toARGB()), int16(level))
  player.sendEventPacket(packet)
  if cur.valid and cur.item != nil and not cur.isNull():
    let notPotion = not hasPotion
    let plainWater = hasWater and notPotion
    let cleanWater = (not custom) and plainWater
    block body:
      if cur.item == Item.mBucket and int32(cur.getAuxValue()) == int32(Block.mFlowingWater.blockId.value):
        var empty = initItemInstance(Item.mBucket, 1)
        if level == 0 or notPotion:
          self.useInventory(player, cur, empty, 1)
          clearContents(be)
          self.setWaterLevel(region, pos, data, CauldronBlock.MAX_FILL_LEVEL - 1, player)
          self.setWaterLevel(region, pos, data, CauldronBlock.MAX_FILL_LEVEL, player)
          if not (cleanWater and maxFill <= level):
            self.spawnCauldronEvent(region, pos, LevelEvent(0xdb2))
        elif hasPotion:
          self.useInventory(player, cur, empty, 1)
          self.setWaterLevel(region, pos, data, CauldronBlock.MIN_FILL_LEVEL, nil)
          self.spawnCauldronEvent(region, pos, LevelEvent(0xdad))
        break body
      if cur.item == Item.mBucket and cur.getAuxValue() == 0:
        if level == 0 or hasPotion or level < maxFill:
          break body
        var water = initItemInstance(Item.mBucket, 1, int32(Block.mFlowingWater.blockId.value))
        self.useInventory(player, cur, water, 1)
        clearContents(be)
        self.setWaterLevel(region, pos, data, CauldronBlock.MIN_FILL_LEVEL, player)
        self.spawnCauldronEvent(region, pos, LevelEvent(0xdb3))
        break body
      if level < 2 or cur.item != Item.mGlass_bottle:
        if cur.item == Item.mArrow:
          let aux = cur.getAuxValue()
          if not ((aux != 0 or level == 0) or notPotion) and 4 < be.potionId:
            var doses = 1'i32
            if 2 < level:
              doses = level - 2
            if doses < 0:
              doses = 0
            var count = doses * 16
            if int32(cur.count) <= doses * 16:
              count = int32(cur.count)
            var tipped = initItemInstance(Item.mArrow, count, be.potionId + 1)
            self.useInventory(player, cur, tipped, count)
            let rest = level - ((count + 15) div 16)
            if rest < 3:
              be.potionId = -1
              be.setChanged()
            self.setWaterLevel(region, pos, data, (if 2 < rest: rest else: 0'i32), player)
            break body
        if cur.item == Item.mPotion or cur.item == Item.mSplash_potion or cur.item == Item.mLingering_potion:
          let aux = cur.getAuxValue()
          if aux < 1:
            if aux != 0:
              break body
            var bottle = initItemInstance(Item.mGlass_bottle, 1)
            if level == 0 or notPotion:
              self.useInventory(player, cur, bottle, 1)
              clearContents(be)

              self.setWaterLevel(region, pos, data, int32(data) + 2, player)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdb2))
            elif hasPotion:
              self.useInventory(player, cur, bottle, 1)
              self.setWaterLevel(region, pos, data, CauldronBlock.MIN_FILL_LEVEL, nil)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdad))
          else:
            let same = hasPotion and be.potionId == int32(aux)
            if hasWater and (not same or maxFill <= level):
              if same:
                break body
              var bottle = initItemInstance(Item.mGlass_bottle, 1, 0)
              self.useInventory(player, cur, bottle, 1)
              self.setWaterLevel(region, pos, data, CauldronBlock.MIN_FILL_LEVEL, nil)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdad))
              clearContents(be)
            else:
              be.potionId = int32(aux)
              be.setChanged()
              be.setPotionType(PotionItem(cur.item).getPotionType())
              self.setWaterLevel(region, pos, data, level + 2, player)
              var bottle = initItemInstance(Item.mGlass_bottle, 1, 0)
              self.useInventory(player, cur, bottle, 1)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdb0))
          break body
        if level != 0 and not hasPotion:
          if cur.isArmorItem():
            if ArmorItem(cur.item).modelIndex == 0:
              if cleanWater:
                ArmorItem(cur.item).clearColor(cur)
                self.setWaterLevel(region, pos, data, level - 1, player)
                self.setSelectedItemOrAdd(player, cur)
                self.spawnCauldronEvent(region, pos, LevelEvent(0xdaf))
              else:
                ArmorItem(cur.item).setColor(cur, be.getCustomColor())
                self.setWaterLevel(region, pos, data, level - 1, player)
                self.setSelectedItemOrAdd(player, cur)
                self.spawnCauldronEvent(region, pos, LevelEvent(0xdae))
              if level < 2:
                clearContents(be)
          elif cur.isHorseArmorItem():
            if cleanWater:
              HorseArmorItem(cur.item).clearColor(cur)
              self.setWaterLevel(region, pos, data, level - 1, player)
              self.setSelectedItemOrAdd(player, cur)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdaf))
            else:
              HorseArmorItem(cur.item).setColor(cur, be.getCustomColor())
              self.setWaterLevel(region, pos, data, level - 1, player)
              self.setSelectedItemOrAdd(player, cur)
              self.spawnCauldronEvent(region, pos, LevelEvent(0xdae))
            if level < 2:
              clearContents(be)
          elif cur.item == Item.mDye_powder:
            var dye = initItemInstance(cur)
            if not player.isInCreativeMode():
              self.decrementStack(player, cur)
            dye.count = uint8(dye.getMaxStackSize() != 0)
            be.setItem(2, dye)
            be.mixDyes()
            self.setWaterLevel(region, pos, data, level - 1, player)
            self.setWaterLevel(region, pos, data, level, player)
            self.spawnCauldronEvent(region, pos, LevelEvent(0xdb4))
      else:
        if plainWater:
          var potion = initItemInstance(Item.mPotion, 1, 0)
          self.useInventory(player, cur, potion, 1)
          self.spawnCauldronEvent(region, pos, LevelEvent(0xdb3))
        elif hasPotion:
          var potion = initItemInstance(Potion.getBasePotion(be.getPotionType()), 1, be.potionId)
          self.useInventory(player, cur, potion, 1)
          self.spawnCauldronEvent(region, pos, LevelEvent(0xdb1))
        if level < 3:
          clearContents(be)
        self.setWaterLevel(region, pos, data, level - 2, player)
    player.setSelectedItem(cur)
  true

proc useInventory(self: CauldronBlock, player: Player, current: var ItemInstance, replacement: var ItemInstance, count: int32) {.impl: "cauldronblock_useInventory".} =
  if not player.abilities.getBool(Abilities.INSTABUILD):
    current.remove(count)
    if current.count == 0:
      discard current.assign(replacement)
      if not player.isLocalPlayer():
        player.sendInventory()
      return
  if not player.isLocalPlayer():
    player.sendInventory()
    let packet = AddItemPacket(unk4: 2, unk8: 1, item: initItemInstance(replacement))
    player.getRegion().getLevel2().getPacketSender().send(player.clientId, packet)
  else:
    if not player.getSupplies().add(replacement, true):
      player.drop(replacement, false)

proc spawnCauldronEvent(self: CauldronBlock, region: BlockSource, pos: BlockPos, event: LevelEvent) {.impl: "cauldronblock_spawnCauldronEvent".} =
  let be = region.getBlockEntity(pos)
  let level = int32(stateValue(self, 0x10, region.getData(pos)))
  if be != nil and be.isType(BlockEntityType(0x10)):
    let y = float32(level) * 0.125'f32 + 0.375'f32
    var p = initVec3(pos)
    p.x = p.x + 0.5'f32
    p.y = y + p.y
    p.z = 0.5'f32 + p.z
    region.getLevel2().broadcastLevelEvent(event, p, CauldronBlockEntity(be).getColor().toARGB(), nil)

proc explodeCauldronContents(self: CauldronBlock, region: BlockSource, pos: BlockPos, aux: uint8) {.impl: "cauldronblock_explodeCauldronContents".} =
  let level = clampLevel(CauldronBlock.MIN_FILL_LEVEL)
  discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: stateWith(self, 0x10, aux, cast[uint32](level))), 3, nil)
  self.spawnCauldronEvent(region, pos, LevelEvent(0xdad))

proc sendSlotPacket(player: Player, item: ItemInstance) =
  let slot = player.getSupplies().getSelectedSlot().slot
  let packet = ReplaceItemInSlotPacket(unk4: 2, unk8: 1, item: initItemInstance(item), slot: slot)
  player.getRegion().getLevel().getPacketSender().send(player.clientId, packet)

proc setSelectedItemOrAdd(self: CauldronBlock, player: Player, item: var ItemInstance) {.impl: "cauldronblock_setSelectedItemOrAdd".} =
  let sel = player.getSelectedItem()
  if sel.valid and sel.item != nil:
    if not sel[].isNull():
      player.setSelectedItem(item)
  if not player.isLocalPlayer():
    sendSlotPacket(player, item)

proc decrementStack(self: CauldronBlock, player: Player, item: var ItemInstance) {.impl: "cauldronblock_decrementStack".} =
  item.remove(1)
  if not player.isLocalPlayer():
    sendSlotPacket(player, item)

proc getWaterLevel(T: typedesc[CauldronBlock], aux: uint8): int32 {.impl: "cauldronblock_getWaterLevel".} =
  clampLevel(int32(aux))

proc handleRain(self: CauldronBlock, region: BlockSource, pos: BlockPos, downfall: float32) {.impl: "cauldronblock_handleRain".} =
  if not (randUnit(region.getLevel2().getRandom()) * 0.5'f32 > downfall):
    let data = region.getData(pos)
    let be = region.getBlockEntity(pos)
    if (data == 0 or be == nil or (CauldronBlockEntity(be).potionId < 0 and not CauldronBlockEntity(be).unkb4)) and
        int32(data) < CauldronBlock.MAX_FILL_LEVEL:
      discard region.setBlockAndData(pos, FullBlock(id: self.blockId, data: data + 1), 3, nil)

proc getResource(self: CauldronBlock, random: var Random, aux: int32, bonusLevel: int32): int32 {.impl: "cauldronblock_getResource".} =
  int32(Item.mCauldron.id)

proc asItemInstance(self: CauldronBlock, region: BlockSource, pos: BlockPos, aux: int32): ItemInstance {.impl: "cauldronblock_asItemInstance".} =
  initItemInstance(Item.mCauldron, 1)

proc hasComparatorSignal(self: CauldronBlock): bool {.impl: "cauldronblock_hasComparatorSignal".} =
  true

proc getComparatorSignal(self: CauldronBlock, region: BlockSource, pos: BlockPos, face: int8, aux: int32): int32 {.impl: "cauldronblock_getComparatorSignal".} =
  (int32(stateValue(self, 0x10, uint8(aux and 0xff))) + 1) shr 1

proc getSilkTouchItemInstance(self: CauldronBlock, aux: uint8): ItemInstance {.impl: "cauldronblock_getSilkTouchItemInstance".} =
  initItemInstance(Item.mCauldron)

proc animateTick(self: CauldronBlock, region: BlockSource, pos: BlockPos, random: var Random) {.impl: "cauldronblock_animateTick".} =
  let be = region.getBlockEntity(pos)
  if be != nil and be.isType(BlockEntityType(0x10)):
    let level = int32(stateValue(self, 0x10, region.getData(pos)))
    if CauldronBlock.MIN_FILL_LEVEL < level and -1 < CauldronBlockEntity(be).potionId:
      let y = float32(level) * 0.125'f32 + 0.375'f32
      let color = CauldronBlockEntity(be).getPotionColor()
      let lvl = region.getLevel2()
      let argb = color.toARGB()
      let r1 = randUnit(lvl.getRandom())
      let r2 = randUnit(lvl.getRandom())
      let p = Vec3(x: r1 + float32(pos.x), y: float32(pos.y) + y, z: r2 + float32(pos.z))
      discard lvl.addParticle(ParticleType(0x1a), p, Vec3.ZERO, argb)

proc spawnPotionParticles(T: typedesc[CauldronBlock], level: Level, pos: Vec3, random: var Random, color: int32, count: int32) {.impl: "cauldronblock_spawnPotionParticles".} =
  for i in 0 ..< max(count, 0):
    let r1 = randUnit(level.getRandom())
    let r2 = randUnit(level.getRandom())
    let p = Vec3(x: r1 + -0.5'f32 + pos.x, y: pos.y, z: pos.z + -0.5'f32 + r2)
    discard level.addParticle(ParticleType(0x1a), p, Vec3.ZERO, color)

proc spawnSplashParticles(T: typedesc[CauldronBlock], level: Level, pos: Vec3, random: var Random, color: int32, count: int32) {.impl: "cauldronblock_spawnSplashParticles".} =
  let c = cast[uint32](color)
  let k = cast[float32](0x3b808081'u32)
  let o = 0.3'f32
  let r = float32(int32((c shr 16) and 0xff)) * k + o
  let g = float32(int32((c shr 8) and 0xff)) * k + o
  let b = float32(int32(c and 0xff)) * k + o
  let a = float32(int32(c shr 24)) * k
  let lo = 0'f32
  let hi = 1'f32
  let col = Color(r: min(max(lo, r), hi), g: min(max(lo, g), hi), b: min(max(lo, b), hi), a: min(max(lo, a), hi))
  let argb = col.toARGB()
  for i in 0 ..< max(count, 0):
    let r1 = randUnit(level.getRandom())
    let r2 = randUnit(level.getRandom())
    let p = Vec3(x: pos.x + -0.25'f32 + r1 * 0.5'f32, y: pos.y + -0.25'f32, z: pos.z + -0.25'f32 + r2 * 0.5'f32)
    discard level.addParticle(ParticleType(1), p, Vec3.ZERO, argb)

proc spawnBubbleParticles(T: typedesc[CauldronBlock], level: Level, pos: Vec3, random: var Random, color: int32, count: int32) {.impl: "cauldronblock_spawnBubbleParticles".} =
  for i in 0 ..< max(count, 0):
    let r1 = randUnit(level.getRandom())
    let r2 = randUnit(level.getRandom())
    let p = Vec3(x: pos.x + -0.35'f32 + r1 * 0.7'f32, y: pos.y + -0.15'f32, z: pos.z + -0.35'f32 + r2 * 0.7'f32)
    discard level.addParticle(ParticleType(1), p, Vec3.ZERO, 0)

proc getExtraRenderLayers(self: CauldronBlock): int32 {.impl: "cauldronblock_getExtraRenderLayers".} =
  2

proc destruct(self: CauldronBlock) {.impl: "cauldronblock_destruct".} =
  Block_destruct(self)

proc isInteractiveBlock(self: CauldronBlock): bool {.impl: "cauldronblock_isInteractiveBlock".} =
  true
