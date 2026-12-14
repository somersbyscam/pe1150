import api

proc construct(self: var PermissionsHandler) {.impl: "permissionshandler_construct".} =
  self.commandPermissions = CommandPermissionLevel(0)

proc addSaveData(self: PermissionsHandler, tag: CompoundTag) {.impl: "permissionshandler_addSaveData".} =
  tag.putInt("permissionsLevel", int32(self.commandPermissions) and 0xff)

proc loadSaveData(self: var PermissionsHandler, tag: CompoundTag) {.impl: "permissionshandler_loadSaveData".} =
  if tag.contains("permissionsLevel"):
    self.commandPermissions = CommandPermissionLevel(tag.getInt("permissionsLevel") and 0xff)

proc getCommandPermissions(self: PermissionsHandler): CommandPermissionLevel {.impl: "permissionshandler_getCommandPermissions".} =
  self.commandPermissions

proc setCommandPermissions(self: var PermissionsHandler, level: CommandPermissionLevel) {.impl: "permissionshandler_setCommandPermissions".} =
  self.commandPermissions = level
