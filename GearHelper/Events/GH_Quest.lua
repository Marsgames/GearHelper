function GHEvents:QUEST_COMPLETE()
    GearHelper:AutoAcceptQuestReward()
end

-- Les objets des récompenses peuvent arriver après l'affichage de la fenêtre
function GHEvents:QUEST_ITEM_UPDATE()
    GearHelper:ShowQuestRewardScores()
end
