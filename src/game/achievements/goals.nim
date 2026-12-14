{.push raises: [].}

type
  AchDef* = object
    key*: string
    x*, y*: int32
    parent*: int
    special*: bool
    iconId*: int32
    iconAux*: int32

const
  achCount* = 34
  achNetBase* = 1000'i32
  achSlotSize* = 24'i32
  achMaxDepth* = 4

  achDefs*: array[achCount, AchDef] = [
    AchDef(key: "openInventory", x: 0, y: 0, parent: -1, iconId: 340),
    AchDef(key: "mineWood", x: 2, y: 1, parent: 0, iconId: 17),
    AchDef(key: "buildWorkBench", x: 4, y: -1, parent: 1, iconId: 58),
    AchDef(key: "buildPickaxe", x: 4, y: 2, parent: 2, iconId: 270),
    AchDef(key: "buildFurnace", x: 3, y: 4, parent: 3, iconId: 61),
    AchDef(key: "acquireIron", x: 1, y: 4, parent: 4, iconId: 265),
    AchDef(key: "buildHoe", x: 2, y: -3, parent: 2, iconId: 290),
    AchDef(key: "makeBread", x: -1, y: -3, parent: 6, iconId: 297),
    AchDef(key: "bakeCake", x: 0, y: -5, parent: 6, iconId: 354),
    AchDef(key: "buildBetterPickaxe", x: 6, y: 2, parent: 3, iconId: 274),
    AchDef(key: "cookFish", x: 2, y: 6, parent: 4, iconId: 350),
    AchDef(key: "onARail", x: 2, y: 3, parent: 5, special: true, iconId: 66),
    AchDef(key: "buildSword", x: 6, y: -1, parent: 2, iconId: 268),
    AchDef(key: "killEnemy", x: 8, y: -1, parent: 12, iconId: 352),
    AchDef(key: "killCow", x: 7, y: -3, parent: 12, iconId: 334),
    AchDef(key: "flyPig", x: 9, y: -3, parent: 14, special: true, iconId: 329),
    AchDef(key: "snipeSkeleton", x: 7, y: 0, parent: 13, special: true, iconId: 261),
    AchDef(key: "diamonds", x: -1, y: 5, parent: 5, iconId: 56),
    AchDef(key: "diamondsToYou", x: -1, y: 2, parent: 17, iconId: 264),
    AchDef(key: "portal", x: -1, y: 7, parent: 17, iconId: 49),
    AchDef(key: "ghast", x: -4, y: 8, parent: 19, special: true, iconId: 370),
    AchDef(key: "blaze_rod", x: 0, y: 9, parent: 19, iconId: 369),
    AchDef(key: "potion", x: 2, y: 8, parent: 21, iconId: 373),
    AchDef(key: "theEnd", x: 3, y: 10, parent: 21, special: true, iconId: 381),
    AchDef(key: "theEnd2", x: 4, y: 13, parent: 23, special: true, iconId: 122),
    AchDef(key: "enchantments", x: -4, y: 4, parent: 17, iconId: 116),
    AchDef(key: "overkill", x: -4, y: 1, parent: 25, special: true, iconId: 276),
    AchDef(key: "bookcase", x: -3, y: 6, parent: 25, iconId: 47),
    AchDef(key: "breedCow", x: 7, y: -5, parent: 14, iconId: 296),
    AchDef(key: "spawnWither", x: 7, y: 12, parent: 24, iconId: 397, iconAux: 1),
    AchDef(key: "killWither", x: 7, y: 10, parent: 29, iconId: 399),
    AchDef(key: "fullBeacon", x: 7, y: 8, parent: 30, special: true, iconId: 138),
    AchDef(key: "exploreAllBiomes", x: 4, y: 8, parent: 23, special: true, iconId: 313),
    AchDef(key: "overpowered", x: 6, y: 4, parent: 9, special: true, iconId: 466)]

func achIndexOf*(key: string): int =
  for i in 0 ..< achCount:
    if achDefs[i].key == key:
      return i
  -1

func achNetId*(index: int): int32 =
  achNetBase + int32(index)

func achIndexOfNet*(id: int32): int =
  if id >= achNetBase and id < achNetBase + int32(achCount):
    int(id - achNetBase)
  else:
    -1

func achNameKey*(index: int): string =
  "achievement." & achDefs[index].key

func achDescKey*(index: int): string =
  "achievement." & achDefs[index].key & ".desc"

func achItemIdAux*(index: int): int32 =
  (achDefs[index].iconId shl 16) or achDefs[index].iconAux

func toastItemAux*(data: string): int32 =
  const marker = "\"item_id_aux\":"
  var at = -1
  for i in 0 .. data.len - marker.len:
    var same = true
    for j in 0 ..< marker.len:
      if data[i + j] != marker[j]:
        same = false
        break
    if same:
      at = i + marker.len
      break
  if at < 0:
    return 0
  var value = 0'i64
  while at < data.len and data[at] >= '0' and data[at] <= '9' and value < 0x7fffffff:
    value = value * 10 + int64(ord(data[at]) - ord('0'))
    inc at
  int32(value)

func achCanUnlock*(unlocked: openArray[bool], index: int): bool =
  achDefs[index].parent < 0 or unlocked[achDefs[index].parent]

func achDepth*(unlocked: openArray[bool], index: int): int =
  if unlocked[index]:
    return 0
  var parent = achDefs[index].parent
  while parent >= 0 and not unlocked[parent]:
    parent = achDefs[parent].parent
    inc result

type
  AchLook* = enum
    alTaken
    alAvailable
    alNear
    alThree
    alFour
    alHidden

func achLook*(unlocked: openArray[bool], index: int): AchLook =
  if unlocked[index]:
    return alTaken
  if achCanUnlock(unlocked, index):
    return alAvailable
  case achDepth(unlocked, index)
  of 0, 1, 2: alNear
  of 3: alThree
  of 4: alFour
  else: alHidden

func achLineLook*(unlocked: openArray[bool], index: int): int =
  if achDefs[index].parent < 0 or achDepth(unlocked, index) > achMaxDepth:
    return -1
  if unlocked[index]:
    1
  elif achCanUnlock(unlocked, index):
    2
  else:
    0

type
  AchTip* = object

    shown*: bool
    title*: string
    unknown*: bool
    body*: int
    taken*: bool
    special*: bool

func achTip*(unlocked: openArray[bool], index: int): AchTip =
  result.special = achDefs[index].special
  let depth = achDepth(unlocked, index)
  if achCanUnlock(unlocked, index):
    result = AchTip(shown: true, title: achNameKey(index), body: 0, taken: unlocked[index], special: result.special)
  elif depth == 3:
    result = AchTip(shown: true, unknown: true, body: 1, special: result.special)
  elif depth < 3:
    result = AchTip(shown: true, title: achNameKey(index), body: 1, special: result.special)
  else:
    result.shown = false
    result.body = 2

{.pop.}
