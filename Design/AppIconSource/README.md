# App icon source

`nihon_stamp.svg` is the editable source for the app icon.

Regenerate the opaque 1024x1024 PNG with:

```sh
rsvg-convert --width 1024 --height 1024 --background-color '#F7EFDD' \
  --output KanjiExpedition/Assets.xcassets/AppIcon.appiconset/AppIcon.png \
  Design/AppIconSource/nihon_stamp.svg
```
