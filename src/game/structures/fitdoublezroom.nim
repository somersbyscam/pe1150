import api

proc fits(self: FitDoubleZRoom, def: RoomDefinition): bool {.impl: "fitdoublezroom_fits".} =
  if not def.hasOpening[2]:
    return false
  else:
    if not def.connections[2].unk2c:
      return true
    else:
      return false

proc create(self: FitDoubleZRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitdoublezroom_create".} =
  if def.hasOpening[2]:
    (if not def.connections[2].unk2c: def else: def.connections[3]).unk2c = true
    (if not def.connections[2].unk2c: def else: def.connections[3]).connections[2].unk2c = true
    let r1 = OceanMonumentDoubleZRoom()
    construct(r1, 1, direction, def, 1, 1, 2)
    return r1
  def.connections[3].unk2c = true
  def.connections[3].connections[2].unk2c = true
  let r2 = OceanMonumentDoubleZRoom()
  construct(r2, 1, direction, def, 1, 1, 2)
  return r2

proc destruct(self: FitDoubleZRoom) {.impl: "fitdoublezroom_destruct".} =
  discard
