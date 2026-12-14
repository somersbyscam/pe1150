import api

proc debugString(self: LeveldbInternalKey): string {.impl: "leveldbinternalkey_debugString".} =
  var res = ""
  var parsed: LeveldbParsedInternalKey
  if ldbParseInternalKey(ldbSlice(self.rep), parsed):
    res = parsed.debugString()
  else:
    res = "(bad)"
    res.add Leveldb.escapeString(ldbSlice(self.rep))
  res
