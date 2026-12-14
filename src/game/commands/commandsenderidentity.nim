import api

proc hasPermission(T: typedesc[CommandSenderIdentity], level: CommandPermissionLevel): bool {.impl: "commandsenderidentity_hasPermission".} =
  true
