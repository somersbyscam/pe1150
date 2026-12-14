import api

proc fits(self: FitDoubleYRoom, def: RoomDefinition): bool {.impl: "fitdoubleyroom_fits".} =
  if not def.hasOpening[1]:
    return false
  else:
    if not def.connections[1].unk2c:
      return true
    else:
      return false

proc create(self: FitDoubleYRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitdoubleyroom_create".} =
  def.unk2c = true
  def.connections[1].unk2c = true
  let r1 = OceanMonumentDoubleYRoom()
  construct(r1, 1, direction, def, 1, 2, 1)
  return r1

proc destruct(self: FitDoubleYRoom) {.impl: "fitdoubleyroom_destruct".} =
  discard
