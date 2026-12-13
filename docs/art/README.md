# Art

- `icon.svg`: source of the addon icon (an old wise master with the target medallion). Original art.
- `icon-256.png`: preview render.
- Build the game file (`PartyTargetMaster/Media/icon.tga`, 64x64, 32-bit, uncompressed):

```bash
docker run --rm -v "$PWD/docs/art":/w -w /w alpine:latest sh -c \
  "apk add --no-cache -q rsvg-convert imagemagick && rsvg-convert -w 256 -h 256 icon.svg -o icon-256.png \
   && magick icon-256.png -resize 64x64 -compress None icon.tga"
mv docs/art/icon.tga PartyTargetMaster/Media/icon.tga
```
