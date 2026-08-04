# Friend Deck — Art / Sprite Spec

All Balatro art is pixel art on a transparent background (PNG). Every card cell
is the same size. You provide TWO copies of each sheet: a `1x` (base) and a `2x`
(exactly double, for Retina/HD). The game picks whichever it needs.

Cell size:
- 1x : 71 x 95 pixels per card
- 2x : 142 x 190 pixels per card

Put the finished PNGs here:
- FriendDeck/assets/1x/   (the 71x95-per-cell versions)
- FriendDeck/assets/2x/   (the 142x190-per-cell versions)

The 1x and 2x files must have the SAME filename in each folder.

--------------------------------------------------------------------
FILE 1 — friend_jokers.png   (the Joker sheet)
--------------------------------------------------------------------
A single grid, 5 columns wide. Each cell is one Joker.
1x sheet total size: 355 x 285 px   (5 cols x 3 rows)
2x sheet total size: 710 x 570 px

Grid positions are (x = column, y = row), both starting at 0.
Lay the art out in exactly this order so it matches the code:

Row 0 (y=0):
  (0,0) SS Simmons
  (1,0) Tomas
  (2,0) Oliver        <- Stage 2
  (3,0) Vintage       <- Stage 2
  (4,0) Maddox        <- Stage 2

Row 1 (y=1):
  (0,1) Group Leader  <- Stage 2
  (1,1) Paris
  (2,1) Night Out     <- Stage 2
  (3,1) Roger
  (4,1) Weed          <- Stage 2

Row 2 (y=2):
  (0,2) Uber          <- Stage 2
  (1,2) Camelia       <- Stage 2 (Legendary)
  (2,2) Zander        <- Stage 2 (Legendary)
  (3,2) Grant         <- Stage 2 (Legendary)
  (4,2) (empty / spare)

For Stage 1 you only strictly need art in cells (0,0), (1,0), (1,1), (3,1).
The other cells can be blank for now — just keep the sheet the full size so
positions don't shift when we add Stage 2.

--------------------------------------------------------------------
FILE 2 — friend_tarot.png   (the Skateboard tarot)
--------------------------------------------------------------------
Single card.
1x size: 71 x 95 px
2x size: 142 x 190 px
Position used in code: (0,0)

--------------------------------------------------------------------
FILE 3 — friend_back.png   (the Friend Deck card back)
--------------------------------------------------------------------
Single card (the deck's back design shown on the deck-select screen).
1x size: 71 x 95 px
2x size: 142 x 190 px
Position used in code: (0,0)

--------------------------------------------------------------------
Tips
--------------------------------------------------------------------
- Keep the background fully transparent, not white.
- If your art is a different cell size than 71x95, tell me the exact size and
  I'll change the `px`/`py` numbers in the code to match — you do NOT have to
  resize your art to 71x95, we can set the atlas to your dimensions.
- Aseprite, Piskel (free, in-browser), Photoshop, or GIMP all export PNG fine.
