import api

proc fillIn(self: AdventureSettingsPacket, settings: var AdventureSettings, abilities: var Abilities) {.impl: "adventuresettingspacket_fillIn".} =
  let flags = self.flags
  settings.immutableWorld = (flags and 1) != 0
  settings.noPvM = ((flags shr 1) and 1) != 0
  settings.noMvP = ((flags shr 2) and 1) != 0
  settings.showNameTags = ((flags shr 4) and 1) != 0
  settings.autoJump = ((flags shr 5) and 1) != 0
  abilities.setAbility(Abilities.MAYFLY, (flags and 0x40) != 0)
  abilities.setAbility(Abilities.NOCLIP, (self.flags and 0x80) != 0)
  abilities.setAbility(Abilities.MUTED, (self.flags and 0x400) != 0)
  abilities.setAbility(Abilities.WORLDBUILDER, (self.flags and 0x100) != 0)
  abilities.setAbility(Abilities.FLYING, (self.flags and 0x200) != 0)
  if not abilities.getBool(Abilities.FLYING):
    if abilities.getBool(Abilities.NOCLIP):
      abilities.setAbility(Abilities.FLYING, true)
  abilities.setCommandPermissions(CommandPermissionLevel(int32(self.userPermissions)))

proc destruct(self: AdventureSettingsPacket) {.impl: "adventuresettingspacket_destruct".} =
  discard

proc getId(self: AdventureSettingsPacket): int32 {.impl: "adventuresettingspacket_getId".} =
  55

proc getName(self: AdventureSettingsPacket): string {.impl: "adventuresettingspacket_getName".} =
  "AdventureSettingsPacket"

proc write(self: AdventureSettingsPacket, stream: BinaryStream) {.impl: "adventuresettingspacket_write".} =
  stream.writeUnsignedVarInt(self.flags)
  stream.writeUnsignedVarInt(uint32(self.userPermissions))

proc read(self: AdventureSettingsPacket, stream: BinaryStream) {.impl: "adventuresettingspacket_read".} =
  self.flags = stream.getUnsignedVarInt()
  self.userPermissions = uint8(stream.getUnsignedVarInt() and 0xff)

proc handle(self: AdventureSettingsPacket, source: NetworkIdentifier, callback: NetEventCallback) {.impl: "adventuresettingspacket_handle".} =
  callback.handle(source, self)
