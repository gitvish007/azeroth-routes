-- Column browsers for exploration areas, dungeons and raids.
local browser = {}
AzerothRouteBrowser = browser

local empty = {}
local function normalized(text)
    return text:lower():gsub('’', "'"):match('^%s*(.-)%s*$')
end

local function byName(a, b)
    if a.name ~= b.name then return a.name < b.name end
    if a.key ~= b.key then return a.key < b.key end
    return (a.number or 0) < (b.number or 0)
end

local function buildExploration()
    local catalog = {}
    for key, route in pairs(AzerothRouteData) do
        local name = AzerothRoutePointer.ContinentNames[key]
        local continent = {name = name, key = key, items = {}}
        local byFile = {}
        for n = 1, route.numbered do
            local stop = route.stops[n]
            if stop[4] == 'explore' then
                local file = stop[2]
                local region = byFile[file]
                if not region then
                    local zone = route.zones[file][1]
                    region = {key = key, name = zone, info = zone .. ' • ' .. name, items = {}, numbers = {}}
                    byFile[file] = region
                    table.insert(continent.items, region)
                end
                local area = {
                    key = key, name = stop[3], number = n, info = stop[3] .. ' • ' .. region.name .. ' #' .. n,
                    search = normalized(stop[3] .. ' ' .. region.name .. ' ' .. name),
                }
                table.insert(region.items, area)
                table.insert(region.numbers, n)
            end
        end
        if #continent.items > 0 then
            for _, region in ipairs(continent.items) do table.sort(region.items, byName) end
            table.sort(continent.items, byName)
            table.insert(catalog, continent)
        end
    end
    table.sort(catalog, byName)
    return catalog
end

local function buildInstances(activity)
    local catalog = {
        {key = 'classic', name = 'Classic', items = {}},
        {key = 'tbc', name = 'Burning Crusade', items = {}},
        {key = 'wrath', name = 'Wrath', items = {}},
    }
    local byExpansion = {}
    for _, group in ipairs(catalog) do byExpansion[group.key] = group end
    local kind = activity == 'dungeons' and 'portal' or 'raid'
    local label = activity == 'dungeons' and 'Dungeon' or 'Raid'
    for key, route in pairs(AzerothRouteData) do
        for number = 1, route.numbered do
            local stop = route.stops[number]
            if stop[4] == kind then
                local group = byExpansion[AzerothRoutePointer:Expansion(key, stop)]
                local location = route.zones[stop[2]][1] .. ' • ' .. AzerothRoutePointer.ContinentNames[key]
                local otherGroup = byExpansion[stop.alsoExpansion]
                local expansions = otherGroup and (group.name .. ' / ' .. otherGroup.name) or group.name
                local search = normalized(stop[3] .. ' ' .. location .. ' ' .. expansions)
                local aliases = AzerothRouteCommands.NameAliases[normalized(stop[3])]
                if aliases then search = search .. ' ' .. table.concat(aliases, ' ') end
                local item = {
                    key = key, number = number, name = stop[3], search = search,
                    info = label .. ' #' .. number .. ' • ' .. location .. ' • ' .. expansions,
                }
                table.insert(group.items, item)
                if otherGroup then table.insert(otherGroup.items, item) end
            end
        end
    end
    for _, group in ipairs(catalog) do table.sort(group.items, byName) end
    return catalog
end

-- Search only changes the visible path. Region actions keep their full set of pins.
local function searchItems(items, query, children)
    local matches = {}
    for _, item in ipairs(items) do
        if item.items then
            local found = searchItems(item.items, query, children)
            if #found > 0 then
                children[item] = found
                table.insert(matches, item)
            end
        elseif item.search:find(query, 1, true) then
            table.insert(matches, item)
        end
    end
    return matches
end

local function contains(items, target)
    for _, item in ipairs(items) do
        if item == target then return true end
    end
    return false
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
        AzerothRouteOptions.AddInstanceTooltip(GameTooltip, item.key, item.number)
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
            local state = column.status and column.status(item) or ''
            row.state:SetText(state)
            row.title:SetPoint('RIGHT', row, 'RIGHT', -4 - row.state:GetStringWidth(), 0)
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

local function buildColumn(parent, prefix, title, previous, pageSize, click)
    local frame = CreateFrame('Frame', prefix .. title .. 'Column', parent)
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
        if page == column.page then return end
        column.page = page
        if column.selected then click(nil) else drawColumn(column) end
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

function browser.Create(parent, activity, onSelection, pageSize, instanceStatus)
    local explore = activity == 'exploration'
    local prefix = explore and 'AzerothRoutesExplore' or
        (activity == 'dungeons' and 'AzerothRoutesDungeons' or 'AzerothRoutesRaids')
    local root, region, leaf
    local catalog, roots, children, selected
    local lastQuery, lastScopes, rootMessage, leafMessage
    local finderHint
    if activity == 'dungeons' then
        -- Use the line between Search and the column headings so all rows still fit.
        finderHint = parent:CreateFontString(nil, 'ARTWORK', 'GameFontHighlightSmall')
        finderHint:SetPoint('BOTTOMLEFT', parent, 'TOPLEFT', 2, 3)
        finderHint:SetPoint('BOTTOMRIGHT', parent, 'TOPRIGHT', -2, 3)
        finderHint:SetJustifyH('LEFT')
        finderHint:SetText('|cffffd100Dungeon Finder|r   Queue for the difficulty you need under Specific Dungeons. Accept the invitation to teleport inside.')
        finderHint:Hide()
    end

    local function visibleChildren(item)
        return item and (children[item] or item.items) or empty
    end

    local function draw()
        root.items = roots
        if finderHint then
            if root.selected and root.selected.key == 'wrath' then finderHint:Show() else finderHint:Hide() end
        end
        if region then
            region.items = visibleChildren(root.selected)
            leaf.items = visibleChildren(region.selected)
            drawColumn(region)
        else
            leaf.items = visibleChildren(root.selected)
            local hasEmptyGroup = root.selected and #leaf.items == 0
            leafMessage:SetText(hasEmptyGroup and ('No ' .. activity .. ' in this expansion.') or '')
        end
        drawColumn(root)
        drawColumn(leaf)
        onSelection(selected)
    end

    root = buildColumn(parent, prefix, explore and 'Continent' or 'Expansion', nil, 4, function(item)
        root.selected, selected = item, nil
        if region then region.selected, region.page = nil, 1 end
        leaf.selected, leaf.page = nil, 1
        draw()
    end)
    if explore then
        region = buildColumn(parent, prefix, 'Region', root, pageSize, function(item)
            region.selected, selected = item, item
            leaf.selected, leaf.page = nil, 1
            draw()
        end)
    end
    local leafTitle = explore and 'Area' or (activity == 'dungeons' and 'Dungeon' or 'Raid')
    leaf = buildColumn(parent, prefix, leafTitle, region or root, pageSize, function(item)
        leaf.selected, selected = item, item
        draw()
    end)
    leaf.status = explore and marker or instanceStatus
    rootMessage = text(root.frame, 'GameFontHighlightSmall', 2, 24)
    if not explore then leafMessage = text(leaf.frame, 'GameFontHighlightSmall', 2, 24) end
    leaf.frame:SetPoint('TOPRIGHT', parent, 'TOPRIGHT', 0, 0)
    local function resize(_, width)
        if width and width > 8 then
            root.frame:SetWidth(math.floor((width - 8) * (explore and 0.23 or 0.30)))
            if region then region.frame:SetWidth(math.floor((width - 8) * 0.34)) end
        end
    end
    parent:SetScript('OnSizeChanged', resize)
    resize(parent, parent:GetWidth())

    local view = {}
    function view:Refresh(input, scopes)
        if not catalog then catalog = explore and buildExploration() or buildInstances(activity) end
        local query = normalized(input or '')
        if query ~= lastQuery or scopes ~= lastScopes then
            local enabled = {}
            for _, item in ipairs(catalog) do
                if scopes[item.key] then table.insert(enabled, item) end
            end
            children = {}
            roots = query == '' and enabled or searchItems(enabled, query, children)
            if query ~= lastQuery or not contains(roots, root.selected) then
                selected = nil
                root.selected = #roots == 1 and roots[1] or nil
                if region then
                    local regions = visibleChildren(root.selected)
                    region.selected = query ~= '' and #regions == 1 and regions[1] or nil
                    region.page = 1
                end
                leaf.selected, leaf.page = nil, 1
                root.page = 1
            end
            if #enabled == 0 then
                rootMessage:SetText(explore and 'Choose a continent' or 'Choose an expansion')
            else
                rootMessage:SetText(#roots == 0 and 'No matches' or '')
            end
            lastQuery, lastScopes = query, scopes
        end
        draw()
    end
    function view:Clear()
        catalog, roots, children, selected, lastQuery, lastScopes = nil, nil, nil, nil, nil, nil
        for _, column in ipairs({root, leaf, region}) do
            column.items, column.selected, column.page = empty, nil, 1
            for _, row in ipairs(column.rows) do row.item = nil end
        end
    end
    return view
end
