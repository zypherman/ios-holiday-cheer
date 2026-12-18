# World of Hyatt internal Christmas build

## Task for Codex in the app checkout

Implement the holiday experience in the existing internal app and update the existing North Pole Proxyman Map Local setup. Use the real app’s layouts, image loader, availability state, navigation and booking flow. Use [the demo](Demo/ChristmasDemoApp.swift) as a visual reference. Keep fictional photos and responses local to the North Pole fixture. Leave production traffic, inventory, prices, booking logic and other properties’ mappings unchanged.

Start by finding the app’s project instructions, internal build scheme, feature flags, existing ChristmasTheme references, Rooms & Rates screen, search header, property hero and room gallery. Check for existing integrations before adding any views. Locate the North Pole fixture by its property name, room names and existing Map Local configuration. Record the actual property and room identifiers for verification.

## Where each feature belongs

| Surface | Apply | Details |
| --- | --- | --- |
| Search | `ChristmasMistletoe()` | Add one ornament beside the search title or destination label. Keep text and tap targets clear. |
| Property header | `ChristmasSnow(animated: true)` | Overlay the visible outdoor hero below labels and controls. Clip to its bounds. Use static `ChristmasSnow()` for small thumbnails if desired. |
| North Pole lodge | `ChristmasPhotoLights(positions:)` | Align warm glows to the porch bulbs on `lodge.jpg`. Other photos need their own coordinates. |
| Rooms & Rates | `RoomsAndRatesChristmasIntro(isReady:)` | Apply once to the stable screen container above any fixed booking bar. Santa, gifts, burst, reveal and circular Replay are included. |
| Below the hero | `ChristmasGarland()` | Reserve its height while waiting for Santa. It includes snow and independently twinkling bulbs. Keep essential rate and member information visible. |
| Room cards and details | Existing gallery and seasonal accents | Use the mapped room photos in both places. Keep indoor shots clear of snowfall. Preserve swiping, zoom, captions and accessibility labels. |
| Headings and selected accents | `ChristmasTheme.cranberry` in light mode, `.cranberryOnDark` in dark mode | Keep error, warning, disabled and loyalty status colors distinct. |
| Rate actions and trim | `ChristmasTheme.evergreen` with white text, `.midnight` for dark backgrounds, `.champagne` for highlights, `.ribbon` for a thin divider | Use the app’s normal styling when off. These are seasonal colors, not official Hyatt brand tokens. |

## Connect the package and switch

1. Reuse the local package if linked. Otherwise add the folder containing this guide and `Package.swift` as a local Swift package (typically `../ChristmasTheme`), link the **ChristmasTheme** library to the targets that import it, and use `import ChristmasTheme`. Follow the app’s project generator if applicable. The package requires Swift tools 6 and iOS 26. Check the consuming targets first. If the app supports older systems, isolate the dependency to a compatible internal target or report the compatibility issue before changing deployment requirements.
2. Use the existing internal build gate. At the root of the relevant SwiftUI hierarchy set `.environment(\.christmasThemeOverride, holidayOverride)`. Use `true` to preview anytime, `false` to disable, and `nil` for December in the SwiftUI environment’s time zone. Explicitly disable outside the internal build if that build shares the code. Apply the same policy at separate hosting roots. The package does not restrict itself by property. Scope fictional content to North Pole even if seasonal styling is enabled throughout the internal app.
3. **Gate the modifier itself.** It sets its own local override for the reveal. Attaching it unconditionally can trigger Santa even when the outer switch is off. Read the outer flag in a parent and the reveal state in child views. Here is a host-side wrapper you can adapt.

```swift
import SwiftUI
import ChristmasTheme

struct HolidayRatesContainer<Content: View>: View {
    @Environment(\.showsChristmasTheme) private var enabled
    let isReady: Bool
    @ViewBuilder let content: () -> Content

    var body: some View {
        if enabled {
            content().modifier(RoomsAndRatesChristmasIntro(isReady: isReady))
        } else {
            content()
        }
    }
}

struct HolidayGarlandSlot: View {
    @Environment(\.showsChristmasTheme) private var revealed
    @Environment(\.reservesRoomsAndRatesChristmasGarland) private var reserved

    var body: some View {
        if revealed {
            ChristmasGarland()
        } else if reserved {
            Color.clear.frame(height: ChristmasGarland.height)
        }
    }
}
```

Use `HolidayRatesContainer(isReady: availabilityLoaded) { ExistingRatesContent() }` with the app’s actual names. Pass readiness when the initial results are on screen. Handle loading, empty and error states with the existing app UI. Keep the wrapper mounted across ordinary refreshes. Put `HolidayGarlandSlot()` below the hero inside the content. Read `@Environment(\.showsChristmasTheme) private var festive` **inside** the content for text, actions, snow, lights and ornaments. Avoid a second timer or an identity reset on replay.

The package bundles Santa. If available, expose the app’s approved template-compatible `hyattLogo` in the main bundle for the sleigh. An absent logo is fine. The flight resets when the screen disappears. Replay appears at bottom trailing after a completed burst while ready. Keep it clear of sticky controls. Reduce Motion skips the flight, reveals the theme and keeps snow and lights still.

## Layer the outdoor image

Use the existing successfully loaded image. This example accepts a SwiftUI `Image` and uses the parent’s existing photo frame. Pass an empty array for unknown images. For the exact lodge image, copy the `porchLights` coordinates from [the demo](Demo/ChristmasDemoApp.swift) into the app’s North Pole presentation code. They are measured from the top left of the full image. Apply the lights before cropping and the snow over the visible frame. Place the app’s text, gradient and controls above the effects as needed.

```swift
struct HolidayHero: View {
    @Environment(\.showsChristmasTheme) private var festive
    let image: Image
    let bulbCenters: [UnitPoint]

    var body: some View {
        Color.clear
            .overlay {
                image.resizable().scaledToFill()
                    .overlay {
                        if festive && !bulbCenters.isEmpty {
                            ChristmasPhotoLights(positions: bulbCenters)
                        }
                    }
            }
            .overlay {
                if festive { ChristmasSnow(animated: true) }
            }
            .clipped()
    }
}
```

## Update the North Pole Proxyman Map Local setup

**Make the fixture changes as part of the app-side task.** [NorthPolePhotos.json](NorthPolePhotos.json) is a source-file manifest for Codex. It lists paths relative to this package root. It is separate from Proxyman’s rule format and the app’s response schema.

1. Inspect the existing North Pole Map Local rules and the local response files they serve. Trace the actual property, room list and room detail image requests. Back up any unversioned files you will change. Match the fixture’s room IDs by name and metadata, never by array position. If a match is ambiguous, flag that room and proceed with verified matches.
2. Copy all 16 room JPEGs into the existing North Pole fixture’s image directory using the local setup’s naming conventions. Use `lodge.jpg` as the property hero. These photos live beside `Package.swift` and are outside the Swift package resource bundle. Keep using the app’s normal image requests and caching.
3. For each room, use the first image for its thumbnail and primary photo. Populate the swipeable gallery in this order. Each filename begins with the stem below.

| Fixture room | Filename stem |
| --- | --- |
| Workshop Suite | `workshop-suite` |
| Aurora Observatory | `aurora-observatory` |
| Reindeer Stables | `reindeer-stables` |
| Candy Cane Village | `candy-cane-village` |

| Position | Filename | Suggested caption |
| --- | --- | --- |
| 1 | `<stem>.jpg` | Room overview |
| 2 | `<stem>-lounge.jpg` | Seating area and view |
| 3 | `<stem>-reverse.jpg` | Bedroom from the window |
| 4 | `<stem>-bathroom.jpg` | Bathroom |

4. Update the relevant mapped JSON image fields, ordering, captions, identifiers and size variants using the existing schema. Ensure each distinct photo has its own URL and cache identity. Reuse existing local serving conventions. Where Proxyman maps image requests directly, point each matching request to the corresponding JPEG with an `image/jpeg` response. Account for requested resize paths and query parameters. Avoid broad CDN rules that would replace unrelated hotel photos. Preserve the existing property and room codes, prices, dates, availability, and other rules.
5. Inspect actual simulator requests with the local mappings enabled. Confirm the app receives JPEG bytes for all 17 photos, including the hero, with no stale thumbnails or duplicated gallery pages. Refresh only affected cached images if necessary. If the active Proxyman rules are inaccessible, prepare the fixture files and a precise list of remaining URL-to-file mappings from available evidence. Report what still needs activation or verification. Do not invent endpoints.

## Verify and report

- Build and run the internal scheme. With the override on, check search, the North Pole hero and all four rooms. Swipe through all four images per room in list and detail views. Verify a different hotel still shows its own images.
- Check that the initial screen stays unthemed until the gifts land, the garland does not move the results, and Replay appears only after the burst. Replay after scrolling and expanding a rate. Confirm the selection, scroll position and booking actions still work.
- Test light and dark appearances, large text, VoiceOver, Reduce Motion, slow availability, and leaving mid-flight. Check only one garland and one Replay control appear.
- Force the override off, including during December. Confirm there is no intro, reserved strip, snow, lights, ornament or replay control. Disable the local maps separately to verify ordinary hotel data. Restore the intended internal settings afterward.
- Report the changed files, scheme, activation switch, verified property and room mappings, simulator results and any unresolved items. Distinguish prepared local files from active, tested Proxyman rules.
