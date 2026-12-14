import api

proc stringToCommandPermissionLevel(T: typedesc[GlobalScope], name: string): CommandPermissionLevel {.impl: "commandparsing_stringToCommandPermissionLevel".} =
  case Util.toLower(name)
  of "any": CommandPermissionLevel(0)
  of "gamemasters": CommandPermissionLevel(1)
  of "admin": CommandPermissionLevel(2)
  of "host": CommandPermissionLevel(3)
  of "owner": CommandPermissionLevel(4)
  of "internal": CommandPermissionLevel(5)
  else: CommandPermissionLevel(0)

proc commandParameterTypeToString(T: typedesc[GlobalScope], kind: CommandParameterType): string {.impl: "commandparsing_commandParameterTypeToString".} =
  case kind
  of cptFloat: "float"
  of cptInt: "int"
  of cptString, cptStringEnum, cptRawText: "string"
  of cptBlockPos: "blockpos"
  of cptTarget: "target"
  of cptBool: "bool"
  of cptRotation: "rotation"
  of cptResultList: "result_list"
  of cptVec3: "vec3"
  of cptComponents: "components"
  else: ""

proc stringToTargetSelectType(T: typedesc[GlobalScope], name: string): uint8 {.impl: "commandparsing_stringToTargetSelectType".} =
  case Util.toLower(name)
  of "nearestplayer": 0'u8
  of "randomplayer": 1'u8
  of "allplayers": 2'u8
  of "allentities": 3'u8
  else: 4'u8
