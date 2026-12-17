# Art

- `icon.svg`: source of the addon icon (an old wise master with the target medallion). Original art.
- `icon-256.png`: preview render.
- `icon-400.png`, `icon-1024.png`: CurseForge project avatar (square PNG, rendered straight from the SVG):
  `rsvg-convert -w 400 -h 400 icon.svg -o icon-400.png` (same Docker line as below).
- Build the game file (`PartyTargetMaster/Media/icon.tga`, 64x64, 32-bit, uncompressed):

```bash
docker run --rm -v "$PWD/art":/w -w /w alpine:latest sh -c \
  "apk add --no-cache -q rsvg-convert imagemagick && rsvg-convert -w 256 -h 256 icon.svg -o icon-256.png \
   && magick icon-256.png -resize 64x64 -compress None icon.tga"
mv art/icon.tga PartyTargetMaster/Media/icon.tga
```

Minimap version (round, no frame, transparent corners) `PartyTargetMaster/Media/icon-round.tga`:

```bash
docker run --rm -v "$PWD/art":/w -w /w alpine:latest sh -c "apk add --no-cache -q imagemagick && \
  magick icon-256.png -crop 212x212+22+18 +repage -resize 64x64 \( -size 64x64 xc:none -fill white \
  -draw 'circle 31.5,31.5 31.5,0.5' \) -compose CopyOpacity -composite -compress None icon-round.tga"
mv art/icon-round.tga PartyTargetMaster/Media/icon-round.tga
```
`icon-round-preview.png`: preview of that round version.

## Screenshots

`screenshots/`: in-game captures for the CurseForge page and the README.
- `target-macros-bar.png`: the five target macros (PTM 1-5) on an action bar, keys 1-5.
- `raid-frames-test.png`: the raid frames with TEST RAID on (4 groups, 4 per row): HoTs, dispel boxes, threat
  strips, out-of-range rows, a gold box on your target, the party pointer under the selected group.
- `curseforge-1.0.0.png`: the 1.0.0 release in the CurseForge app, Dec 15 2026 (README only).
- `grid2-marker.png`: GRID2 mode, the gold box around the selected group on Grid2's own (test) frames.
- `party-targeting.gif`: not made yet; the README has a spot for it (the group key, then party 1-5).
