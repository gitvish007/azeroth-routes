-- North-up coordinates, in yards. No altitude is available on an unpatched
-- client. Prefer a named room when the same X/Y occurs on several levels.
local floors = {}
AzerothRouteIndoorFloors = floors

-- WMOAreaTable (build 12340, Karazhan area 3457). Keys omit the initial
-- article and trailing spaces. Only rooms with an identifiable view belong
-- here. The Broken Stair spans several levels and is deliberately ambiguous.
local rooms = {
    ["gatehouse"] = 1, ["livery stables"] = 1, ["servants' quarters"] = 1,
    ["banquet hall"] = 2, ["grand ballroom"] = 2,
    ["guest chambers"] = 3, ["opera hall"] = 3,
    ["master's terrace"] = 4, ["menagerie"] = 5,
    ["repository"] = 6, ["guardian's library"] = 7,
    ["celestial watch"] = 8, ["gamesman's hall"] = 9,
    ["netherspace"] = 10,
}

-- Walkable polygons from the floor plans, including their connecting
-- passages, sampled every ~3 yards. Each row consists of hex byte pairs
-- [first column, end column) for each run of walkable cells. The grid is
-- square and uses the same origin and size as the corresponding atlas view.
-- Reading spans in place avoids allocating a dense matrix on login.
local terrain = {
    [389] = {
        { -- Ragefire Chasm
            "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
            "", "", "", "", "", "", "", "", "", "", "", "", "", "7e828386", "79828388", "798b",
            "798d", "798e", "798e", "808e", "818e8f91", "8193", "7e93", "7d93", "7d92", "7c92",
            "7b91", "7a91", "7a90", "7990", "798f", "798f", "788e", "798e", "788e", "788d", "788c",
            "788b", "798a", "5a5e7b7c8189", "59608288", "58658288", "57678287", "57616368828a",
            "5668818a", "566f8289", "56708289", "567182878889", "56728288", "566062738288",
            "566162738289", "567381898a8c", "56737e8c", "56747e8c", "56767e8c", "56777e8b",
            "565a5b787f8b", "56797f828388898b", "56686a6f727a7f8b", "56686b6f737a8289",
            "57676b6e737b8289", "58676a6e737b7c7d8289", "58676a6d73818289", "5b67696c7388",
            "5b6364676873748283888b8f", "5c6364888991", "5c888991", "5c7b7d91", "5d7b7d91",
            "5f68697b7e8c8e91", "5f686a7a7e8c8d91", "5f686b7a7e8b8d91", "5e686e797e8b8d91",
            "5e686e7a7f8a8d91", "5d686e7a7f898d91", "5d68707a7f898d91", "40455d686f7a7f898d92",
            "374648495c686e7b7f8a8d91", "364a56575c686f7b7f87888a8d91",
            "3540414a545a5b686f7b7f8a8d93", "343e414f54696f7b808a8d93",
            "3439414f50515369707b818b8e93", "33394169707b818b8e93", "3237416a6f7b818b8e93",
            "3236424b4d6b717c818b8e93", "313644494f6b707c818a8e93", "31354448536b707e818a8e93",
            "31354448536b7180828a8e92", "30344448556a718182898d92", "303544485663646a71898d92",
            "2f39444957636569718082898d91", "2f3a44495768718082898d91", "2e3a44495761656970898d91",
            "2d3b4449585f656971737480828a8c91", "2d3c444a585c646971727480838a8c90",
            "2c4b585c6468747a7c7e828a8c8f", "2b4c595c6368747e828a8c8e", "2a4b585d6267747f808f",
            "2937384c585d60667390", "282d313a3d4f585d5f657390", "272d31394051565d6064718b8c8f",
            "272d31364153555d5f63718f9596", "262c3236424a4b5e5f6370737498",
            "262b313643494c626f737498", "252a3136454a4f616f73749c", "25293136444a516070737490969c",
            "242b3036444a53607073748f979d", "242c2f36454a535f6f737491979d", "2336454a535e7091989d",
            "2336454a545d7191989d", "2237454a565c7192979d", "222c2d38444b575c737a7c929799",
            "212c2d39434c565b737a7d99", "212c2d3a424d555b737a7e98", "2141424d555a737a7e97",
            "214d535a737a8196", "214e5259737b818f9091", "213b3c4d5158748f", "212c2d3c3d577475768e",
            "202b2c3a4255758e", "202b2c3a4554778c", "212b2c32383947507983848a", "2132484d7c838488",
            "222b2c327f828485", "232b2c32", "232b2c33", "2235", "2236", "2237", "2237", "2137",
            "2127293a", "2126283b", "2127283d", "213e", "2127282c2e3f4245", "212c2d45", "21282945",
            "20282945", "1f292a464748", "1f2a2b4a", "1e4c", "1d2c2d44454d", "1e2c2f4e",
            "1e2d303b3d4f", "1e2e304f", "1f30314f", "1f31363e404f", "2032373d3f4f", "2234383b3d4e",
            "23282b363c4d", "2c34354b", "2d4b", "2f4a", "3149", "3342", "343e", "", "", "", "", "",
            "", "", "",
        },
    },
    [543] = {
        { -- Lower ramparts
            "", "", "", "3f41", "3f43", "3e44", "3d45", "3b47", "3b414248", "3a41444a",
            "3a3c3d41444c", "394e", "384f", "3851", "3753", "3755", "3657", "36545559", "345a",
            "345a", "335a", "325a", "3259", "3143445a", "3041465a", "3040485a", "2f3f495a",
            "2e3f4a5a", "2d3e4a5a", "2c3e4b5a", "2d2e2f394b5a", "2e374b5a", "2f373c3d4b5a",
            "3038393f4b5a", "31414a5a", "31424a5a", "3442485a", "34393c42465a",
            "131b1d2333373d42455a", "1114161b1c262d373d43455a", "1015162729373e434559",
            "0e0f11373d434559", "0c1011383d434558", "0b424558", "0a3034424457", "0a3034414457",
            "0931363e4356", "0931373e4355", "09182032383d4254", "091620344053", "0714202526363e52",
            "071120232551", "061021232650", "060e26373a4f", "060e27373a4e", "050d2837394b4c4d",
            "050d294c", "050c2a4a", "06092b4a", "06092d4a", "06092e464749", "060a3047", "070a3245",
            "070a3343", "070a3941", "070b", "080b", "080b", "080c", "080c", "090c0e0f", "0910",
            "0911", "0912", "0914", "0915", "0915", "0a14", "0a13", "0a15", "0b16", "0d17", "0d19",
            "0e121319", "10111519", "1619", "", "", "", "",
        },
        { -- Upper ramparts
            "", "", "", "", "", "3d46", "3b4c", "394d", "374e", "364f", "3550", "3451", "3352",
            "3252", "3053", "2f53", "2f323354", "2f54", "2f54", "2f54", "2f55", "2f55", "2f55",
            "2f55", "2f55", "2f54", "2f54", "3054", "3054", "3153", "3253", "3252", "3352", "3451",
            "3550", "3750", "3850", "3950", "3a50", "3b50", "3c51", "3e3f4852", "4952", "4a52",
            "4a52", "4b52", "4c52", "4e52", "4e53", "4e54", "4f54", "4f54", "5055", "5156", "5156",
            "5256", "5257", "5258", "5358", "5358", "5458", "5459", "5559", "555a", "565b", "565b",
            "575c", "585d", "595d", "595d67696a6b", "595e5f60626c", "5a6c", "5b6f", "5a6f", "5a6e",
            "596d", "596d", "5a6e", "5a6e", "5971", "58595a73", "5873", "586f", "586f", "576f",
            "5872", "5772", "556d6f70", "546c7071", "52595a6b", "51595a6c", "4f595b6163666a6d",
            "4e595b6165666a6c6d6e", "4c56585c5d6165666b6c", "4b55", "4b55", "4953", "4952", "4850",
            "464f", "464e", "444d", "434c", "424b", "3d4a", "3749", "3448", "3347", "3246", "3146",
            "2f47", "2f47", "2e47", "2e48", "2d46", "2d47", "2c47", "2c47", "2c47", "2c48", "2d48",
            "2d48", "2e48", "2e48", "2f48", "2f47", "3047", "3046", "3146", "32434446", "3345",
            "3543", "3641", "393b", "", "", "", "", "", "",
        },
    },
    [532] = {
        { -- Stables and Servants' Quarters
            "", "", "", "", "", "131b", "13223e3f", "13243c46", "13171a243c4d4e4f", "131622233d55",
            "13163c5b", "13163c5e", "12163c58595f", "12163c5f", "12163c5f", "12163c5f", "12163c5e",
            "12163c5e", "12152c2e32333d5e", "12152a373f44465e", "11172a3031383a434d5e",
            "11242a47555d", "11272a48494d5a5c", "18383952", "2053", "2953", "2953", "2953", "2953",
            "29474853", "2a53", "2a373853", "2f3234363953", "2f323e454852", "2a2b2f323e414d51",
            "283334363e41", "2838393c3e41", "2842", "2841", "2841", "2841", "2841", "2741", "2742",
            "2745", "2745", "2846", "2845", "3545", "3544", "353d", "353d", "333f", "3240", "3140",
            "3240", "313f", "303f", "303f", "303f", "303f", "303a3c3e", "303a3c3e", "30393b3e",
            "31393a42", "30383a43", "30393a43", "30393a49", "32383a4a", "2f363b4a", "2c393b4a",
            "2b3a3c4a", "293b3d4a", "293d3e4b", "2a4b", "2b3e3f4a", "2c44", "2527282b2d404143",
            "242b2d414244", "1d2124414244", "1b44", "1b2f313e4044", "1a2e313e4044", "192e3145",
            "18252631373b3c46", "183238393c46", "17323b47", "17323c47", "172122292a343d48",
            "162a2b363e40", "16202136", "1636", "1636", "161d1e36", "1636", "1735", "17242535",
            "172526282935", "17252634", "1833", "1833", "1933", "19252632", "1b31", "1c30", "1d2e",
            "1e2d", "2124252b", "", "", "", "", "", "",
        },
        { -- Banquet Hall
            "", "", "272e", "0f16262e", "0c0d0e1e262e", "0c22262e", "0c22262e", "0c25262e", "0c2e",
            "0c2e", "0c2e", "0e24252e", "0e2e", "060c0d21232e", "0621252e", "0521252e", "0523252e",
            "0523252e", "06232528292d", "0723252e", "0e23272e", "0d22272e", "0b20272e", "0a1f272e",
            "0a20272e", "0a22272e", "0a22272e", "0a22282c2d2e", "0b22282e", "0d22282e", "1121282e",
            "16191a1f282e", "1a1c282e", "1a1c", "1a1c", "18222628", "1824262a2d2e", "182a2d2e",
            "182e", "182e", "192e", "182e", "18212225262e", "182e", "182e", "1a2e",
        },
        { -- Guest Chambers and Opera
            "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
            "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
            "6569", "646a", "575b626a", "5760626b", "5761626b7071", "5761626b6f75", "566b6f76",
            "2127566b6f76", "0711121320262930576b6f76", "071f2026293033355760616a6e75868a",
            "0726273032375b5f616a6d75858b", "0739606a6e75858c", "063b606a6d75858d",
            "0726273b60696d758283848d", "0c26273a606a6d74818c", "0b202224293b3d3e61696c74818c",
            "0b262a2f3140636566686d74808a", "0a1012252b303240585e63656e737f8b",
            "091819252d2f323f40414c54585c5d666d70808b", "0925313639424c56586f808a",
            "0925303739434c70808a", "092530434d6f70727e808189", "081011252f4457727e88",
            "08252f4457757e88", "08252f4257767c84", "09242f3b3d425a5c62787c84",
            "091011242f3b3d454c4d5a5c677a7e83", "081011242f454c575a5c687b7e83",
            "08242f4a4b5d5e5f6062697f8081", "0824366a6b6e6f7f", "0824346a7180858f",
            "0b0e0f24336a73808490", "090f1024336a75808392", "09131723343a3c6a7793",
            "091e2223353a3c45484a4b6a797a7b94", "090f121d364142444b6a7a7e7f95",
            "0c0e191c39404b647c7d7e86878b8d97", "191c38484b667d86888c8d97", "191c37677d97",
            "191c37687d909297", "191c262c2e4041687d909298", "191d242c2e40426e7c828498",
            "1a3c3d3f42777c98", "1b3d425557787c98", "1c222337393c44555e777c98",
            "25373a3b4b5566777c919298", "252c2e386f7071777d8384909298", "252c2e3672777d828498",
            "272c2e3172777d98", "72777d97", "72777e87898d8e96", "71777e878995", "71767f94",
            "72768194", "71768293", "71768392", "71768491", "7176868a", "6267686b7176", "6276",
            "6176", "6176", "6075", "5e646d75", "5a64", "5b64", "5b64", "5b64", "5b64", "5c64",
            "5c5d5f63", "5f63", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
            "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "", "",
            "", "", "", "", "",
        },
        { -- Master's Terrace
            "080a2a38", "080a2b2d3038", "080b2b2c3036", "080b2e36", "0708090c2d38", "07090a0c2d38",
            "070d2d38", "070a0b0d2e38", "050e2f38", "050d2f36", "05090a103036", "0511", "050a0c11",
            "04090c11", "0411", "0410", "0410", "0510", "06102526", "0b102227", "0b131b2e",
            "0b141930", "0b151830", "07080d30", "07090e32", "070a0f33", "070b0e0f10292c33",
            "070d0e0f111415272a31", "070f12272a32", "070f1232", "07111233", "07111233", "06101132",
            "050f10181a1c1d31", "040e0f181a1c1d292a31", "050a0b1618191a1c1d2728292a31",
            "060a0b151c272b31", "060a0b111215192426272d30", "07090b1318232629", "0a141523262a",
            "09131423282a", "080d0e0f1423292a", "07101525", "070f1623", "06131723", "0625", "0627",
            "07131428", "071213191b28", "0711121a1d29", "0710111a1d2a", "071a1d26272a", "071b1d26",
            "071a1d22", "07191d21", "07181e20",
        },
        { -- Menagerie
            "0a1a2023", "0b1b1f23", "0b1c1e22", "091c1d20", "07202627", "060a0c212527",
            "06090d222327", "06070e26", "06080d25", "06090c23", "07090b111222", "08101222",
            "090b12232628", "1029", "0e121329", "0e11142a", "0e10152b", "0e0f152c", "0e0f1517182b",
            "0e101316192a", "0f1112161a26282a", "10151a26282a", "1928", "1828", "090a1929",
            "090b16171a20222b", "020c15181b20222c", "020d14191b22242d", "030b0c0d131a1c1f2022242e",
            "050c0d0e111b1d1e252e", "060d0e0f101c232e", "0710111d222e", "081d212d", "051e202c",
            "041d1f2a", "00030427", "0026", "0025", "001a1b23", "0022", "00212324", "0024",
            "001c1e25", "0026", "0027", "0027", "0028", "0029", "002a", "002b", "002c", "002c",
            "002d", "002e", "002f", "002e", "002d", "002c", "002a", "002a",
        },
        { -- The Repository
            "1d25272d", "1c24262e", "1b2327313233", "1a212634", "18202635", "171f2735", "161e2835",
            "141c2835", "131b2834", "121a2834", "11182734", "0f172533", "0e162432", "0b15232a2b30",
            "0a132229", "0a122128", "0a111f27", "0a101e26", "0b11121316171d25", "0c1416181c23",
            "0d191a22", "0e21", "0d20", "0d1e", "0e1e", "0d1f", "0c20", "0c20", "0d1f", "0f1e",
            "0f1e", "101f", "1120", "111f", "121e", "1320", "15181921", "15171b22", "1c22", "1d23",
            "1d24", "1e25", "2026", "2026", "2127", "222728293233", "22292d2e2f38", "23292a39",
            "243a", "233d", "2325263d", "2224253c", "213d", "2123243d", "2122233d", "243d", "223d",
            "223d", "223d", "223d", "233d",
        },
        { -- Guardian's Library
            "", "1c20", "191a1c21", "171a1b202324", "16222325", "1626", "1727", "1626", "1425",
            "1425", "1428", "1328", "1628", "1627", "16252627", "1424", "1424", "1325", "10181a24",
            "0f161a1f2123", "0e141a1f", "0c14", "0b13", "0a11", "0911", "02040710", "0105070e",
            "000d", "000c", "000a", "0008", "0009", "0009", "000a", "0009", "00081d1f", "000a1c20",
            "000a1a20", "0004060c19202427", "0003060c18212328", "0001070d1729",
        },
        { -- Celestial Watch
            "", "", "15171d21", "1322", "1323", "1225", "1026", "0f29", "0d29", "0c2a", "0c29",
            "0c2a2e30", "0c2a2d31", "0c32", "0b32", "0b33", "0b34", "0a35", "0936", "0936", "0937",
            "0a38", "0b39", "0b3a", "0b3a", "0c3a", "0c3a", "0d39", "0c3a", "0d3a", "0e3a", "103a",
            "113a", "123a", "123a", "1011123a", "0e39", "0f38", "1036", "1035", "1134", "1233",
            "1331", "1431", "1431", "1632", "162c2f32", "1728292b3033", "182a3134", "18293235",
            "19273336", "1a263336", "1b253437393a", "1c23353a", "1c1f2022363a", "1d21353a",
            "1e20343a", "343a",
        },
        { -- Gamesman's Hall
            "2728", "232b2f33", "2235", "2137", "1f37", "1e39", "1d262839", "16181a1d1e252839",
            "1524283a", "1522293a", "151f293a", "1520293a", "1420293a", "1320293a", "1421293a",
            "14222326283a3c3e", "162a2c3a3b3e", "16292c393c3e", "17292a3a3b3e", "183e", "173e",
            "1526282e313e", "142d363e", "132c353e", "12292b2d343e", "102e333e", "102f333e",
            "0e30343e", "0d30343e", "0e2f353e", "0e2e373e", "0f2f383e", "0e30393b3c3e", "0d303b3e",
            "0e2f", "0e2d", "0f2d", "1012142b", "112a", "1029", "0e151728", "0d26", "0925",
            "08131524", "06111623", "0610161a1b21", "060f171a1b20", "06121c1f", "0314", "0214",
            "01080915", "00070a16", "00080917", "0018", "0019", "000b0e19", "000b0e19", "000a0f19",
            "00090e18", "00070e121418", "020410121518", "0001",
        },
        { -- Netherspace
            "1b22", "1723", "1624", "1425", "1325", "1125", "0f26", "0d26", "0c27", "0c27", "0b28",
            "0a28", "0a28", "0929", "0829", "0829", "0929", "0929", "0929", "0a29", "0a29", "0a29",
            "0a29", "0b29", "0b29", "0d29", "0e29", "0f29", "1029", "1128", "1227", "1325", "1322",
            "1420", "141e", "131d", "121a", "0f18", "0c16", "0c13", "0b10", "0b0e", "0b0e", "0b0e",
            "0b0e", "0b0f", "0a11", "0913", "0813",
        },
    },
}

for id, grids in pairs(AzerothRouteIndoorTerrain or {}) do terrain[id] = grids end

function floors.Supported(id)
    return terrain[id] ~= nil
end

-- Fit wide maps to the space between the header and footer without
-- stretching the floor or cropping any walkable rows.
function floors.VerticalBounds(id, fi)
    local rows = terrain[id][fi]
    local first, last = 1, #rows
    while rows[first] == "" do first = first + 1 end
    while rows[last] == "" do last = last - 1 end
    return math.max(0, (first - 1) / #rows - .045), math.min(1, last / #rows + .045)
end

local function contains(row, x, margin)
    if not row then return false end
    for i = 1, #row, 4 do
        if x + margin < tonumber(row:sub(i, i+1), 16) then return false end
        if x - margin < tonumber(row:sub(i+2, i+3), 16) then return true end
    end
    return false
end

local function footprint(id, fi, west, north, margin)
    local rows = terrain[id] and terrain[id][fi]
    if not rows or not west or not north then return false end
    local plan = AzerothRouteInteriors[id].floors[fi]
    local scale = #rows / plan.size
    local x = math.floor((plan.west - west) * scale)
    local y = math.floor((plan.north - north) * scale) + 1
    if x < 0 or x >= #rows or y < 1 or y > #rows then return false end
    return contains(rows[y], x, margin)
       or (margin > 0 and (contains(rows[y-1], x, margin) or contains(rows[y+1], x, margin)))
end

function floors.Walkable(id, fi, west, north)
    return footprint(id, fi, west, north, 1)
end

local function roomFloor(label)
    if label and label ~= "" then
        return rooms[label:lower():gsub("^the ", ""):gsub("%s+$", "")]
    end
end

-- Floors are named in encounter order. A staircase can skip a number,
-- while consecutive entries can be completely separate wings.
local transitions = {}
local function neighbors(id, fi)
    if not transitions[id] then
        local graph = AzerothRouteIndoorPaths and AzerothRouteIndoorPaths[id]
        if not graph then return end
        local links = {}
        for i = 1, #terrain[id] do links[i] = {} end
        local function add(list)
            if not list then return end
            for i = 1, #list, 2 do
                local a, b = graph.nodes[3*list[i]-2], graph.nodes[3*list[i+1]-2]
                if a ~= b then links[a][b], links[b][a] = true, true end
            end
        end
        add(graph.links)
        add(graph.transfers)
        add(graph.gaps)
        transitions[id] = links
    end
    return transitions[id][fi]
end

-- Two entrances can belong to the same interior (e.g. Stratholme).
-- Browsing such a wing should retain the player's measured location.
function floors.Connected(id, a, b)
    local seen = {}
    local function reaches(fi)
        if fi == b then return true end
        seen[fi] = true
        for other in pairs(neighbors(id, fi) or {}) do
            if not seen[other] and reaches(other) then return true end
        end
        return false
    end
    return reaches(a)
end

function floors.Resolve(id, west, north, previous, subzone, minimapZone)
    local grids = terrain[id]
    if not grids then return end
    if #grids == 1 then return 1 end
    if not grids[previous] then previous = nil end
    if id == 532 then
        local hint = roomFloor(subzone) or roomFloor(minimapZone)
        -- A label can lag the player's movement or refer to a connecting
        -- hallway. Check it against the room's footprint before switching.
        if hint and floors.Walkable(id, hint, west, north) then return hint end
    end
    -- One cell of hysteresis prevents a wobble between floors on stairs.
    if previous and floors.Walkable(id, previous, west, north) then return previous end

    local connected = previous and neighbors(id, previous)
    local best, score
    for fi = 1, #grids do
        -- Without a room cue, a bridge high above the player can look like
        -- the only valid floor in a small gap in the current plan. Stay on
        -- nearby levels until there is evidence for a larger transition.
        if (not previous or (connected and connected[fi]) or (not connected and math.abs(fi - previous) <= 1))
           and footprint(id, fi, west, north, 0) then
            -- Only used to break ties on initial alignment or when two
            -- adjacent landings project to the same point.
            local f = AzerothRouteInteriors[id].floors[fi]
            for _, boss in ipairs(f.bosses) do
                local dx = f.west - f.size * boss[3] - west
                local dy = f.north - f.size * boss[4] - north
                local distance = dx * dx + dy * dy
                if not score or distance < score then best, score = fi, distance end
            end
        end
    end
    return best or previous or 1
end
