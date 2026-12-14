import api

proc fits(self: FitDoubleYZRoom, def: RoomDefinition): bool {.impl: "fitdoubleyzroom_fits".} =
  if not def.hasOpening[2] or not def.hasOpening[1]:
    return false
  if def.connections[2].unk2c or def.connections[1].unk2c:
    return false
  let other = def.connections[2]
  other.hasOpening[1] and not other.connections[1].unk2c

proc create(self: FitDoubleYZRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitdoubleyzroom_create".} =
  def.unk2c = true
  def.connections[2].unk2c = true
  def.connections[1].unk2c = true
  def.connections[2].connections[1].unk2c = true
  let r1 = OceanMonumentDoubleYZRoom()
  construct(r1, 1, direction, def, 1, 2, 2)
  return r1

proc destruct(self: FitDoubleYZRoom) {.impl: "fitdoubleyzroom_destruct".} =
  discard
