local _, ADDONSELF = ...
local T = ADDONSELF.test
local OpenSettings = ADDONSELF.compat.OpenSettings

T.describe("options", function()
    T.it("open on the page of the addon", function()
        if SettingsPanel:IsShown() then
            T.skip("close the settings first")
        end

        OpenSettings(ADDONSELF.settingcategory)
        local current = SettingsPanel:GetCurrentCategory()
        HideUIPanel(SettingsPanel)

        T.assert.not_nil(current, "no page is selected")
        T.assert.equal(ADDONSELF.settingcategory:GetID(), current:GetID(), "selected page")
    end)
end)
