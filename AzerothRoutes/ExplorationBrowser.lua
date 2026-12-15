-- A continent, region, or area is identified by its route key and original pin.
local browser = {}
AzerothRouteExplorationBrowser = browser

local empty = {}
local function normalized(text)
    return text:lower():gsub('’', "'"):match('^%s*(.-)%s*$')
end

local function byName(a, b)
    if a.name ~= b.name then return a.name < b.name end
    return (a.number or 0) < (b.number or 0)
end

local function buildCatalog()
    local catalog = {}
    for key, route in pairs(AzerothRouteData) do
        local name = AzerothRoutePointer.ContinentNames[key]
        local continent = {name = name, key = key, regions = {}}
        local byFile = {}
        for n = 1, route.numbered do
            local stop = route.stops[n]
            if stop[4] == 'explore' then
                local file = stop[2]
                local region = byFile[file]
                if not region then
                    local zone = route.zones[file][1]
                    region = {key = key, name = zone, info = zone .. ' • ' .. name, areas = {}, numbers = {}}
                    byFile[file] = region
                    table.insert(continent.regions, region)
                end
                local area = {
                    key = key, name = stop[3], number = n, info = stop[3] .. ' • ' .. region.name .. ' #' .. n,
                    search = normalized(stop[3] .. ' ' .. region.name .. ' ' .. name),
                }
                table.insert(region.areas, area)
                table.insert(region.numbers, n)
            end
        end
        if #continent.regions > 0 then
            for _, region in ipairs(continent.regions) do table.sort(region.areas, byName) end
            table.sort(continent.regions, byName)
            table.insert(catalog, continent)
        end
    end
    table.sort(catalog, byName)
    return catalog
end

-- Keep the full underlying region when searching, including its complete set of
-- pin numbers for whole-region progress actions.
local function searchCatalog(catalog, query)
    if query == '' then return catalog, empty end
    local roots, children = {}, {}
    for _, continent in ipairs(catalog) do
        local regions = {}
        for _, region in ipairs(continent.regions) do
            local areas = {}
            for _, area in ipairs(region.areas) do
                if area.search:find(query, 1, true) then table.insert(areas, area) end
            end
            if #areas > 0 then
                children[region] = areas
                table.insert(regions, region)
            end
        end
        if #regions > 0 then
            children[continent] = regions
            table.insert(roots, continent)
        end
    end
    return roots, children
end

local function marker(item)
    if not item.number then return '' end
    if AzerothRouteProgress.Override(item.key, item.number) == 'redo' then return 'Redo' end
    return AzerothRouteProgress.Status(item.key, item.number) == 'done' and 'Done' or ''
end

local function tip(self)
    local item = self.item
    if not item then return end
    GameTooltip:SetOwner(self, 'ANCHOR_RIGHT')
    GameTooltip:SetText(item.name)
    if item.numbers then
        local done = 0
        for _, n in ipairs(item.numbers) do
            if AzerothRouteProgress.Status(item.key, n) == 'done' then done = done + 1 end
        end
        GameTooltip:AddLine(('%d / %d explored'):format(done, #item.numbers), 1, 1, 1)
    elseif item.number then
        local stop = AzerothRouteData[item.key].stops[item.number]
        GameTooltip:AddLine(('%s  %.1f, %.1f'):format(AzerothRouteData[item.key].zones[stop[2]][1], stop[5], stop[6]), 1, 1, 1)
    end
    GameTooltip:Show()
end

local function text(parent, font, x, y)
    local label = parent:CreateFontString(nil, 'ARTWORK', font)
    label:SetPoint('TOPLEFT', parent, 'TOPLEFT', x, -y)
    label:SetJustifyH('LEFT')
    return label
end

local function drawColumn(column)
    local size = #column.items
    local pageSize = #column.rows
    local pages = math.max(1, math.ceil(size / pageSize))
    column.page = math.min(column.page, pages)
    for i, row in ipairs(column.rows) do
        local item = column.items[(column.page - 1) * pageSize + i]
        row.item = item
        if item then
            row.title:SetText(item.name)
            local state = marker(item)
            row.state:SetText(state)
            row.title:SetPoint('RIGHT', row, 'RIGHT', state == '' and -2 or -32, 0)
            if item == column.selected then row:LockHighlight() else row:UnlockHighlight() end
            row:Show()
        else
            row:Hide()
        end
    end
    if pages > 1 then
        column.back:Show()
        column.forward:Show()
        column.pageLabel:SetText(('%d/%d'):format(column.page, pages))
        if column.page > 1 then column.back:Enable() else column.back:Disable() end
        if column.page < pages then column.forward:Enable() else column.forward:Disable() end
    else
        column.back:Hide()
        column.forward:Hide()
        column.pageLabel:SetText('')
    end
end

local function buildColumn(parent, title, previous, pageSize, click)
    local frame = CreateFrame('Frame', 'AzerothRoutesExplore' .. title .. 'Column', parent)
    if previous then
        frame:SetPoint('TOPLEFT', previous.frame, 'TOPRIGHT', 4, 0)
        local divider = frame:CreateTexture(nil, 'BACKGROUND')
        divider:SetTexture(0.6, 0.52, 0.37, 0.5)
        divider:SetPoint('TOPLEFT', frame, 'TOPLEFT', -3, 0)
        divider:SetPoint('BOTTOMLEFT', frame, 'BOTTOMLEFT', -3, 0)
        divider:SetWidth(1)
    else
        frame:SetPoint('TOPLEFT', parent, 'TOPLEFT', 0, 0)
    end
    frame:SetHeight(parent:GetHeight())
    text(frame, 'GameFontNormal', 4, 1):SetText(title)
    local column = {frame = frame, rows = {}, items = empty, page = 1}
    local function move(delta)
        local page = math.max(1, math.min(math.ceil(#column.items / pageSize), column.page + delta))
        if page ~= column.page then column.page = page; drawColumn(column) end
    end
    local function wheel(_, direction) move(direction > 0 and -1 or 1) end
    frame:EnableMouseWheel(true)
    frame:SetScript('OnMouseWheel', wheel)
    for i = 1, pageSize do
        local row = CreateFrame('Button', nil, frame)
        local top = -24 - (i - 1) * 20
        row:SetPoint('TOPLEFT', frame, 'TOPLEFT', 0, top)
        row:SetPoint('TOPRIGHT', frame, 'TOPRIGHT', 0, top)
        row:SetHeight(19)
        row:SetHighlightTexture('Interface\\QuestFrame\\UI-QuestTitleHighlight')
        row.title = row:CreateFontString(nil, 'ARTWORK', 'GameFontHighlight')
        row.title:SetPoint('LEFT', row, 'LEFT', 2, 0)
        row.title:SetHeight(15)
        row.title:SetJustifyH('LEFT')
        row.state = row:CreateFontString(nil, 'ARTWORK', 'GameFontNormalSmall')
        row.state:SetPoint('RIGHT', row, 'RIGHT', -2, 0)
        row:SetScript('OnClick', function(self) click(self.item) end)
        row:SetScript('OnEnter', tip)
        row:SetScript('OnLeave', function() GameTooltip:Hide() end)
        row:EnableMouseWheel(true)
        row:SetScript('OnMouseWheel', wheel)
        column.rows[i] = row
    end
    local function pager(label, anchor, x, delta)
        local button = CreateFrame('Button', nil, frame, 'UIPanelButtonTemplate')
        button:SetPoint(anchor, frame, anchor, x, 0)
        button:SetWidth(22)
        button:SetHeight(20)
        button:SetText(label)
        button:SetScript('OnClick', function() move(delta) end)
        return button
    end
    column.back = pager('<', 'BOTTOMLEFT', 0, -1)
    column.forward = pager('>', 'BOTTOMRIGHT', 0, 1)
    column.pageLabel = frame:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
    column.pageLabel:SetPoint('BOTTOM', frame, 'BOTTOM', 0, 4)
    return column
end

function browser.Create(parent, onSelection, pageSize)
    local continent, region, area
    local catalog, query, roots, children
    local selected, noMatches
    local function update()
        continent.items = roots or empty
        local c, r = continent.selected, region.selected
        region.items = c and (children[c] or c.regions) or empty
        area.items = r and (children[r] or r.areas) or empty
        drawColumn(continent)
        drawColumn(region)
        drawColumn(area)
        noMatches:SetText(#continent.items == 0 and 'No matches' or '')
        onSelection(selected)
    end
    continent = buildColumn(parent, 'Continent', nil, math.min(4, pageSize), function(item)
        continent.selected, region.selected, area.selected, selected = item, nil, nil, nil
        region.page, area.page = 1, 1
        update()
    end)
    region = buildColumn(parent, 'Region', continent, pageSize, function(item)
        region.selected, area.selected, selected = item, nil, item
        area.page = 1
        update()
    end)
    area = buildColumn(parent, 'Area', region, pageSize, function(item)
        area.selected, selected = item, item
        update()
    end)
    noMatches = text(continent.frame, 'GameFontHighlightSmall', 2, 20)
    area.frame:SetPoint('TOPRIGHT', parent, 'TOPRIGHT', 0, 0)
    local function resize(_, width)
        if width and width > 8 then
            continent.frame:SetWidth(math.floor((width - 8) * 0.23))
            region.frame:SetWidth(math.floor((width - 8) * 0.34))
        end
    end
    parent:SetScript('OnSizeChanged', resize)
    resize(parent, parent:GetWidth())

    local view = {}
    function view:Refresh(input)
        if not catalog then catalog = buildCatalog() end
        local value = normalized(input or '')
        if value ~= query then
            query, selected, area.selected = value, nil, nil
            roots, children = searchCatalog(catalog, query)
            continent.selected = query ~= '' and #roots == 1 and roots[1] or nil
            local regions = continent.selected and children[continent.selected]
            region.selected = regions and #regions == 1 and regions[1] or nil
            continent.page, region.page, area.page = 1, 1, 1
        end
        update()
    end
    function view:Clear()
        catalog, roots, children, query, selected = nil, nil, nil, nil, nil
        for _, column in ipairs({continent, region, area}) do
            column.items, column.selected, column.page = empty, nil, 1
            for _, row in ipairs(column.rows) do row.item = nil end
        end
    end
    return view
end
