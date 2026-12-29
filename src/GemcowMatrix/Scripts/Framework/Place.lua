--[[
    Place
    Puts pieces where they go. Each gives back the piece's slot, which can still move it later.

    - Place.At(canvas, piece, x, y, width, height) puts it on a "CanvasPanel", from the top left corner. Leave out the
      width and height to let it be its own size.
    - Place.From(canvas, piece, from, pivot, x, y, width, height) measures from somewhere else. From is a part of the
      canvas, and pivot is the part of the piece that goes there, each with X and Y from 0 to 1. Place.CENTRE is the
      middle.
    - Place.Everywhere(canvas, piece, edges) makes it fill the canvas. Edges leaves some space around it.
    - Place.Under(list, piece, gap) puts it at the bottom of a "VerticalBox", with a gap above it.
    - Place.Edges(left, top, right, bottom) is the space around something, for the engine. Any can be left out.
]]

local Place = {}

local CORNER, FAR_CORNER = { X = 0.0, Y = 0.0 }, { X = 1.0, Y = 1.0 }
Place.CENTRE = { X = 0.5, Y = 0.5 }

function Place.Edges(left, top, right, bottom)
    return { Left = left or 0, Top = top or 0, Right = right or 0, Bottom = bottom or 0 }
end

local function Size(slot, width, height)
    if width then slot:SetSize({ X = width, Y = height }) else slot:SetAutoSize(true) end
end

function Place.At(canvas, piece, x, y, width, height)
    local slot = canvas:AddChildToCanvas(piece)
    slot:SetPosition({ X = x, Y = y })
    Size(slot, width, height)
    return slot
end

function Place.From(canvas, piece, from, pivot, x, y, width, height)
    local slot = canvas:AddChildToCanvas(piece)
    slot:SetAnchors({ Minimum = from, Maximum = from })
    slot:SetAlignment(pivot)
    slot:SetPosition({ X = x, Y = y })
    Size(slot, width, height)
    return slot
end

function Place.Everywhere(canvas, piece, edges)
    local slot = canvas:AddChildToCanvas(piece)
    slot:SetAnchors({ Minimum = CORNER, Maximum = FAR_CORNER })
    slot:SetOffsets(edges or Place.Edges())
    return slot
end

function Place.Under(list, piece, gap)
    local slot = list:AddChildToVerticalBox(piece)
    slot:SetPadding(Place.Edges(0, gap))
    return slot
end

return Place
