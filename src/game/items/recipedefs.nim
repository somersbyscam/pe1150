import api

proc recipeType*(c: char, item: Item): RecipesType =
  RecipesType(item: item, blockObj: nil, inst: initItemInstance(), c: c)

proc recipeType*(c: char, blk: Block): RecipesType =
  RecipesType(item: nil, blockObj: blk, inst: initItemInstance(), c: c)

proc recipeType*(c: char, inst: ItemInstance): RecipesType =
  RecipesType(item: nil, blockObj: nil, inst: initItemInstance(inst), c: c)

proc definition*[A](c0: char, v0: A): seq[RecipesType] =
  @[recipeType(c0, v0)]

proc definition*[A, B](c0: char, v0: A, c1: char, v1: B): seq[RecipesType] =
  @[recipeType(c0, v0), recipeType(c1, v1)]

proc definition*[A, B, C](c0: char, v0: A, c1: char, v1: B, c2: char, v2: C): seq[RecipesType] =
  @[recipeType(c0, v0), recipeType(c1, v1), recipeType(c2, v2)]

proc definition*[A, B, C, D](c0: char, v0: A, c1: char, v1: B, c2: char, v2: C, c3: char, v3: D): seq[RecipesType] =
  @[recipeType(c0, v0), recipeType(c1, v1), recipeType(c2, v2), recipeType(c3, v3)]

proc definition*[A, B, C, D, E](c0: char, v0: A, c1: char, v1: B, c2: char, v2: C, c3: char, v3: D, c4: char, v4: E): seq[RecipesType] =
  @[recipeType(c0, v0), recipeType(c1, v1), recipeType(c2, v2), recipeType(c3, v3), recipeType(c4, v4)]

proc typeInstance*(t: RecipesType): ItemInstance =
  result = initItemInstance()
  if t.item != nil:
    discard result.assign(initItemInstance(t.item))
  elif t.blockObj != nil:
    discard result.assign(initItemInstance(t.blockObj, 1, 0x7fff))
  elif not t.inst.isNull():
    discard result.assign(t.inst)

proc hashImage*(inst: ItemInstance): array[0x2c, uint8] =
  proc put32(buf: var array[0x2c, uint8], at: int, v: uint32) =
    buf[at] = uint8(v and 0xff)
    buf[at + 1] = uint8((v shr 8) and 0xff)
    buf[at + 2] = uint8((v shr 16) and 0xff)
    buf[at + 3] = uint8((v shr 24) and 0xff)
  result[0] = inst.count
  result[2] = uint8(cast[uint16](inst.aux) and 0xff)
  result[3] = uint8(cast[uint16](inst.aux) shr 8)
  result[4] = uint8(inst.valid)
  put32(result, 0x08, uint32(inst.userData != nil))
  put32(result, 0x0c, if inst.item != nil: cast[uint32](int32(inst.item.id)) else: 0'u32)
  put32(result, 0x10, if inst.blockObj != nil: uint32(inst.blockObj.blockId.value) else: 0'u32)
  put32(result, 0x18, uint32(inst.canPlaceOnBlocks.len))
  put32(result, 0x24, uint32(inst.canDestroyBlocks.len))
