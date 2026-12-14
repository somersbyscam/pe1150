import api, ../packets/serialize

proc construct(self: var PlayerListEntry, other: PlayerListEntry) {.impl: "playerlistentry_construct".} =
  self = other

proc write(self: PlayerListEntry, stream: BinaryStream) {.impl: "playerlistentry_write".} =
  stream.writeUuid(self.uuid)
  stream.writeUniqueId(self.id)
  stream.writeString(self.name)
  stream.writeString(self.skinId)
  var skin = newString(self.skinData.len)
  for i in 0 ..< self.skinData.len:
    skin[i] = char(self.skinData[i])
  stream.writeString(skin)

proc read(self: var PlayerListEntry, stream: BinaryStream) {.impl: "playerlistentry_read".} =
  self.uuid = stream.getUuid()
  self.id = stream.getUniqueId()
  self.name = stream.getString()
  self.skinId = stream.getString()
  let skin = stream.getString()
  var data = newSeq[uint8](skin.len)
  for i in 0 ..< skin.len:
    data[i] = uint8(skin[i])
  self.skinData = data

proc construct(self: var PlayerListEntry, player: Player) {.impl: "playerlistentry_constructV2".} =
  self.id = player.getUniqueID()
  self.uuid = player.uuid
  self.name = player.unkfb0
  self.skinId = player.getSkin().getSkinId()
  self.skinData = @[]
  let skin = player.getSkin()
  let src = cast[ptr UncheckedArray[uint8]](skin.getData())
  let n = int(skin.getDataLength())
  var data = newSeq[uint8](max(n, 0))
  for i in 0 ..< data.len:
    data[i] = src[i]
  self.skinData = data
