import game/achievements/goals

{.push raises: [].}

const
  achStoreHeader* = "synonim-achievements 1"
  achBiomeLimit = 256
  achNameLimit = 64

type
  AchStore* = object
    unlocked*: array[achCount, bool]
    biomes*: seq[string]

func isCleanName(s: string): bool =
  if s.len == 0 or s.len > achNameLimit:
    return false
  for c in s:
    if c < ' ' or c == '\x7f':
      return false
  true

func unlockedCount*(store: AchStore): int =
  for flag in store.unlocked:
    if flag:
      inc result

func hasBiome*(store: AchStore, name: string): bool =
  name in store.biomes

proc addBiome*(store: var AchStore, name: string): bool =
  if not isCleanName(name) or store.biomes.len >= achBiomeLimit or name in store.biomes:
    return false
  store.biomes.add name
  true

func serialize*(store: AchStore): string =
  result = achStoreHeader & "\n"
  for i in 0 ..< achCount:
    if store.unlocked[i]:
      result.add "a " & achDefs[i].key & "\n"
  for name in store.biomes:
    result.add "b " & name & "\n"

func parse*(text: string): AchStore =
  var line = ""
  var first = true
  for i in 0 .. text.len:
    let c = if i < text.len: text[i] else: '\n'
    if c == '\n':
      if line.len != 0 and line[^1] == '\r':
        line.setLen(line.len - 1)
      if first:
        first = false
        if line == achStoreHeader:
          line = ""
          continue
      if line.len > 2 and line[1] == ' ':
        let rest = line[2 .. ^1]
        if line[0] == 'a':
          let index = achIndexOf(rest)
          if index >= 0:
            result.unlocked[index] = true
        elif line[0] == 'b':
          discard result.addBiome(rest)
      line = ""
    else:
      line.add c

func unlock*(store: var AchStore, index: int): bool =
  if index < 0 or index >= achCount or store.unlocked[index] or not achCanUnlock(store.unlocked, index):
    return false
  store.unlocked[index] = true
  true

{.pop.}
