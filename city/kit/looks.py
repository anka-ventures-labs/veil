"""What things are made of here. Tints are linear light and multiply the scan.

Read off photographs of Pingyao: timber fronts nearly black with age, brick
and tile grey, colour kept for temple, yamen and palace.
"""
from mesh import (ALLEY, BAMBOO, BRICK, CLOTH, COURT, EARTH, FLOOR, LACQUER, METAL, PLANKS, PLASTER, RAMMED, RED, ROCK, STONE, THATCH, TILE, TIMBER, Look)

# roofs
GREY_TILE = Look(TILE, (.86, .86, .86), 0, 0)
GREY_TILE_END = Look(TILE, (.80, .80, .80), 0, .1)
RIDGE = Look(TILE, (.78, .78, .77), 0, .05)
YELLOW_TILE = Look(PLASTER, (.95, .50, .07), .62, 0)
YELLOW_END = Look(PLASTER, (.90, .46, .06), .7, .06)
YELLOW_RIDGE = Look(PLASTER, (.88, .44, .06), .6, .04)
GREEN_TILE = Look(PLASTER, (.07, .20, .11), .55, 0)
GREEN_END = Look(PLASTER, (.07, .22, .12), .6, .06)
GREEN_RIDGE = Look(PLASTER, (.06, .17, .10), .5, .05)

# timber
RAW = Look(TIMBER, (1, .97, .92), 0, .12)
DARK = Look(TIMBER, (.46, .37, .31), 0, .16)
BLACK = Look(TIMBER, (.25, .215, .20), .10, .12)
BROWN = Look(TIMBER, (.80, .56, .40), .08, .14)
OXBLOOD = Look(TIMBER, (.44, .125, .085), .12, .10)      # painted wood: the scan's grain and wear show through
GREENBLACK = Look(TIMBER, (.21, .28, .235), .08, .10)
VERMILION = Look(TIMBER, (1., .20, .095), .18, .07)
RED_BEAM = Look(TIMBER, (.80, .17, .09), .08, .08)
BLUE = Look(PLASTER, (.045, .13, .33), .04, .10)
GREEN = Look(PLASTER, (.05, .24, .155), .04, .10)
GOLD = Look(PLASTER, (.86, .47, .10), .40, .06)
INK = Look(TIMBER, (.085, .07, .066), .35, .06)      # name boards, kept lacquered
CREAM = Look(PLASTER, (.85, .80, .66), 0, .08)
BOARDS = Look(PLANKS, (.72, .66, .60), 0, .08)
DOOR = Look(PLANKS, (.62, .52, .45), 0, .08)
FLOORBOARD = Look(FLOOR, (1, .97, .93), 0, .05)

# masonry
GREY_BRICK = Look(BRICK, (.92, .90, .87), 0, .03)
CUT_BRICK = Look(TILE, (1, .98, .95), 0, .05)
DADO = Look(BRICK, (.80, .79, .77), 0, .03)
LIME = Look(PLASTER, (.95, .92, .86), 0, .04)
GREY_LIME = Look(PLASTER, (.52, .50, .47), 0, .04)
OLD_LIME = Look(PLASTER, (.70, .65, .57), 0, .05)
MUD = Look(RAMMED, (.60, .64, .70), 0, .05)
RED_WALL = Look(RED, (.40, .40, .58), 0, .03)
GRANITE = Look(STONE, (.92, .90, .87), 0, .04)
SLAB = Look(PLASTER, (.36, .385, .42), 0, .10)          # one dressed stone, no joints
DRUM = Look(PLASTER, (.34, .36, .39), 0, .10)
MARBLE = Look(PLASTER, (.98, .97, .95), 0, .05)
PAVING = Look(COURT, (.90, .88, .85), 0, .04)
YARD = Look(ALLEY, (.95, .93, .90), 0, .04)
RUBBLE = Look(ROCK, (.8, .8, .8), 0, .08)
SOIL = Look(EARTH, (1, 1, 1), 0, .03)
STRAW = Look(THATCH, (1, .96, .88), 0, .10)

# goods and fittings
IRON = Look(METAL, (.35, .33, .32), -.2, .1)
BRASS = Look(METAL, (1, .72, .34), .45, .1)
SPLIT = Look(BAMBOO, (1, .93, .80), 0, .12)


def cloth(r, g, b, j=.06): return Look(CLOTH, (r, g, b), 0, j)
def glaze(r, g, b): return Look(PLASTER, (r, g, b), .55, .10)
