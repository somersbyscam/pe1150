import api

proc fits(self: FitDoubleXRoom, def: RoomDefinition): bool {.impl: "fitdoublexroom_fits".} =
  if not def.hasOpening[5]:
    return false
  else:
    if not def.connections[5].unk2c:
      return true
    else:
      return false

proc create(self: FitDoubleXRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitdoublexroom_create".} =
  def.unk2c = true
  def.connections[5].unk2c = true
  let r1 = OceanMonumentDoubleXRoom()
  construct(r1, 1, direction, def, 2, 1, 1)
  return r1

proc destruct(self: FitDoubleXRoom) {.impl: "fitdoublexroom_destruct".} =
  discard
