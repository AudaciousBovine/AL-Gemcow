--[[
    Images
    The game's bigger pictures that can go on a piece (see Looks.lua), such as its logo. To add one, add a line here,
    and its name to Bezel's Localization folder, as Image.<Name>.

    - Images.NAMES is what each one is called, with None first.
    - Images.Path(name) is where its picture is, or nil for None.
    - Images.Height(name, width) is how tall it is at that width, so it keeps its shape.
]]

local Images = {}

local MENU = "/Game/AGCMC/MenuAndSetting/"

-- Width and Height are the picture's own.
local PICTURES = {
    { Name = "LogoEnglish", Path = MENU .. "logo_en", Width = 1920, Height = 755 },
    { Name = "LogoChinese", Path = MENU .. "logo_cn_临时", Width = 1465, Height = 488 },
}

Images.NONE = "None"
Images.NAMES = { Images.NONE }

local byName = {}
for i, picture in ipairs(PICTURES) do
    byName[picture.Name] = picture
    Images.NAMES[i + 1] = picture.Name
end

function Images.Path(name) return byName[name] and byName[name].Path end

function Images.Height(name, width) return width * byName[name].Height / byName[name].Width end

return Images
