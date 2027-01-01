"""Wrath raids. World XYZ (north, west, elevation), no projection here.

Entrance targets from areatrigger_teleport. Static creature and object
positions from AzerothCore world tables. Script references below refer to
src/server/scripts/Northrend in the same revision pinned in build-loot.py.
Boss keys and shared kill members come from tools/addon/wrath_loot.py.
"""

ENTRIES = {
    533: (3005.68, -3447.77, 293.93),  # 5191, one of four portals into same hub
    615: (3228.58, 385.86, 65.549),
    616: (728.055, 1329.03, 275.0),
    624: (-505.96, -103.353, 157.0),
    603: (-914.041, -148.98, 463.137),
    649: (563.61, 80.6815, 395.2),
    631: (76.8638, 2211.37, 30.0),
    724: (3274.0, 533.531, 87.665),
}

FLOORS = {
    533: [
        ("The Arachnid Quarter", [
            (15956, (3308.59, -3476.29, 287.161)),
            (15953, (3353.25, -3620.10, 261.08)),
            (15952, (3511.38, -3921.58, 299.513)),
        ]),
        ("The Plague Quarter", [
            (15954, (2671.65, -3489.11, 261.375)),
            (15936, (2793.86, -3707.38, 276.627)),
            (16011, (2909.00, -3997.41, 274.188)),
        ]),
        ("The Military Quarter", [
            (16061, (2758.93, -3107.12, 267.685)),
            # Gothik's SPELL_TELEPORT_LIVE 28026 on the reachable side, not the balcony.
            (16060, (2705.95, -3412.45, 267.688)),
            (30549, (2524.32, -2951.28, 245.633)),
        ]),
        ("The Construct Quarter", [
            (16028, (3256.36, -3230.33, 294.063)),
            (15931, (3227.58, -3378.30, 311.326)),
            (15932, (3283.09, -3156.96, 297.788)),
            (15928, (3513.84, -2926.55, 302.914)),
        ]),
        ("Frostwyrm Lair", [
            (15989, (3522.39, -5236.78, 137.709)),
            (15990, (3749.68, -5114.06, 142.115)),
        ]),
    ],
    615: [("The Obsidian Sanctum", [
        (30449, (3145.68, 520.71, 89.70)),
        (30452, (3239.07, 657.235, 86.8775)),
        (30451, (3363.06, 525.28, 98.362)),
        (28860, (3246.57, 551.263, 58.6164)),
    ])],
    616: [("The Eye of Eternity", [
        # Start at the Focusing Iris (GO 193958 or 193960). Malygos initially flies.
        (28859, (754.255, 1301.72, 266.17)),
    ])],
    624: [("Vault of Archavon", [
        # Clear the two side chambers, then the second eastern wing and far hall.
        (35013, (-218.521, 104.391, 91.8297)),
        (33993, (-218.726, -288.57, 91.5494)),
        (38433, (-43.3316, -288.708, 91.2511)),
        (31125, (138.885, -101.531, 91.401)),
    ])],
    603: [
        ("The Siege of Ulduar", [
            (33113, (322.39, -14.5, 409.8)),  # boss_flame_leviathan.cpp homePos
            (33118, (586.542, 378.798, 360.923)),
            (33186, (585.667, -104.448, 391.60)),  # Expedition Commander 33210
            (33293, (886.275, -12.0545, 409.602)),
        ]),
        ("The Antechamber of Ulduar", [
            (32857, (1581.53, 119.047, 427.318)),  # mean of the three council members
            (32871, (1632.668, -302.7656, 417.3211)),  # ulduar.h AlgalonLandPos
            (32930, (1787.0, -24.4, 449.0)),
        ]),
        ("The Keepers of Ulduar", [
            (33515, (1956.20, 49.3155, 411.358)),
            (32845, (2000.85, -204.335, 432.758)),
            (32865, (2134.68, -263.13, 419.44)),  # boss_thorim.cpp Middle, arena floor
            (32906, (2338.46, -52.3255, 425.552)),
        ]),
        ("The Spark of Imagination", [
            (33350, (2742.53, 2560.99, 364.397)),
        ]),
        ("The Prison of Yogg-Saron", [
            (33271, (1852.78, 81.3856, 342.461)),
            (33288, (1980.28, -25.5868, 329.397)),  # Sara 33134 summons him at her position
        ]),
    ],
    649: [
        # trial_of_the_crusader.h Locs and FactionChampionLoc. All four waves
        # use the same arena. Mark separate event anchors to avoid overlaps.
        ("The Argent Coliseum", [
            (34797, (563.93, 178.37, 394.49)),  # Gormok and Icehowl at LOC_GATE_FRONT
            (34780, (563.673, 139.571, 393.837)),  # LOC_CENTER
            (34781, (531.399, 125.63, 394.55)),  # one faction's landing point
            (34497, (585.5, 170.0, 395.14)),  # Fjola, LOC_VALKYR_DEST_2_RIGHT
        ]),
        ("The Icy Depths", [
            (34564, (785.90, 133.42, 142.612)),  # LOC_ANUB
        ]),
    ],
    631: [
        ("The Lower Citadel", [
            (36612, (-401.37, 2211.14, 42.0772)),
            (36855, (-634.691, 2211.39, 51.9808)),
        ]),
        ("Rampart of Skulls", [
            (37215, (-566.76, 2211.47, 200.05)),  # shared junction before faction docks
        ]),
        ("Deathbringer's Rise", [
            (37813, (-461.512, 2211.11, 541.197)),
        ]),
        ("The Upper Spire", [
            (36626, (4267.92, 3137.26, 360.593)),
            (36627, (4445.87, 3137.31, 360.593)),
            (36678, (4356.19, 3262.90, 389.482)),
            (37970, (4680.29, 2769.24, 364.17)),
        ]),
        ("The Royal Quarters", [
            (37955, (4624.88, 2768.31, 402.192)),
        ]),
        ("The Frostwing Halls", [
            (37126, (4356.71, 2484.33, 358.50)),  # walkway under airborne Sister Svalna
            (36789, (4203.65, 2483.89, 364.961)),
        ]),
        ("Sindragosa's Lair", [
            (36853, (4419.19, 2484.57, 203.3848)),  # boss_sindragosa.cpp SindragosaLandPos
        ]),
        ("The Frozen Throne", [
            (36597, (503.6282, -2124.655, 840.8569)),  # boss_the_lich_king.cpp CenterPosition
        ]),
    ],
    724: [("The Ruby Sanctum", [
        (39751, (3153.06, 389.486, 86.2596)),
        (39747, (3151.39, 636.852, 78.7396)),
        (39746, (3049.70, 528.125, 89.5219)),
        (39863, (3156.00, 533.811, 72.9882)),
    ])],
}

OPTIONAL = {30449, 30451, 30452, 33118, 33186, 32857, 32871, 33515}

HINTS = {
    15954: "Use the portal behind Maexxna to return to the central hall.",
    16061: "Take the portal behind Loatheb back to the central hall.",
    16060: "Split the raid between the living and dead sides before the gate closes.",
    16028: "Take the Horsemen's portal back to the central hall.",
    15932: "Climb the ramp beyond Grobbulus and follow the pipe down into Gluth's room.",
    15928: "Defeat Stalagg and Feugen together, then jump across to Thaddius.",
    15989: "Clear all four quarters, then use the raised portal in the central hall.",
    15990: "Pass through the waterfall behind Sapphiron. Gather in the center to begin.",
    28860: "Pull Sartharion with drakes still alive for their harder encounter rewards.",
    28859: "Use the Focusing Iris in the center of the platform to call Malygos.",
    33113: "Speak to Brann, board the siege vehicles and destroy both colossi at the gate.",
    33186: "Speak to the Expedition Commander beside the harpoons to begin.",
    32857: "Use the Scrapyard teleporter to reach the Antechamber, then take the west hall.",
    32871: "Open the Celestial Planetarium with the key at the console in the east hall.",
    32930: "After XT-002, take the Scrapyard teleporter to the Antechamber and head north.",
    33515: "Cross Kologarn's fallen body to reach the Observation Ring.",
    32845: "Cross Kologarn's bridge and follow the east side of the Observation Ring.",
    32865: "Clear the arena. Use the lever to send a group through the tunnel to Thorim.",
    33350: "Take the tram west of the Conservatory. Use the control aboard the tram.",
    33271: "Return to the Observation Ring. Clear all four Keepers to open the gate down to Vezax.",
    33288: "Enter the chamber beyond Vezax. Approach Sara in the center to begin.",
    34797: "Talk to Barrett Ramsey by the entrance to start the three waves of beasts.",
    34780: "Speak to Barrett Ramsey again and wait for the summoning at the center.",
    34781: "Talk to Barrett Ramsey to start. The opposing team jumps down from the stands.",
    34497: "Talk to Barrett Ramsey, then wait for the twins to enter the arena.",
    34564: "After the twins, speak to Barrett Ramsey and let the floor collapse. Swim north.",
    37215: "Ride the lift behind Deathwhisper. Alliance takes the west dock, Horde the east. Talk to your captain.",
    37813: "Win the Gunship Battle, then disembark at Deathbringer's Rise.",
    36626: "Use the portal behind Saurfang to enter the Upper Spire. Take the west wing.",
    36678: "After Festergut and Rotface, open both valves to unlock the central airlock.",
    37970: "Return to the Upper Spire and enter the Crimson Hall to the north.",
    37955: "Climb either side stairway beyond the Blood Prince Council.",
    37126: "Enter the east wing of the Upper Spire and escort the captains through the gauntlet.",
    36789: "Heal Valithria to full health to open the passage behind her.",
    36853: "Ride the lift down, cross the whelp room and defeat Rimefang and Spinestalker.",
    36597: "Clear the three wings, then use the central spire pad. Speak to Tirion on the throne platform.",
    39746: "Defeat Baltharus and Saviana to lower the flame wall.",
    39863: "Clear all three lieutenants, then return to the central clearing.",
}

# Deathless encounters and faction-dependent spawns use scripted signals.
# Avoid treating a single Faction Champion or a Mimiron part as a full kill.
EXTRA = {}

NOTES = {
    533: {
        "client_levels": (2, 4, 3, 1, 6),  # level 5 is a whole-instance overview
        "wing_portals": {
            15952: (3465.16, -3940.45, 308.788),  # GO 181575
            16011: (2909, -4025.02, 273.475),  # GO 181577
            30549: (2493.02, -2921.78, 241.193),  # GO 181578
            15928: (3539.02, -2936.82, 302.476),  # GO 181576
        },
        "hub": (3005.51, -3434.64, 304.195),  # spell 28444
        "sapphiron": ((3006.09, -3434.17, 306.2), (3498.30, -5349.49, 144.968)),
        "orb_return": ((3495.97, -5357.84, 144.964), (3038.98, -3434.47, 298.22)),
        "portal_ramps": ((3020.08, -3448.65, 300.972), (2991.58, -3448.51, 300.972),
                         (2991.71, -3420.18, 300.972), (3019.93, -3420.31, 300.972)),
    },
    615: {"client_levels": (0,)},
    616: {
        "client_levels": (1,),
        "exit_portal": (724.684, 1332.92, 267.234),  # GO 193908
        "platform": (754.346, 1300.87, 256.249),  # GO 193070 origin, surface near 266
    },
    624: {"client_levels": (1,)},
    603: {
        "client_levels": (0, 1, 2, 4, 3),  # level 5 represents visions
        "scrapyard_antechamber": ((926.292, -11.463, 418.99), (1498.09, -24.246, 421.36)),
        "kologarn_bridge": ((1787, -24.4, 449), (1830, -24.4, 449)),
        "tram_call_buttons": ((2277.42, 298.693, 419.246), (2338.32, 2565.08, 419.246)),
        "tram_start": (2307.0, 284.632, 424.288),
        "keepers_gate": (1903.96, 252.687, 418.044),
        "planetarium_console": (1646.18, -174.688, 427.254),
        "teleporters": {  # spell_target_position, GO 194569
            "Expedition Base Camp": (-706.122, -92.602, 430.27),
            "Formation Grounds": (131.248, -35.38, 410.2),
            "Colossal Forge": (553.233, -12.324, 410.07),
            "Scrapyard": (926.292, -11.463, 418.99),
            "Antechamber of Ulduar": (1498.09, -24.246, 421.36),
            "Shattered Walkway": (1859.72, -24.884, 449.21),
            "Conservatory of Life": (2086.28, -23.963, 421.71),
            "Halls of Invention": (2518.22, 2569.11, 412.69),
            "Prison of Yogg-Saron": (1854.80, -11.46, 334.57),
        },
        "victory_spells": {32845: 64899, 32865: 64985, 32906: 65074, 32871: 65184, 33350: 62940},
        # Spell 62940 is shared. Only use it with Mimiron as caster.
    },
    649: {
        "client_levels": (1, 2),
        "barrett": (559.172, 90.5816, 395.273),
        "floor_collapse": ((563.673, 139.571, 393.837), (563.673, 139.571, 137.3)),
        "champions_credit": (34996, 68184),  # Tirion, not the controller
        "arena_gates": ((563.495, 78.197, 395.23), (502.359, 139.327, 395.23),
                        (624.688, 139.327, 395.23), (563.547, 198.741, 395.157)),
        "web_door": (661.598, 144.728, 141.923),
    },
    631: {
        "client_levels": (1, 2, 3, 5, 6, 5, 4, 7),  # level 8 is Frostmourne
        "lady_lift": ((-644.396, 2211.56, 51.8975), (-644.396, 2211.56, 199.91)),
        "dock_alliance": (-437.078, 2390.10, 191.233),  # spell 70446
        "dock_horde": (-437.447, 2032.51, 191.234),  # spell 71284
        "gunship_victory": (-548.983, 2211.24, 539.29),  # spell 72340
        "spire_portal": ((-465.35, 2212.13, 545), (4126.35, 2769.23, 350.963)),
        "frostwing_lift": ((4051.85, 2484.49, 365.0), (4051.85, 2484.49, 210.709)),
        "frostwing_shortcut": ((4356.58, 2366.63, 220.139), (4356.58, 2366.63, 358.0)),
        "frozen_throne": ((4356.93, 2769.41, 355.955), (529.302, -2124.49, 840.857)),
        "teleporters": {
            "Light's Hammer": (-17.0711, 2211.47, 30.0546),
            "Oratory of the Damned": (-503.593, 2211.47, 62.7621),
            "Rampart of Skulls": (-615.146, 2211.47, 199.909),
            "Deathbringer's Rise": (-549.073, 2211.29, 539.223),
            "Upper Spire": (4199.48, 2769.32, 351.372),
            "Sindragosa's Lair": (4356.58, 2565.75, 220.402),
        },
        "victory_spells": {37215: (72340, 72959), 36789: (72706, 71189)},
        "gunship_casters": (37215, 37540),  # friendly ship casts on enemy defeat
        "throne": (428.597, -2123.88, 864.959),
    },
    724: {"client_levels": (0,)},
}
