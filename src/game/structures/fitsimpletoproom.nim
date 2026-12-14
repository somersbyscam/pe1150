import api, structurestypes
proc fits(self: FitSimpleTopRoom, def: RoomDefinition): bool {.impl: "fitsimpletoproom_fits".} =
  let o = def.hasOpening
  not (o[1] or o[2] or o[3] or o[4] or o[5])

proc create(self: FitSimpleTopRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitsimpletoproom_create".} =
  def.unk2c = true
  let r1 = OceanMonumentSimpleTopRoom()
  construct(r1, 1, direction, def, 1, 1, 1)
  return r1

proc destruct(self: FitSimpleTopRoom) {.impl: "fitsimpletoproom_destruct".} =
  discard
