type NearbyPlayers* = object
  first: array[81, int32]
  next: seq[int32]

proc prepare*(players: var NearbyPlayers, count: int) =
  players.first = default(typeof(players.first))
  players.next = newSeqUninit[int32](count)

func bucket(x, z: int32): int32 {.inline.} =
  if x in -4..4 and z in -4..4: (z + 4) * 9 + x + 4
  else: -1

proc prepend*(players: var NearbyPlayers, index: int, x, z: int32) {.inline.} =
  let key = bucket(x, z)
  if key >= 0:
    players.next[index] = players.first[key]
    players.first[key] = int32(index + 1)

iterator indices*(players: NearbyPlayers, x, z: int32): int =
  let key = bucket(x, z)
  if key >= 0:
    var link = players.first[key]
    while link != 0:
      let index = int(link - 1)
      yield index
      link = players.next[index]
