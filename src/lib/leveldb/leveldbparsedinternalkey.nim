import api

proc debugString(self: LeveldbParsedInternalKey): string {.impl: "leveldbparsedinternalkey_debugString".} =
  var buf = "' @ " & $self.sequence & " : " & $cast[int32](self.kind)
  var res = "'"
  res.add Leveldb.escapeString(self.userKey)
  res.add buf
  res
