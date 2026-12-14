import std/strutils
import api

proc destruct(self: Command) {.impl: "command_destruct".} =
  discard

proc construct(self: Command, name: string, permissionLevel: CommandPermissionLevel, description: string) {.impl: "command_construct".} =
  self.name = name
  self.version = 0
  self.permissionLevel = permissionLevel
  self.commandType = CommandType(0)
  self.description = description
  self.usage = ""
  self.unk14 = true
  self.unk15 = [0'u8, 0, 0, 0]
  self.unk19 = true
  self.overloads = @[]

proc construct(self: Command, other: Command, version: uint8) {.impl: "command_constructV2".} =
  self.name = other.name
  self.version = version
  self.permissionLevel = other.permissionLevel
  self.commandType = other.commandType
  self.description = move(other.description)
  self.usage = move(other.usage)
  self.unk14 = other.unk14
  self.unk15 = other.unk15
  self.unk19 = other.unk19
  self.overloads = move(other.overloads)

proc setType(self: Command, version: uint8, kind: CommandType) {.impl: "command_setType".} =
  if version == 0:
    self.commandType = kind

proc addCommandOverload(self: Command, overload: CommandOverload) {.impl: "command_addCommandOverload".} =
  for existing in self.overloads:
    if existing.getName() == overload.getName():
      return
  if self.usage.len != 0:
    self.usage.add("\n")
  self.usage.add("- /" & self.name & " " & overload.getUsage())
  self.overloads.add(overload)

proc getCommandOverload(self: Command, name: string): CommandOverload {.impl: "command_getCommandOverload".} =
  for overload in self.overloads:
    if overload.getName() == name:
      return overload

proc getCommandOverloadConst(self: Command, name: string): CommandOverload {.impl: "command_getCommandOverloadConst".} =
  for overload in self.overloads:
    if overload.getName() == name:
      return overload

proc getRequiredPermissions(self: Command): CommandPermissionLevel {.impl: "command_getRequiredPermissions".} =
  self.permissionLevel

proc stringToParameterType(T: typedesc[Command], name: string): CommandParameterType {.impl: "command_stringToParameterType".} =
  case name.toUpperAscii()
  of "FLOAT": cptFloat
  of "INT": cptInt
  of "STRING": cptString
  of "BLOCKPOS": cptBlockPos
  of "TARGET": cptTarget
  of "BOOL": cptBool
  of "STRINGENUM": cptStringEnum
  of "RAWTEXT": cptRawText
  of "ROTATION": cptRotation
  of "RESULT_LIST": cptResultList
  of "VEC3": cptVec3
  of "COMPONENTS": cptComponents
  else: cptUnknown
