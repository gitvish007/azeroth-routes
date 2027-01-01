"""3.3.5a Wrath dungeon markers, in north, west, elevation order.

Entrances are areatrigger_teleport targets. Creature spawns are from creature.sql.
Scripted positions use AzerothCore 7c830e60a03ba65eb13b4cf6542f3de476f7d049.
"""
ENTRIES = {
    574: (153.789, -86.548, 12.551),
    575: (584.117, -327.974, 110.138),
    576: (145.87, -10.554, -16.636),
    578: (1055.93, 986.85, 361.07),
    595: (1431.1, 556.92, 36.69),
    599: (1153.24, 806.164, 195.937),
    600: (-517.343, -487.976, 11.01),
    601: (413.314, 795.968, 831.351),
    602: (1331.47, 259.619, 53.398),
    604: (1894.58, 652.713, 176.666),  # northern entrance from the route
    608: (1808.82, 803.93, 44.364),
    619: (333.351, -1109.94, 69.772),
    632: (4922.86, 2175.63, 638.734),
    650: (805.227, 618.038, 412.393),
    658: (435.743, 212.413, 528.709),
    668: (5239.01, 1932.64, 707.695),
}

FLOORS = {
    574: [
        ("Njorndir Preparation", [(23953, (193.12, 197.49, 40.81))]),
        ("Dragonflayer Ascent", [(24200, (110.77, -36.98, 118.86))]),
        ("Tyr's Terrace", [(23954, (242.68, -333.6, 180.56))]),
    ],
    575: [
        ("Lower Pinnacle", [(26668, (296.63, -346.07, 90.63))]),  # Svala 29281 transforms here
        ("Upper Pinnacle", [
            (26687, (320.79, -453.14, 104.81)),
            (26693, (343.02, -507.32, 104.57)),
            (26861, (392.83, -286.81, 109.28)),
        ]),
    ],
    576: [("The Nexus", [
        (26796, (424.55, 185.96, -34.94)),
        (26731, (494.73, 89.13, -16.04)),
        (26763, (637.67, -289.12, -9.13)),
        (26794, (264.96, -225.41, -9.02)),
        (26723, (301.45, -5.46, -15.48)),
    ])],
    578: [
        ("Band of Variance", [(27654, (947.79, 1045.8, 360.05))]),
        ("Band of Acceleration", [(27447, (1285.6, 1070.36, 439.51))]),
        ("Band of Transmutation", [(27655, (1177.47, 937.72, 527.4))]),
        ("Band of Alignment", [(27656, (1077.04, 1086.21, 655.5))]),
    ],
    595: [("Stratholme", [
        # culling_of_stratholme.h EventPos. The first two bosses start together
        # at (2351.45, 1197.81, 130.45). Separate the pins along the approach.
        (26529, (2324.2, 1175.4, 130.45)),
        (26530, (2374.5, 1215.8, 131.97)),
        (26532, (2451.809, 1112.901, 149.22)),
        (32273, (2329.07, 1276.98, 132.68)),
        (26533, (2298.25, 1500.56, 128.37)),
    ])],
    599: [("Halls of Stone", [
        (27977, (1008.56, 759.91, 208.71)),
        (27975, (842.63, 666.05, 190.12)),
        (28234, (880.406, 345.164, 203.706)),  # Tribunal Chest, GO 190586/193996
        (27978, (1295.21, 667.16, 189.69)),
    ])],
    600: [
        ("The Vestibules of Drak'Tharon", [
            (26630, (-266.18, -660.15, 26.51)),
            (26631, (-379.27, -737.73, 27.31)),
            (27483, (-544.87, -696.97, 30.3)),
        ]),
        ("Drak'Tharon Overlook", [(26632, (-236.83, -675.4, 131.95))]),
    ],
    601: [
        ("The Gilded Gate", [(28684, (529.56, 646.23, 777.41))]),
        ("Hadronox's Lair", [(28921, (530.42, 560.0, 733.22))]),  # boss_hadronox.cpp, final ascent
        ("The Brood Pit", [(29120, (551.02, 248.28, 223.97))]),
    ],
    602: [
        ("Unyielding Garrison", [(28586, (1262.0, -26.9, 33.5))]),
        ("Walk of the Makers", [
            (28587, (1332.38, -102.08, 56.8)),
            (28546, (1081.99, -261.81, 61.29)),
            (28923, (1186.47, 33.83, 60.81)),
        ]),
    ],
    604: [("Gundrak", [
        (29304, (1775.13, 674.98, 129.3)),
        (29307, (1672.96, 743.49, 143.34)),
        (29305, (1772.47, 809.54, 129.3)),
        (29932, (1630.0, 885.5, 88.0)),  # reachable bank beside the summon point
        (29306, (1914.75, 743.65, 136.58)),
    ])],
    608: [("The Violet Hold", [
        (29315, (1871.46, 871.04, 43.42)),
        (29316, (1893.9, 728.13, 47.75)),
        (29313, (1942.04, 749.52, 30.95)),
        (29266, (1908.42, 845.85, 38.72)),
        (29312, (1844.56, 748.71, 38.74)),
        (29314, (1934.15, 860.95, 47.3)),
        (31134, (1930.28, 804.41, 52.41)),  # violet_hold.h, CyanigosasSpawnLocation
    ])],
    619: [("The Old Kingdom", [
        (29309, (679.89, -905.47, 25.7)),
        (29308, (528.73, -846.0, 11.4)),  # floor below the suspended prince
        (29310, (372.33, -705.28, -0.62)),
        (30258, (340.17, -878.59, -74.86)),
        (29311, (519.91, -441.81, 26.44)),
    ])],
    632: [("The Forge of Souls", [
        (36497, (5297.31, 2506.46, 686.15)),
        (36502, (5661.75, 2507.39, 708.91)),
    ])],
    650: [("The Argent Coliseum", [
        # instance_trial_of_the_champion.cpp arena. Separate successive events
        # and the two possible Argent challengers around the center.
        (34705, (765.0, 610.0, 411.3)),
        (35119, (758.0, 638.0, 411.7)),
        (34928, (736.0, 638.0, 411.7)),
        (35451, (738.0, 616.0, 411.42)),
    ])],
    658: [("Pit of Saron", [
        (36494, (712.14, -215.7, 527.07)),
        (36476, (852.85, 123.53, 510.03)),
        (36658, (1023.46, 159.12, 628.2)),  # boss_scourgelord_tyrannus.cpp, dismount
    ])],
    668: [("Halls of Reflection", [
        (38112, (5284.16, 2030.69, 709.32)),
        (38113, (5335.33, 1982.38, 709.32)),
        (36954, (5552.77, 2262.57, 733.01)),
    ])],
}

HEROIC = {26796, 32273, 29932, 30258}
OPTIONAL = HEROIC | {
    27977, 27975, 27483, 29310,
}
EXTRA = {
    23954: (23980,),  # undead Ingvar
    26668: (29281,),  # Svala before her transformation
    29307: (29573,),  # Drakkari Elemental
    36476: (36477,),  # Krick
}

HINTS = {
    23953: "Kill the forge masters to put out the walls of flame.",
    24200: "Defeat both Skarvald and Dalronn. The first to fall returns as a ghost.",
    23954: "Wait for Ingvar to rise, then defeat him a second time.",
    26687: "Use the orb in the trophy room and defeat the creatures it awakens.",
    26693: "Collect harpoons from the gauntlet and use the launchers to bring Grauf down.",
    26796: "Alliance groups face Kolurg. Horde groups face Stoutbeard.",
    26723: "Defeat Telestra, Anomalus and Ormorok, then activate the three containment spheres.",
    27447: "Choose a drake after Drakos. Destroy all ten Centrifuge Constructs to lower the shield.",
    27655: "Clear Urom's summons on three platforms, then fly to the center.",
    27656: "Mount your drakes and fly to the highest ring.",
    26529: "Speak to Chromie and follow Arthas to the city. Meathook arrives with wave five.",
    26530: "Stay in the streets and clear the marked waves. Salramm arrives with wave ten.",
    26532: "Follow Arthas upstairs in the Town Hall and clear the time rifts.",
    32273: "Reach the end of the burning street and defeat the Corruptor before the timer expires.",
    26533: "Speak to Arthas at the last gate to begin the final fight.",
    28234: "Escort Brann Bronzebeard to the tribunal and protect him until the chest appears.",
    27978: "Finish the tribunal, then speak to Brann at the sealed door.",
    26631: "Kill the Crystal Handlers to lower Novos's shield.",
    28921: "Clear the crusher packs and wait for Hadronox to climb the ramp.",
    29120: "Drop through the opening beyond Hadronox into the water below.",
    28586: "Look for the general patrolling the platforms with two lieutenants.",
    29932: "After Moorabi, enter the passage behind his room and kill the Ruins Dwellers.",
    29306: "Use the altars by Slad'ran, the Colossus and Moorabi to turn the bridge.",
    31134: "Speak to Lieutenant Sinclari and defend the door through eighteen waves.",
    29308: "Activate the two devices on the raised platforms to release Taldaram.",
    29310: "Kill the initiates beneath Jedoga to bring her down.",
    34705: "Equip a lance, mount a tournament steed and talk to the announcer to begin.",
    35119: "Clear the Argent soldiers. Either Eadric or Paletress challenges the group.",
    34928: "Clear the Argent soldiers. Either Paletress or Eadric challenges the group.",
    35451: "After the Argent challenge, talk to the announcer to begin the final encounter.",
    36658: "Defeat Garfrost and Ick, then follow the path through the ice tunnel.",
    38112: "Speak to Jaina or Sylvanas. Defeat the first four waves to face Falric.",
    38113: "Defeat Falric and the next four waves to face Marwyn.",
    36954: "Follow Jaina or Sylvanas. Hold off the undead at each ice wall and board the gunship.",
}
for npc in (29315, 29316, 29313, 29266, 29312, 29314):
    HINTS[npc] = "Speak to Lieutenant Sinclari. Two random prisoners are released on waves six and twelve."

NOTES = {mid: {"client_levels": tuple(range(1, len(floors)+1))} for mid, floors in FLOORS.items()}
NOTES[601]["client_levels"] = (3, 2, 1)
NOTES[658]["client_levels"] = (0,)
NOTES[604]["south_entrance"] = (1891.84, 832.169, 176.669)
NOTES[578]["eregos_chest"] = (1015.06, 1051.09, 605.619)
NOTES[599]["brann"] = (1077.41, 474.16, 207.8)
