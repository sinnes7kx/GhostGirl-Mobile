# Reliquary of Echoes — Memorial Crypt

Visual follow-up after #82 and #83. Both PRs passed fresh GitHub CI and merged. The actual #83 workflow artifact (run 48672938183) was inspected: all twelve campaign overview images were available, and Reliquary of Echoes still used a repetitive material-based wall composition.

## New painting

Original generated gothic memorial crypt artwork, registered to the existing 1600 × 1550 world rectangle. The vertical shaft edges register to x=275 and x=425; decorative horizontal divisions register to y=650 and y=1300. The image was resized regionally to achieve this registration. The native gallery blocks, catch, catapult, sockets, lift, gate and secret alcove remain separate, unchanged colliders and gameplay nodes. Existing animated lanterns, live circuits and foreground stone coping are retained, with a matching violet stone tint when the painting is installed. No repeated room backdrop or checkerboard floor.

Upload the separately delivered artwork to this branch at:

    art/reliquary/memorial_crypt.webp

1600 × 1550 WebP, SHA-256 7f791a9d7bb76be92169a85c0430f38302426d2106ad5f6f8f0dbd4a08804985; Git blob 751714ff40623ae915d4748089433cec2c0108fb. The local binary has not been transferred through the GitHub text workflow. The scene uses the painting automatically after import. A missing or wrongly sized asset retains the previous textured architecture. The Inspector supports an exact-size texture override. Selective export presets must include the new art path.

## Validation

Reviewed main ea6ee6163a9ced83809f082bcc87786822ab3252. Actual Godot 4.5.1 local engine: clean import, 29/29 Reliquary checks with the painting and 28/28 without it; zero failed assertions or reported script/resource errors in those runs. Two actual GL Compatibility renders inspected (spawn and developer overview). The four original room/controller/architecture/test blobs were reconstructed or confirmed against the reviewed main before the two source edits. Both edited Git blob IDs match the locally tested versions. The local base is the earlier uploaded archive, not a complete fresh current-main checkout; its HUD is older and does not include the current timed title or secret reward presentation. Existing full-campaign graphical survey and gameplay CI will exercise the committed changes. Fresh CI and owner visual review remain outstanding. Fixture places objects to isolate circuits, but throws, moonlight casts, lift and catapult are exercised through actual mechanics. No physics, reward, save, campaign, server, or shared asset changes.
