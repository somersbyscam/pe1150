import api

proc destruct(self: LevelStorage) {.impl: "levelstorage_destruct".} =
  discard

proc loadServerPlayerData(self: LevelStorage, player: Player): CompoundTag {.impl: "levelstorage_loadServerPlayerData".} =
  let id = (int64(player.unk106c) shl 32) or int64(cast[uint32](player.unk1068))
  self.loadPlayerData(player.unk1064, $id)

proc loadData(self: LevelStorage, key: string): string {.impl: "levelstorage_loadData".} =
  ""

proc saveData(self: LevelStorage, key: string, tag: CompoundTag) {.impl: "levelstorage_saveData".} =
  var bytes = ""
  Tag.writeNamedTag(tag.getName(), tag, StringByteOutput(buffer: addr bytes))
  self.saveData(key, bytes)

proc clonePlayerData(self: LevelStorage, fromKey: string, toKey: string): bool {.impl: "levelstorage_clonePlayerData".} =
  let tag = self.loadPlayerData(fromKey, "")
  if tag == nil:
    return false
  var bytes = ""
  Tag.writeNamedTag(tag.getName(), tag, StringByteOutput(buffer: addr bytes))
  self.savePlayerDataSync(toKey, bytes)
  true

proc savePlayerData(self: LevelStorage, key: string, tag: CompoundTag) {.impl: "levelstorage_savePlayerData".} =
  var bytes = ""
  Tag.writeNamedTag(tag.getName(), tag, StringByteOutput(buffer: addr bytes))
  self.savePlayerData(key, bytes)
