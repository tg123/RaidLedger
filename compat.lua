local _, ADDONSELF = ...

-- Prefer namespaced APIs; legacy globals only exist via deprecation fallbacks (or not at all on Midnight).
local compat = {}
ADDONSELF.compat = compat

compat.GetItemInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
compat.GetItemIcon = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
compat.SendChatMessage = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
compat.BNSendWhisper = (C_BattleNet and C_BattleNet.SendWhisper) or BNSendWhisper

compat.ChatEdit_InsertLink = function(link)
    if ChatFrameUtil and ChatFrameUtil.InsertLink then
        return ChatFrameUtil.InsertLink(link)
    end
    return ChatEdit_InsertLink(link)
end

compat.ChatEdit_GetActiveWindow = function()
    if ChatFrameUtil and ChatFrameUtil.GetActiveWindow then
        return ChatFrameUtil.GetActiveWindow()
    end
    return ChatEdit_GetActiveWindow()
end

compat.LE_ITEM_QUALITY_RARE = (Enum and Enum.ItemQuality and Enum.ItemQuality.Rare) or LE_ITEM_QUALITY_RARE or 3
compat.LE_AUTOCOMPLETE_PRIORITY_IN_GROUP = (Enum and Enum.AutoCompletePriority and Enum.AutoCompletePriority.InGroup) or LE_AUTOCOMPLETE_PRIORITY_IN_GROUP

compat.issecretvalue = issecretvalue or function() return false end
