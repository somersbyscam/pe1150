import api

proc gameTypeToString(T: typedesc[GameTypeConv], gameType: GameType): string {.impl: "gametypeconv_gameTypeToString".} =
  case int32(gameType)
  of 2: "createWorldScreen.gameMode.adventure"
  of 1: "createWorldScreen.gameMode.creative"
  of 0: "createWorldScreen.gameMode.survival"
  else: ""

proc gameTypeToNonLocString(T: typedesc[GameTypeConv], gameType: GameType): string {.impl: "gametypeconv_gameTypeToNonLocString".} =
  case int32(gameType)
  of 2: "Adventure"
  of 1: "Creative"
  of 0: "Survival"
  else: ""

proc stringToGameType(T: typedesc[GameTypeConv], name: string): GameType {.impl: "gametypeconv_stringToGameType".} =
  let lower = Util.toLower(name)
  if lower == "survival": GameType(0)
  elif lower == "creative": GameType(1)
  elif lower == "adventure": GameType(2)
  else: GameType(-1)

proc stringToIndividualGameType(T: typedesc[GameTypeConv], name: string): GameType {.impl: "gametypeconv_stringToIndividualGameType".} =
  let lower = Util.toLower(name)
  if lower == "survival" or lower == "s": GameType(0)
  elif lower == "creative" or lower == "c": GameType(1)
  elif lower == "adventure" or lower == "a": GameType(2)
  else: GameType(-1)

proc intToGameType(T: typedesc[GameTypeConv], value: int32): GameType {.impl: "gametypeconv_intToGameType".} =
  if cast[uint32](value) < 3: GameType(value) else: GameType(-1)
