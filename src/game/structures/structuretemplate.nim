import std/strutils
import api
import game/entity/entitytypes

proc destruct(self: StructureTemplate) {.impl: "structuretemplate_destruct".} =
  discard

proc mirrorRotate(x, y, z: float32, mirror: Mirror, rotation: Rotation): Vec3 =
  var fx = x
  var fz = z
  if int32(mirror) == 2:
    fx = -fx
  elif int32(mirror) == 1:
    fz = -fz
  case int32(rotation)
  of 3: Vec3(x: fz, y: y, z: -fx)
  of 2: Vec3(x: -fx, y: y, z: -fz)
  of 1: Vec3(x: -fz, y: y, z: fx)
  else: Vec3(x: fx, y: y, z: fz)

proc transformed(pos: BlockPos, mirror: Mirror, rotation: Rotation): BlockPos =
  let v = mirrorRotate(float32(pos.x), float32(pos.y), float32(pos.z), mirror, rotation)
  result.construct(v.x, v.y, v.z)

proc zeroPosition(pos: BlockPos, mirror: Mirror, rotation: Rotation, sizeX: int32, sizeZ: int32): BlockPos =
  let sx = sizeX -% 1
  let sz = sizeZ -% 1
  let mx = if int32(mirror) == 2: sx else: 0'i32
  let mz = if int32(mirror) == 1: sz else: 0'i32
  result = pos
  case int32(rotation)
  of 0:
    result.x = pos.x +% mx
    result.z = pos.z +% mz
  of 1:
    result.x = (pos.x +% sz) -% mz
    result.z = pos.z +% mx
  of 2:
    result.x = (sx -% mx) +% pos.x
    result.z = (sz -% mz) +% pos.z
  of 3:
    result.x = mz +% pos.x
    result.z = (sx -% mx) +% pos.z
  else:
    discard

proc boxValid(box: BoundingBox): bool {.inline.} =
  box.x0 <= box.x1 and box.y0 <= box.y1 and box.z0 <= box.z1

proc boxHas(box: BoundingBox, x, y, z: int32): bool {.inline.} =
  box.x0 <= x and x <= box.x1 and box.z0 <= z and z <= box.z1 and box.y0 <= y and y <= box.y1

proc stateShift(st: BlockState): uint32 {.inline.} =
  (st.endBit + 1'u32 - st.numBits) and 0x1f

proc construct(self: StructureTemplate) {.impl: "structuretemplate_construct".} =
  self.author = ""
  self.size = BlockPos()
  construct(self.palette)
  self.blocks = @[]
  self.entities = @[]

proc construct(self: StructureTemplate, other: StructureTemplate) {.impl: "structuretemplate_constructV2".} =
  self.author = other.author
  self.size = other.size
  self.palette = other.palette
  self.blocks = @[]
  self.entities = @[]
  for i in 0 ..< other.blocks.len:
    var info: StructureBlockInfo
    info.construct(other.blocks[i])
    self.blocks.add info
  for i in 0 ..< other.entities.len:
    var info: StructureEntityInfo
    info.construct(other.entities[i])
    self.entities.add info

proc assign(self: StructureTemplate, other: StructureTemplate): StructureTemplate {.impl: "structuretemplate_assign".} =
  self.author = other.author
  self.size = other.size
  self.palette = other.palette
  self.blocks.setLen(0)
  self.entities.setLen(0)
  for i in 0 ..< other.blocks.len:
    var info: StructureBlockInfo
    info.construct(other.blocks[i])
    self.blocks.add info
  for i in 0 ..< other.entities.len:
    var info: StructureEntityInfo
    info.construct(other.entities[i])
    self.entities.add info
  self

proc calculateConnectedPosition(self: StructureTemplate, settings: StructureSettings, pos: BlockPos, otherSettings: StructureSettings, otherPos: BlockPos): BlockPos {.impl: "structuretemplate_calculateConnectedPosition".} =
  let a = transformed(pos, settings.getMirror(), settings.getRotation())
  let b = transformed(otherPos, otherSettings.getMirror(), otherSettings.getRotation())
  BlockPos(x: a.x -% b.x, y: a.y -% b.y, z: a.z -% b.z)

proc calculateRelativePosition(self: StructureTemplate, pos: BlockPos, settings: StructureSettings): BlockPos {.impl: "structuretemplate_calculateRelativePosition".} =
  transformed(pos, settings.getMirror(), settings.getRotation())

proc getMarkers(self: StructureTemplate, pos: BlockPos, settings: var StructureSettings): HashMap[BlockPos, string] {.impl: "structuretemplate_getMarkers".} =
  result = initHashMap[BlockPos, string](10)
  let box = settings.getBoundingBox()
  for i in 0 ..< self.blocks.len:
    let rel = transformed(self.blocks[i].pos, settings.getMirror(), settings.getRotation())
    let p = BlockPos(x: rel.x +% pos.x, y: rel.y +% pos.y, z: rel.z +% pos.z)
    if boxValid(box) and not boxHas(box, p.x, p.y, p.z):
      continue
    let blk = self.blocks[i].blk
    if Block.mStructureBlock == nil or blk.getBlock().blockId.value == Block.mStructureBlock.blockId.value:
      let tag = self.blocks[i].tag
      if tag != nil and not tag.isEmpty():
        if int32(StructureBlockEntity.stringToStructureType(tag.getString("mode"))) == 0:
          result.emplace(p, tag.getString("metadata"))

proc placeInWorld(self: StructureTemplate, region: BlockSource, pos: BlockPos, settings: var StructureSettings) {.impl: "structuretemplate_placeInWorld".} =
  var processor = initBlockPlacementProcessor(settings)
  let ignore = settings.getIgnoreBlock()
  let box = settings.getBoundingBox()
  for i in 0 ..< self.blocks.len:
    let id = self.blocks[i].blk.getBlock().blockId
    if ignore != nil and id.value == ignore.blockId.value:
      continue
    if settings.isIgnoreStructureBlocks() and Block.mStructureBlock != nil and id.value == Block.mStructureBlock.blockId.value:
      continue
    if not processor.canPlace():
      continue
    let rel = transformed(self.blocks[i].pos, settings.getMirror(), settings.getRotation())
    let p = BlockPos(x: pos.x +% rel.x, y: pos.y +% rel.y, z: pos.z +% rel.z)
    if boxValid(box) and not boxHas(box, p.x, p.y, p.z):
      continue
    let data = self.mapToData(id, self.blocks[i], settings)
    let tag = self.blocks[i].tag
    if tag != nil and not tag.isEmpty() and region.getBlockEntity(p) != nil:
      discard region.setBlock(p, Block.mAir.blockId, 4)
    if not region.setBlockAndData(p, id, data, 2, nil):
      discard self.blocks[i].blk.getBlock()
    elif tag != nil and not tag.isEmpty():
      let be = region.getBlockEntity(p)
      if be != nil:
        tag.putInt("x", p.x)
        tag.putInt("y", p.y)
        tag.putInt("z", p.z)
        var spawnData = false
        if not tag.contains("EntityId"):
          spawnData = tag.contains("SpawnData")
        if spawnData:
          let name = tag.getCompound("SpawnData").getString("id")
          tag.putInt("EntityId", int32(GlobalScope.entityTypeFromString(name)))
          tag.remove("SpawnData")
        if tag.contains("SpawnPotentials"):
          tag.remove("SpawnPotentials")
        be.load(tag)
        be.onPlace(region)
        if be.getType() == betBed:
          BedBlockEntity(be).color = 14
          be.setChanged()
  for i in 0 ..< self.blocks.len:
    let id = self.blocks[i].blk.getBlock().blockId
    if ignore != nil and id.value == ignore.blockId.value:
      continue
    let rel = transformed(self.blocks[i].pos, settings.getMirror(), settings.getRotation())
    let p = BlockPos(x: pos.x +% rel.x, y: pos.y +% rel.y, z: pos.z +% rel.z)
    let tag = self.blocks[i].tag
    if tag != nil and not tag.isEmpty():
      let be = region.getBlockEntity(p)
      if be != nil:
        be.setChanged()
  if not settings.isIgnoreEntities():
    self.placeEntities(region, pos, settings.getMirror(), settings.getRotation(), box)

proc placeEntities(self: StructureTemplate, region: BlockSource, pos: BlockPos, mirror: Mirror, rotation: Rotation, box: BoundingBox) {.impl: "structuretemplate_placeEntities".} =
  for i in 0 ..< self.entities.len:
    let rel = transformed(self.entities[i].blockPos, mirror, rotation)
    if boxValid(box) and not boxHas(box, rel.x +% pos.x, rel.y +% pos.y, rel.z +% pos.z):
      continue
    var base: Vec3
    base.construct(pos)
    let tag = self.entities[i].tag
    if tag != nil:
      let fx = base.x + self.entities[i].pos.x
      let fy = base.y + self.entities[i].pos.y
      let fz = base.z + self.entities[i].pos.z
      if not tag.isEmpty():
        var posList: ListTagFloatAdder
        discard posList.call(fx)
        discard posList.call(fy)
        discard posList.call(fz)
        tag.put("Pos", posList.tag)
    var entity = EntityFactory.loadEntity(tag)
    if not entity.isNil:
      let level = region.getLevel2()
      if not entity.isAutonomous():
        var added: Entity
        if entity.isGlobal():
          added = level.addGlobalEntity(region, entity)
        else:
          added = level.addEntity(region, entity)
        entity = nil
        if not added.isNil:

          var rider: Entity = entity
          var cur = tag
          while cur.contains(Entity.RIDING_TAG, tagCompound):
            let ride = EntityFactory.loadEntity(cur.getCompound(Entity.RIDING_TAG))
            if not ride.isNil:
              discard level.addEntity(region, ride)
              discard rider.startRiding(ride)
            cur = cur.getCompound(Entity.RIDING_TAG)
            rider = ride

proc placeInWorldChunk(self: StructureTemplate, region: BlockSource, pos: BlockPos, settings: var StructureSettings) {.impl: "structuretemplate_placeInWorldChunk".} =
  settings.updateBoundingBoxFromChunkPos()
  self.placeInWorld(region, pos, settings)

proc transform(self: StructureTemplate, pos: BlockPos, mirror: Mirror, rotation: Rotation): BlockPos {.impl: "structuretemplate_transform".} =
  transformed(pos, mirror, rotation)

proc save(self: StructureTemplate, tag: CompoundTag): CompoundTag {.impl: "structuretemplate_save".} =
  let blocksList = newListTag()
  for i in 0 ..< self.blocks.len:
    let entry = newCompoundTag()
    let posList = newListTag()
    posList.add(newIntTag("", self.blocks[i].pos.x))
    posList.add(newIntTag("", self.blocks[i].pos.y))
    posList.add(newIntTag("", self.blocks[i].pos.z))
    entry.put(StructureTemplate.BLOCK_TAG_POS, posList)
    entry.putInt(StructureTemplate.BLOCK_TAG_STATE, self.palette.getId(self.blocks[i].blk))
    if not self.blocks[i].tag.isEmpty():
      entry.put(StructureTemplate.BLOCK_TAG_NBT, self.blocks[i].tag.copy())
    blocksList.add(CompoundTag_copy(entry))
  let entitiesList = newListTag()
  for i in 0 ..< self.entities.len:
    let entry = newCompoundTag()

    let posList = newListTag()
    posList.add(newDoubleTag("", float64(self.entities[i].blockPos.x)))
    posList.add(newDoubleTag("", float64(self.entities[i].blockPos.y)))
    posList.add(newDoubleTag("", float64(self.entities[i].blockPos.z)))
    entry.put(StructureTemplate.ENTITY_TAG_POS, posList)
    let blockPosList = newListTag()
    blockPosList.add(newIntTag("", ftoi(self.entities[i].pos.x)))
    blockPosList.add(newIntTag("", ftoi(self.entities[i].pos.y)))
    blockPosList.add(newIntTag("", ftoi(self.entities[i].pos.z)))
    entry.put(StructureTemplate.ENTITY_TAG_BLOCKPOS, blockPosList)
    if not self.entities[i].tag.isEmpty():
      entry.put(StructureTemplate.ENTITY_TAG_NBT, self.entities[i].tag.copy())
    entitiesList.add(CompoundTag_copy(entry))
  let paletteList = newListTag()
  var i = 0'i32
  while i < self.palette.getSize():
    let entry = newCompoundTag()
    let blk = self.palette.getBlock(i)
    var name = StructureTemplate.MINECRAFT_PREFIX
    for key, known in Block.mBlockLookupMap.pairs:
      if known.blockId.value == blk.id.value:
        name.add key
        break
    entry.putString("Name", name)
    self.mapToString(entry, blk.data)
    paletteList.add(CompoundTag_copy(entry))
    inc i
  tag.put(StructureTemplate.PALETTE_TAG, ListTag_copy(paletteList))
  tag.put(StructureTemplate.BLOCKS_TAG, ListTag_copy(blocksList))
  tag.put(StructureTemplate.ENTITIES_TAG, ListTag_copy(entitiesList))
  let sizeList = newListTag()
  sizeList.add(newIntTag("", self.size.x))
  sizeList.add(newIntTag("", self.size.y))
  sizeList.add(newIntTag("", self.size.z))
  tag.put(StructureTemplate.SIZE_TAG, sizeList)
  tag.putInt(StructureTemplate.VERSION_TAG, 1)
  tag.putString(StructureTemplate.AUTHOR_TAG, self.author)
  tag

proc load(self: StructureTemplate, tag: CompoundTag) {.impl: "structuretemplate_load".} =
  self.blocks.setLen(0)
  self.entities.setLen(0)
  self.palette.clearMap()
  let sizeList = tag.getList(StructureTemplate.SIZE_TAG)
  let sx = sizeList.getInt(0)
  let sy = sizeList.getInt(1)
  let sz = sizeList.getInt(2)
  self.size = BlockPos(x: sx, y: sy, z: sz)
  self.author = tag.getString(StructureTemplate.AUTHOR_TAG)
  let paletteList = tag.getList(StructureTemplate.PALETTE_TAG)
  if paletteList.size() > 0:
    var i = 0'i32
    while true:
      var name = paletteList.getCompound(uint32(i)).getString("Name")
      if name.find(StructureTemplate.MINECRAFT_PREFIX) != -1:
        name = name.substr(StructureTemplate.MINECRAFT_PREFIX.len)
      let props = paletteList.getCompound(uint32(i)).getCompound("Properties")
      var data = 0'i32
      if props != nil and not props.isEmpty():
        if props.contains("dataID", tagInt):
          data = props.getInt("dataID")
        else:
          data = data or cast[int32](self.mapToProperty("half", props.getString("half"), name, data))
          for key in props.tags.keys:
            data = data or cast[int32](self.mapToProperty(key, props.getString(key), name, data))
      self.mapToBlock(name, data)
      var blk = Block.lookupByName(name, true)
      if blk == nil:
        blk = Block.mAir
        data = 0
      self.palette.addMapping(i, FullBlock(id: blk.blockId, data: cast[uint8](data and 0xff)))
      inc i
      if i >= paletteList.size():
        break
  let blocksList = tag.getList(StructureTemplate.BLOCKS_TAG)
  if blocksList.size() > 0:
    var i = 0'i32
    while true:
      let entry = blocksList.getCompound(uint32(i))
      let posList = entry.getList(StructureTemplate.BLOCK_TAG_POS)
      let px = posList.getInt(0)
      let py = posList.getInt(1)
      let pz = posList.getInt(2)
      let pos = BlockPos(x: px, y: py, z: pz)
      let blk = self.palette.getBlock(entry.getInt(StructureTemplate.BLOCK_TAG_STATE))
      var info: StructureBlockInfo
      if entry.getCompound(StructureTemplate.BLOCK_TAG_NBT) == nil:
        let empty = newCompoundTag()
        empty.setName(StructureTemplate.BLOCK_TAG_NBT)
        info.construct(pos, empty, blk)
      else:
        let mapped = self.mapTag(entry.getCompound(StructureTemplate.BLOCK_TAG_NBT).clone())
        info.construct(pos, mapped, blk)
      self.blocks.add info
      inc i
      if i >= blocksList.size():
        break
  let entitiesList = tag.getList(StructureTemplate.ENTITIES_TAG)
  if entitiesList.size() > 0:
    var i = 0'i32
    while true:
      let entry = entitiesList.getCompound(uint32(i))
      let posList = entry.getList(StructureTemplate.ENTITY_TAG_POS)
      let dx = posList.getDouble(0)
      let dy = posList.getDouble(1)
      let dz = posList.getDouble(2)
      let pos = Vec3(x: float32(dx), y: float32(dy), z: float32(dz))
      let blockPosList = entry.getList(StructureTemplate.ENTITY_TAG_BLOCKPOS)
      let bx = blockPosList.getInt(0)
      let by = blockPosList.getInt(1)
      let bz = blockPosList.getInt(2)
      var info: StructureEntityInfo
      info.construct(pos, BlockPos(x: bx, y: by, z: bz), entry.getCompound(StructureTemplate.ENTITY_TAG_NBT))
      self.entities.add info
      inc i
      if i >= entitiesList.size():
        break

proc fillFromWorld(self: StructureTemplate, region: BlockSource, origin: BlockPos, size: BlockPos, withEntities: bool) {.impl: "structuretemplate_fillFromWorld".} =
  let ex = size.x -% 1 +% origin.x
  let ey = size.y -% 1 +% origin.y
  let ez = size.z -% 1 +% origin.z
  let minPos = BlockPos(x: min(origin.x, ex), y: min(origin.y, ey), z: min(origin.z, ez))
  var maxPos = BlockPos(x: max(origin.x, ex), y: max(origin.y, ey), z: max(origin.z, ez))
  self.size = size
  self.blocks.setLen(0)
  self.entities.setLen(0)
  self.palette.clearMap()
  var x = minPos.x
  while true:
    var y = minPos.y
    while y <= maxPos.y:
      var z = minPos.z
      while z <= maxPos.z:
        let rel = BlockPos(x: x -% minPos.x, y: y -% minPos.y, z: z -% minPos.z)
        let blk = region.getBlockAndData(BlockPos(x: x, y: y, z: z))
        if Block.mStructureVoid == nil or blk.getBlock().blockId.value != Block.mStructureVoid.blockId.value:
          let id = self.palette.getId(blk)
          let tag = newCompoundTag()

          let be = region.getBlockEntity(rel)
          if be != nil:
            discard be.save(tag)
            tag.remove("x")
            tag.remove("y")
            tag.remove("z")
          var info: StructureBlockInfo
          info.construct(rel, tag, self.palette.getBlock(id))
          self.blocks.add info
        inc z
      inc y
    if maxPos.x <= x:
      break
    inc x
  if withEntities:
    self.fillEntityList(region, minPos, maxPos)
  else:
    self.entities.setLen(0)

proc fillEntityList(self: StructureTemplate, region: BlockSource, minPos: BlockPos, maxPos: var BlockPos) {.impl: "structuretemplate_fillEntityList".} =
  var lo: Vec3
  lo.construct(minPos)
  var hi: Vec3
  hi.construct(maxPos)
  var box: AABB
  box.construct(lo, hi)
  let found = region.getEntities(nil, box)
  for i in 0 ..< found[].len:
    let entity = found[][i]
    if not entity.isNil:
      if not entity.hasCategory(EntityCategory(1)):
        let at = entity.getPos()
        var base: Vec3
        base.construct(minPos)
        let rel = Vec3(x: at.x - base.x, y: at.y - base.y, z: at.z - base.z)
        var blockPos: BlockPos
        blockPos.construct(rel)
        let tag = newCompoundTag()
        discard entity.save(tag)
        tag.remove("Pos")
        var info: StructureEntityInfo
        info.construct(rel, blockPos, tag)
        self.entities.add info

proc setAuthor(self: StructureTemplate, author: string) {.impl: "structuretemplate_setAuthor".} =
  self.author = author

proc getSize(self: StructureTemplate, rotation: Rotation): BlockPos {.impl: "structuretemplate_getSize".} =
  if (int32(rotation) or 2) != 3:
    result.x = self.size.x
    result.y = self.size.y
    result.z = self.size.z
  else:
    result.x = self.size.z
    result.y = self.size.y
    result.z = self.size.x

proc getZeroPositionWithTransform(self: StructureTemplate, pos: BlockPos, mirror: Mirror, rotation: Rotation): BlockPos {.impl: "structuretemplate_getZeroPositionWithTransform".} =
  zeroPosition(pos, mirror, rotation, self.size.x, self.size.z)

proc getZeroPositionWithTransform(T: typedesc[StructureTemplate], pos: BlockPos, mirror: Mirror, rotation: Rotation, sizeX: int32, sizeZ: int32): BlockPos {.impl: "structuretemplate_getZeroPositionWithTransformV2".} =
  zeroPosition(pos, mirror, rotation, sizeX, sizeZ)

proc calculateRelativePosition(self: StructureTemplate, pos: Vec3, settings: StructureSettings): Vec3 {.impl: "structuretemplate_calculateRelativePositionV2".} =
  mirrorRotate(pos.x, pos.y, pos.z, settings.getMirror(), settings.getRotation())

proc transform(self: StructureTemplate, pos: Vec3, mirror: Mirror, rotation: Rotation): Vec3 {.impl: "structuretemplate_transformV2".} =
  mirrorRotate(pos.x, pos.y, pos.z, mirror, rotation)

proc mapToData(self: StructureTemplate, blockId: BlockID, info: var StructureBlockInfo, settings: StructureSettings): uint8 {.impl: "structuretemplate_mapToData".} =
  var data = info.blk.data
  if not StructureTemplate.rotatableBlocksReady:
    StructureTemplate.rotatableBlocks = @[
      int32(Block.mLadder.blockId.value), int32(Block.mTorch.blockId.value), int32(Block.mEndRod.blockId.value),
      int32(Block.mWallSign.blockId.value), int32(Block.mChest.blockId.value), int32(Block.mEnderChest.blockId.value),
      int32(Block.mFurnace.blockId.value), int32(Block.mBed.blockId.value), int32(Block.mLitRedStoneTorch.blockId.value),
      int32(Block.mSkull.blockId.value), int32(Block.mBrewingStand.blockId.value), int32(Block.mLever.blockId.value),
      int32(Block.mIronDoor.blockId.value), int32(Block.mPumpkin.blockId.value), int32(Block.mDarkOakFenceGate.blockId.value),
      int32(Block.mVine.blockId.value), int32(Block.mAnvil.blockId.value), int32(Block.mLog.blockId.value),
      int32(Block.mLog2.blockId.value), int32(Block.mBoneBlock.blockId.value)]
    StructureTemplate.rotatableBlocksReady = true
  let id = blockId.value
  var stairLike = true
  if not info.blk.getBlock().isStairBlock():
    if id != Block.mTrapdoor.blockId.value:
      if int32(id) in StructureTemplate.rotatableBlocks:
        stairLike = false
      else:
        if id == Block.mRail.blockId.value:
          var u = int32(data and 0xf)
          data = data and 0xf0
          let rot = int32(cast[uint16](settings.getRotation()))
          let mir = int32(settings.getMirror())
          if u == 0 or u == 1:
            if (rot or 2) == 3:
              u = if u == 0: 1 else: 0
          elif u > 5:
            var m = 0'i32
            if mir == 1:
              m = if u != 6 and u != 8: 1 else: -1
            elif mir == 2:
              m = if u != 6 and u != 8: -1 else: 1
            var r = (m - 6 + u + rot) mod 4
            if r < 0:
              r += 4
            u = r + 6
          data = data or cast[uint8](u and 0xff)
        return data
  let torch = Block.mTorch.blockId.value
  let ironDoor = Block.mIronDoor.blockId.value
  let isLog = id == Block.mLog.blockId.value or id == Block.mLog2.blockId.value or id == Block.mBoneBlock.blockId.value
  let isGate = id == Block.mPumpkin.blockId.value or id == Block.mDarkOakFenceGate.blockId.value or id == Block.mAnvil.blockId.value
  let isVine = id == Block.mVine.blockId.value
  var dir = 0'u32
  var up = false
  if id == torch or id == Block.mLitRedStoneTorch.blockId.value:
    let u = uint32(data and 7)
    dir = 0x2000103'u32 shr ((u * 8'u32 - 8'u32) and 0x1f)
    if u - 1'u32 > 3'u32:
      dir = 0
    if u == 5:
      up = true
    else:
      data = data and 0xf8
  elif id == Block.mEndRod.blockId.value:
    let u = uint32(data and 7)
    dir = 0x1030200'u32 shr ((u * 8'u32 - 16'u32) and 0x1f)
    if u - 2'u32 > 3'u32:
      dir = 0
    if u < 2:
      up = true
    else:
      data = data and 0xf8
  elif id != ironDoor:
    if isLog:
      let st = Block.mBlocks[id].getBlockState(BlockStateBlockStates(0xc))
      let u = (uint32(data) shr ((1'u32 - st.numBits + st.endBit) and 0x1f)) and (0xf'u32 shr ((4'u32 - st.numBits) and 0x1f))
      if u < 3:
        let sh = (u shl 3) and 0x1f
        up = ((1'u32 shr sh) and 1) != 0
        dir = 0x30000'u32 shr sh
      data = data and not cast[uint8](st.getMask() and 0xff)
    elif isGate:
      dir = 0x1000302'u32 shr (uint32(data and 3) shl 3)
      data = data and 0xfc
    elif isVine:
      let u = uint32(data and 0xf)
      if (VineBlock.VINE_SOUTH and u) != 0:
        dir = 2
      elif (VineBlock.VINE_NORTH and u) != 0:
        dir = 0
      elif (VineBlock.VINE_EAST and u) != 0:
        dir = 1
      elif (VineBlock.VINE_WEST and u) != 0:
        dir = 3
      else:
        dir = 0
      data = data and 0xf0
    elif stairLike:
      dir = 0x20301'u32 shr (uint32(data and 3) shl 3)
      data = data and 0xfc
    else:
      let u = uint32(data and 7)
      dir = 0x1030200'u32 shr ((u * 8'u32 - 16'u32) and 0x1f)
      data = data and 0xf8
      if u - 2'u32 > 3'u32:
        dir = 0
  else:
    if not Block.mIronDoor.getBlockState(BlockStateBlockStates(0xb)).getBool(data):
      dir = 0x1000302'u32 shr (uint32(data and 3) shl 3)
      data = data and 0xfc
    else:
      up = true
      if int32(settings.getMirror()) != 0:
        let hinge = Block.mIronDoor.getBlockState(BlockStateBlockStates(10)).getBool(data)
        let st = Block.mIronDoor.getBlockState(BlockStateBlockStates(10))
        let flipped = if hinge: 0'u32 else: 1'u32
        data = (not cast[uint8](st.getMask() and 0xff) and data) or cast[uint8]((flipped shl stateShift(st)) and 0xff)
      dir = 0
  var rot = uint32(cast[uint16](settings.getRotation()))
  let mir = int32(settings.getMirror())
  var d = dir and 0xff
  var facing: uint32
  if d == 3:
    facing = 3
    if mir == 2:
      facing = 5
  else:
    if d == 1 and mir == 2:
      d = 3
    facing = d
    if d == 0:
      facing = if mir == 1: 2'u32 else: 0'u32
    elif mir == 1 and facing == 2:
      facing = 0
  if id == Block.mBed.blockId.value:
    if rot == 3:
      rot = 0
    elif rot == 1:
      rot = 3
    elif rot == 0:
      rot = 1
  let isLever = id == Block.mLever.blockId.value
  var o: uint8
  template logAxis(v: uint32): uint8 =
    let st = Block.mLog2.getBlockState(BlockStateBlockStates(0xc))
    cast[uint8]((v shl stateShift(st)) and 0xff)
  case (facing + rot) and 3
  of 1:
    if stairLike: o = 0
    elif id == torch: o = 2
    elif isLever: o = cast[uint8](LeverBlock.getLeverFacing(5) and 0xff)
    elif id == ironDoor: o = cast[uint8](DoorBlock.getDoorFacing(5) and 0xff)
    elif isGate: o = 3
    elif isLog: o = logAxis(2)
    elif isVine: o = cast[uint8](VineBlock.VINE_EAST and 0xff)
    else: o = 5
  of 2:
    if stairLike: o = 2
    elif id == torch: o = 4
    elif isLever: o = cast[uint8](LeverBlock.getLeverFacing(3) and 0xff)
    elif id == ironDoor: o = cast[uint8](DoorBlock.getDoorFacing(3) and 0xff)
    elif isGate: o = 0
    elif isLog: o = logAxis(1)
    elif isVine: o = cast[uint8](VineBlock.VINE_SOUTH and 0xff)
    else: o = 3
  of 3:
    if stairLike or id == torch: o = 1
    elif isLever: o = cast[uint8](LeverBlock.getLeverFacing(4) and 0xff)
    elif id == ironDoor: o = cast[uint8](DoorBlock.getDoorFacing(4) and 0xff)
    elif isGate: o = 1
    elif isLog: o = logAxis(2)
    elif isVine: o = cast[uint8](VineBlock.VINE_WEST and 0xff)
    else: o = 4
  else:
    if stairLike or id == torch: o = 3
    elif isLever: o = cast[uint8](LeverBlock.getLeverFacing(2) and 0xff)
    elif id == ironDoor: o = cast[uint8](DoorBlock.getDoorFacing(2) and 0xff)
    elif isGate: o = 2
    elif isLog: o = logAxis(1)
    elif isVine: o = cast[uint8](VineBlock.VINE_NORTH and 0xff)
    else: o = 2
  if up:
    o = 0
  o or data

proc mapToProperty(self: StructureTemplate, property: string, value: string, blockName: string, data: int32): uint32 {.impl: "structuretemplate_mapToProperty".} =
  template stateValue(blk: Block, state: int32, v: int32): uint32 =
    let st = blk.getBlockState(BlockStateBlockStates(state))
    (cast[uint32](v) shl stateShift(st)) and 0xff
  template stateMask(blk: Block, state: int32): uint32 =
    blk.getBlockState(BlockStateBlockStates(state)).getMask()
  if property == "variant":
    if value == "default": return 0
    if value == "chiseled": return 1
    if value == "lines": return 2
    if value == "chiseled_brick": return 5
    if value == "mossy_brick": return 3
    if value == "stone_brick": return 2
    if value == "mossy_stonebrick": return 1
    if value == "smooth_andesite":
      return (if blockName == "stone": 6'u32 else: 4'u32)
    if value == "chiseled_stonebrick": return 3
    if value == "cracked_stonebrick": return 2
    if value == "spruce": return 1
    if value == "dark_oak":
      return (if blockName != "log2": 5'u32 else: 1'u32)
    if value != "cobblestone": return 0
    if blockName == "stone_slab": return 3
    return (if blockName != "cobblestone_wall": 1'u32 else: 0'u32)
  if property == "part":
    if value == "foot": return 0
    if value == "head": return uint32(BedBlock.HEAD_PIECE_DATA)
    return 0
  if property == "color":
    const colors = ["white", "orange", "magenta", "lightBlue", "yellow", "lime", "pink", "gray", "silver", "cyan",
      "purple", "blue", "brown", "green", "red", "black"]
    for i in 0 ..< colors.len:
      if value == colors[i]:
        return uint32(i)
    return 0
  if property == "has_bottle_0" or property == "has_bottle_1" or property == "has_bottle_2":
    return 0
  if property == "level":
    var n = 0'i32
    discard Util.toInt(value, n)
    let lo = CauldronBlock.MIN_FILL_LEVEL
    let hi = CauldronBlock.MAX_FILL_LEVEL
    var c = lo
    if lo <= n:
      c = n
    if hi < n:
      c = hi
    let third = cast[float32](0x3eaaaaab'u32)
    return cast[uint32](ftoi((float32(hi - lo) * third) * float32(c)) + lo)
  if property == "half":
    let stairs = blockName.find("stairs")
    let trap = blockName == "trapdoor" or blockName == "iron_trapdoor"
    var notDoor = true
    if blockName.find("door") != -1:
      notDoor = blockName.find("trap") != -1
    if value == "top":
      if stairs != -1 or trap:
        return 4
      return stateMask(Block.mStoneSlab, 0x25)
    if notDoor or value != "upper":
      return 0
    return stateMask(Block.mIronDoor, 0xb)
  if property == "axis":
    if blockName == "log" or blockName == "log2":
      let v = if value == "x": 1'i32 elif value == "y": 0'i32 elif value == "z": 2'i32 else: 0'i32
      let r = stateValue(Block.mLog2, 0xc, v)
      discard stateMask(Block.mLog2, 0xc)
      return r
    if blockName != "bone_block":
      if value == "x": return 1
      if value == "y": return 0
      return (if value == "z": 2'u32 else: 0'u32)
    let v = if value == "x": 1'i32 elif value == "y": 0'i32 elif value == "z": 2'i32 else: 1'i32
    let r = stateValue(Block.mBoneBlock, 0xc, v)
    discard stateMask(Block.mBoneBlock, 0xc)
    return r
  if property != "facing":
    if property == "hinge" and value == "right":
      if not Block.mIronDoor.getBlockState(BlockStateBlockStates(0xb)).getBool(cast[uint8](data and 0xff)):
        return 0
      return stateMask(Block.mIronDoor, 10)
    if property == "open" and value == "true":
      if blockName.find("door") == -1:
        return stateMask(Block.mDarkOakFenceGate, 0x1a)
      if Block.mIronDoor.getBlockState(BlockStateBlockStates(0xb)).getBool(cast[uint8](data and 0xff)):
        return 0
      return stateMask(Block.mIronDoor, 0x1a)
    if property == "shape":
      const shapes = ["north_south", "east_west", "ascending_east", "ascending_west", "ascending_north",
        "ascending_south", "south_east", "south_west", "north_west", "north_east"]
      for i in 0 ..< shapes.len:
        if value == shapes[i]:
          return uint32(i)
      return 0
    if property == "in_wall" and value == "true":
      return stateMask(Block.mDarkOakFenceGate, 0x14)
    if blockName == "vine":
      if property == "south" and value == "true": return VineBlock.VINE_SOUTH
      if property == "north" and value == "true": return VineBlock.VINE_NORTH
      if property == "east" and value == "true": return VineBlock.VINE_EAST
      if property == "west" and value == "true": return VineBlock.VINE_WEST
      if property != "up": return 0
      if value == "true": return VineBlock.VINE_ALL
      return 0
    if property == "damage":
      if blockName != "anvil": return 0
      var n = 0'i32
      discard Util.toInt(value, n, 0, 4)
      let r = stateValue(Block.mAnvil, 8, n)
      discard stateMask(Block.mAnvil, 8)
      return r
    if property != "type": return 0
    if blockName != "sapling": return 0
    if value != "dark_oak": return 0
    let r = stateValue(Block.mSapling, 0x18, Sapling.TYPE_ROOFED_OAK)
    discard stateMask(Block.mSapling, 0x18)
    return r
  if blockName == "torch" or blockName == "redstone_torch":
    if value == "east": return 1
    if value == "west": return 2
    if value == "south": return 3
    if value == "north": return 4
    return (if value == "up": 5'u32 else: 0'u32)
  if blockName == "end_rod":
    if value == "east": return 4
    if value == "west": return 5
    if value == "south": return 2
    if value == "north": return 3
    if value == "down": return 0
    return (if value == "up": 1'u32 else: 0'u32)
  if blockName == "trapdoor" or blockName == "iron_trapdoor":
    if value == "east": return 0
    if value == "west": return 1
    if value == "south": return 2
    return (if value == "north": 3'u32 else: 0'u32)
  if blockName == "iron_door":
    if Block.mIronDoor.getBlockState(BlockStateBlockStates(0xb)).getBool(cast[uint8](data and 0xff)):
      return 0
  elif blockName != "pumpkin" and blockName != "dark_oak_fence_gate" and blockName != "anvil":
    let plain = blockName.find("stairs") == -1
    if value == "east": return (if plain: 5'u32 else: 0'u32)
    if value == "west": return (if plain: 4'u32 else: 1'u32)
    if value == "south": return (if plain: 3'u32 else: 2'u32)
    if value == "north": return (if plain: 2'u32 else: 3'u32)
    if not plain: return 0
    if value == "down": return 0
    return (if value == "up": 1'u32 else: 0'u32)
  if value == "east": return 3
  if value == "west": return 1
  if value == "south": return 0
  return (if value == "north": 2'u32 else: 0'u32)

proc mapToString(self: StructureTemplate, tag: CompoundTag, data: uint8) {.impl: "structuretemplate_mapToString".} =
  let props = newCompoundTag()
  var variant = "default"
  if data == 2:
    variant = "lines"
  elif data == 1:
    variant = "chiseled"
  props.putString("variant", variant)
  props.putInt("dataID", int32(data))
  tag.put("Properties", CompoundTag_copy(props))

proc mapToBlock(self: StructureTemplate, blockName: var string, data: var int32) {.impl: "structuretemplate_mapToBlock".} =
  if blockName == "purpur_pillar":
    blockName = "purpur_block"
    data = data or 2
  elif blockName == "purpur_slab":
    blockName = "stone_slab2"
    data = data or 1
  elif blockName == "dark_oak_fence":
    blockName = "fence"
    data = data or 5
  elif blockName == "birch_fence":
    blockName = "fence"
    data = data or 2

proc mapTag(self: StructureTemplate, tag: CompoundTag): CompoundTag {.impl: "structuretemplate_mapTag".} =
  if tag.contains("Items"):
    let items = tag.getList("Items")
    if items.size() > 0:
      var i = 0'i32
      while true:
        let entry = items.get(i)
        if entry.getId() == tagCompound:
          let item = CompoundTag(entry)
          let name = item.getString("id")
          if name == "minecraft:potion":
            if item.contains("tag"):
              let extra = item.getCompound("tag")
              item.putShort("id", 0x175)
              if extra.getString("Potion") == "minecraft:strong_healing":
                item.putShort("Damage", 0x16)
              let slot = item.getByte("Slot")
              if slot + 1'u8 < 4'u8:
                item.putByte("Slot", slot + 1'u8)
          elif name == "minecraft:splash_potion":
            if item.contains("tag"):
              let extra = item.getCompound("tag")
              item.putShort("id", 0x1b6)
              if extra.getString("Potion") == "minecraft:weakness":
                item.putShort("Damage", 0x22)
          elif name == "minecraft:iron_axe":
            item.putShort("id", Item.mHatchet_iron.id)
            var enchanted = false
            if item.contains("tag"):
              enchanted = item.getCompound("tag").contains("ench")
            if enchanted:
              let ench = item.getCompound("tag").getList("ench")
              var j = 0'i32
              while j < ench.size():

                let e = CompoundTag(ench.get(j))
                if e.getShort("id") == 0x20:
                  e.putShort("id", 0xf)
                inc j
          elif name == "minecraft:sapling":
            item.putShort("id", int16(Block.mSapling.blockId.value))
          elif name == "minecraft:red_flower":
            item.putShort("id", int16(Block.mRedFlower.blockId.value))
          elif name == "minecraft:ender_pearl":
            item.putShort("id", Item.mEnderpearl.id)
        inc i
        if i >= items.size():
          break
  elif tag.contains("Item"):
    let name = tag.getString("Item")
    if name == "minecraft:cactus":
      tag.putShort("item", int16(Block.mCactus.blockId.value))
    elif name == "minecraft:red_flower":
      tag.putShort("item", int16(Block.mRedFlower.blockId.value))
      tag.putInt("mData", tag.getInt("Data"))
    elif name == "minecraft:yellow_flower":
      tag.putShort("item", int16(Block.mYellowFlower.blockId.value))
      tag.putInt("mData", tag.getInt("Data"))
  tag
