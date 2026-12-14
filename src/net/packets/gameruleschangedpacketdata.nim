import api

proc addRule(self: var GameRulesChangedPacketData, name: string, rule: GameRule) {.impl: "gameruleschangedpacketdata_addRule".} =
  self.rules.add GameRulesChangedPacketDataNamedRule(name: name, rule: rule)
