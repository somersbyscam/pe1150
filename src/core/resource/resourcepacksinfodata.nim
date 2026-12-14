import api

proc collectKeys(self: ResourcePacksInfoData): HashMap[string, string] {.impl: "resourcepacksinfodata_collectKeys".} =
  for packs in [self.unk10, self.unk4]:
    for pack in packs:
      if pack.contentKey.len != 0:
        let id = pack.identity.id.asString()
        if id notin result:
          result[id] = pack.contentKey
