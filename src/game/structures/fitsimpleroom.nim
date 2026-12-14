import api

proc fits(self: FitSimpleRoom, def: RoomDefinition): bool {.impl: "fitsimpleroom_fits".} =
  true

proc create(self: FitSimpleRoom, direction: var int32, def: RoomDefinition, random: var Random): OceanMonumentPiece {.impl: "fitsimpleroom_create".} =
  def.unk2c = true
  let r1 = OceanMonumentSimpleRoom()
  construct(r1, 1, direction, def, 1, 1, 1)
  r1.mainDesign = int32((random.genrand_int32() mod 3'u32))
  return r1

proc destruct(self: FitSimpleRoom) {.impl: "fitsimpleroom_destruct".} =
  discard
