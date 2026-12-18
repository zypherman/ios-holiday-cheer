# ChristmasTheme

A standalone Swift package for the seasonal SwiftUI styling used by the Hyatt app.

The package provides the seasonal color palette and environment value, animated garland and snow, a search mistletoe ornament, and the Rooms & Rates sleigh intro. The app owns its screen layouts and passes app state into the package through the intro modifier.

## Integrate into the internal Hyatt app

Give the app-side Codex instance [INTEGRATION.md](INTEGRATION.md). It covers the seasonal switch, feature placement, simulator checks, and the existing North Pole Proxyman Map Local setup. [NorthPolePhotos.json](NorthPolePhotos.json) lists the hero and all 16 room images in gallery order.

## Run the demo

1. Open [Demo/ChristmasDemo.xcodeproj](Demo/ChristmasDemo.xcodeproj) in Xcode 26 or later.
2. Choose the **ChristmasDemo** scheme and an iOS 26 or later simulator.
3. Press **⌘R**. The flight plays automatically unless Reduce Motion is enabled.

Tap the circular arrow to start over, use the moon or sun to switch appearance, and tap **View rates** for sample two-night totals. The demo runs offline with the local package and one lodge photo and four swipeable photos per room from the repository root. The hotel and rates are fictional. The demo has no Hyatt logo asset.

## Development

Open `Package.swift` in Xcode to work on the package. The `gss-extra` checkout uses this package through a local Swift package reference at `../ChristmasTheme`.

## Trying the intro

Open the **Rooms & Rates** preview in `RoomsAndRatesChristmasIntro.swift` and press the circular arrow. The sample uses placeholder rates. Switch the preview between light and dark appearances to compare the cranberry variants.

Apply the modifier to the screen container so the flight has room to cross it. The app decides whether to include the seasonal intro.

```swift
RoomsAndRatesContent()
    .modifier(RoomsAndRatesChristmasIntro(isReady: availabilityLoaded))
```

Inside the content, read `@Environment(\.showsChristmasTheme)` to style the screen. Reserve `ChristmasGarland.height` when `reservesRoomsAndRatesChristmasGarland` is true so the reveal does not move the rates. If the app supplies a template-compatible image named `hyattLogo`, the sleigh displays it.

The modifier adds a circular Liquid Glass replay icon in the bottom trailing corner after the burst finishes. It hides during playback and while `isReady` is false. Replaying restarts the theme transition without rebuilding the screen or resetting its scroll position. Skipped flights do not enable replay.

After a short navigation delay, the last gifts land 2.22 seconds into the flight. That starts the theme transition and the burst. Reduce Motion skips the flight and reveals the theme when ready.

## Seasonal colors

Use evergreen (#065940) and cranberry (#B51238) with white, and the brighter cranberry (#FF7685) on midnight (#122B50). Champagne (#FFD581) is for decorative highlights. These are seasonal design choices, independent of the app's official color tokens.

## Twinkling lights

`ChristmasGarland()` automatically varies the brightness of individual bulbs. For a photo with lights already in it, overlay `ChristmasPhotoLights(positions:)` on the scaled image before clipping. Pass each bulb center as a `UnitPoint` measured from the top left of the full image, dividing x by the image width and y by its height. Use the screen's `showsChristmasTheme` value to show the overlay with the theme. See `porchLights` in the demo for the lodge example. Both effects stay steady with Reduce Motion enabled.
