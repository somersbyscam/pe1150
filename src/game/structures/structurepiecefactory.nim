import api

proc createStructurePiece(T: typedesc[StructurePieceFactory], pieceType: StructurePieceType, manager: var StructureManager): StructurePiece {.impl: "structurepiecefactory_createStructurePiece".} =
  var data: MineshaftData
  data.construct(false)
  case cast[int32](pieceType)
  of 0x44535254'i32:
    let p = DesertPyramidPiece()
    p.construct(0, 0)
    result = p
  of 0x45435450'i32:
    let p = EndCityPiecesEndCityPiece()
    p.construct(manager)
    result = p
  of 0x49474c4f'i32:
    let p = Igloo()
    p.construct(0, 0)
    result = p
  of 0x4a4e474c'i32:
    let p = JunglePyramidPiece()
    p.construct(0, 0)
    result = p
  of 0x4d53434f'i32:
    let p = MineshaftCorridor()
    p.construct(data)
    result = p
  of 0x4d534352'i32:
    let p = MineshaftCrossing()
    p.construct(data)
    result = p
  of 0x4d53524d'i32:
    let p = MineshaftRoom()
    p.construct(data)
    result = p
  of 0x4d535354'i32:
    let p = MineshaftStairs()
    p.construct(data)
    result = p
  of 0x4e424352'i32:
    let p = NBBridgeCrossing()
    p.construct()
    result = p
  of 0x4e424546'i32:
    let p = NBBridgeEndFiller()
    p.construct()
    result = p
  of 0x4e424d54'i32:
    let p = NBMonsterThrone()
    p.construct()
    result = p
  of 0x4e425243'i32:
    let p = NBRoomCrossing()
    p.construct()
    result = p
  of 0x4e425350'i32:
    let p = NBStartPiece()
    p.construct()
    result = p
  of 0x4e425352'i32:
    let p = NBStairsRoom()
    p.construct()
    result = p
  of 0x4e425354'i32:
    let p = NBBridgeStraight()
    p.construct()
    result = p
  of 0x4e434241'i32:
    let p = NBCastleCorridorTBalconyPiece()
    p.construct()
    result = p
  of 0x4e434343'i32:
    let p = NBCastleSmallCorridorCrossingPiece()
    p.construct()
    result = p
  of 0x4e43454e'i32:
    let p = NBCastleEntrance()
    p.construct()
    result = p
  of 0x4e434c54'i32:
    let p = NBCastleSmallCorridorLeftTurnPiece()
    p.construct()
    result = p
  of 0x4e435254'i32:
    let p = NBCastleSmallCorridorRightTurnPiece()
    p.construct()
    result = p
  of 0x4e435343'i32:
    let p = NBCastleSmallCorridorPiece()
    p.construct()
    result = p
  of 0x4e435352'i32:
    let p = NBCastleStalkRoom()
    p.construct()
    result = p
  of 0x4e435354'i32:
    let p = NBCastleCorridorStairsPiece()
    p.construct()
    result = p
  of 0x4f4d3258'i32:
    let p = OceanMonumentDoubleXRoom()
    p.construct()
    result = p
  of 0x4f4d3259'i32:
    let p = OceanMonumentDoubleYRoom()
    p.construct()
    result = p
  of 0x4f4d325a'i32:
    let p = OceanMonumentDoubleZRoom()
    p.construct()
    result = p
  of 0x4f4d4255'i32:
    let p = MonumentBuilding()
    p.construct()
    result = p
  of 0x4f4d4352'i32:
    let p = OceanMonumentCoreRoom()
    p.construct()
    result = p
  of 0x4f4d4552'i32:
    let p = OceanMonumentEntryRoom()
    p.construct()
    result = p
  of 0x4f4d5048'i32:
    let p = OceanMonumentPenthouse()
    p.construct()
    result = p
  of 0x4f4d5352'i32:
    let p = OceanMonumentSimpleRoom()
    p.construct()
    result = p
  of 0x4f4d5452'i32:
    let p = OceanMonumentSimpleTopRoom()
    p.construct()
    result = p
  of 0x4f4d5752'i32:
    let p = OceanMonumentWingRoom()
    p.construct()
    result = p
  of 0x4f4d5859'i32:
    let p = OceanMonumentDoubleXYRoom()
    p.construct()
    result = p
  of 0x4f4d595a'i32:
    let p = OceanMonumentDoubleYZRoom()
    p.construct()
    result = p
  of 0x53483543'i32:
    let p = SHFiveCrossing()
    p.construct()
    result = p
  of 0x53484348'i32:
    let p = SHChestCorridor()
    p.construct()
    result = p
  of 0x53484649'i32:
    let p = SHFillerCorridor()
    p.construct()
    result = p
  of 0x53484c49'i32:
    let p = SHLibrary()
    p.construct()
    result = p
  of 0x53484c54'i32:
    let p = SHLeftTurn()
    p.construct()
    result = p
  of 0x53485048'i32:
    let p = SHPrisonHall()
    p.construct()
    result = p
  of 0x53485052'i32:
    let p = SHPortalRoom()
    p.construct()
    result = p
  of 0x53485243'i32:
    let p = SHRoomCrossing()
    p.construct()
    result = p
  of 0x53485254'i32:
    let p = SHRightTurn()
    p.construct()
    result = p
  of 0x53485344'i32:
    let p = SHStairsDown()
    p.construct()
    result = p
  of 0x53485350'i32:
    let p = SHStartPiece()
    p.construct()
    result = p
  of 0x53485353'i32:
    let p = SHStraightStairsDown()
    p.construct()
    result = p
  of 0x53485354'i32:
    let p = SHStraight()
    p.construct()
    result = p
  of 0x56493252'i32:
    let p = TwoRoomHouse()
    p.construct()
    result = p
  of 0x56494248'i32:
    let p = BookHouse()
    p.construct()
    result = p
  of 0x56494446'i32:
    let p = DoubleFarmland()
    p.construct()
    result = p
  of 0x5649464c'i32:
    let p = Farmland()
    p.construct()
    result = p
  of 0x56494854'i32:
    let p = SmallHut()
    p.construct()
    result = p
  of 0x56494c50'i32:
    let p = LightPost()
    p.construct()
    result = p
  of 0x56495047'i32:
    let p = PigHouse()
    p.construct()
    result = p
  of 0x56495348'i32:
    let p = SimpleHouse()
    p.construct()
    result = p
  of 0x5649534d'i32:
    let p = Smithy()
    p.construct()
    result = p
  of 0x56495350'i32:
    let p = StartPiece()
    construct(Well(p))
    p.lastPlaced = ""
    p.pendingHouses = @[]
    p.pendingRoads = @[]
    p.pieceWeights = @[]
    p.biomeSource = nil
    result = p
  of 0x56495352'i32:
    let p = StraightRoad()
    p.construct()
    result = p
  of 0x56495354'i32:
    let p = SmallTemple()
    p.construct()
    result = p
  of 0x56495745'i32:
    let p = Well()
    p.construct()
    result = p
  of 0x574c4d50'i32:
    let p = WoodlandMansionPiecesWoodlandMansionPiece()
    p.construct(manager)
    result = p
  of 0x57544348'i32:
    let p = SwamplandHut()
    p.construct(0, 0)
    result = p
  else:
    result = nil
