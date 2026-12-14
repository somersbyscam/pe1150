import api

proc fits(self: FitDoubleXYRoom, def: RoomDefinition): bool {.impl: "fitdoublexyroom_fits".} =
  if not def.hasOpening[5] or not def.hasOpening[1]:
    return false
  if def.connections[5].unk2c or def.connections[1].unk2c:
    return false
  let other = def.connections[5]
  other.hasOpening[1] and not other.connections[1].unk2c

proc create(self: FitDoubleXYRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitdoublexyroom_create".} =
  def.unk2c = true
  def.connections[5].unk2c = true
  def.connections[1].unk2c = true
  def.connections[5].connections[1].unk2c = true
  let r1 = OceanMonumentDoubleXYRoom()
  construct(r1, 1, direction, def, 2, 2, 1)
  return r1

proc destruct(self: FitDoubleXYRoom) {.impl: "fitdoublexyroom_destruct".} =
  discard
