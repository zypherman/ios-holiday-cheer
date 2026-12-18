import ChristmasTheme
import SwiftUI

@main
struct ChristmasDemoApp: App {
    var body: some Scene {
        WindowGroup { DemoScreen() }
    }
}

private struct DemoScreen: View {
    @Environment(\.colorScheme) private var scheme
    @State private var appearance: ColorScheme?

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text("WORLD OF HYATT")
                    .font(.subheadline.bold())
                    .tracking(1.6)
                Spacer()
                Button {
                    appearance = scheme == .dark ? .light : .dark
                } label: {
                    Image(systemName: scheme == .dark ? "sun.max" : "moon")
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel(scheme == .dark ? "Use light mode" : "Use dark mode")
            }
            .foregroundStyle(scheme == .dark ? .white : ChristmasTheme.midnight)
            .padding(.horizontal, 20)
            .padding(.vertical, 5)

            RoomsView()
                .modifier(RoomsAndRatesChristmasIntro(isReady: true))
        }
        .preferredColorScheme(appearance)
    }
}

private struct Room: Identifiable {
    let id: String
    let name: String
    let beds: String
    let rate: Int

    static let samples = [
        Room(id: "workshop-suite", name: "Workshop Suite", beds: "1 king bed", rate: 285),
        Room(id: "aurora-observatory", name: "Aurora Observatory", beds: "1 king bed", rate: 395),
        Room(id: "reindeer-stables", name: "Reindeer Stables", beds: "2 queen beds", rate: 245),
        Room(id: "candy-cane-village", name: "Candy Cane Village", beds: "2 double beds", rate: 225)
    ]
}

private struct RoomsView: View {
    @Environment(\.showsChristmasTheme) private var festive
    @Environment(\.colorScheme) private var scheme

    private var accent: Color {
        if festive {
            return scheme == .dark ? ChristmasTheme.cranberryOnDark : ChristmasTheme.cranberry
        }
        return scheme == .dark ? .white : ChristmasTheme.midnight
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                hero
                ZStack {
                    if festive {
                        ChristmasGarland()
                    } else {
                        Label("Member rates available", systemImage: "tag")
                            .font(.subheadline.weight(.medium))
                            .frame(maxWidth: .infinity, minHeight: ChristmasGarland.height)
                            .background(.background, in: .rect(cornerRadius: 12))
                    }
                }
                HStack {
                    Text("Rooms & Rates")
                        .font(.title.bold())
                        .foregroundStyle(accent)
                    if festive { ChristmasMistletoe() }
                }
                ForEach(Room.samples) { room in
                    RoomCard(room: room, accent: accent)
                }
                Text("Fictional property and sample rates for internal use.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: 650)
            .padding(16)
            .frame(maxWidth: .infinity)
        }
        .background(Color(uiColor: .systemGroupedBackground))
    }

    // Bulb centers on the porch garland, measured on a 750 × 422 copy of lodge.jpg.
    private static let porchLights: [UnitPoint] = [
        (380, 237), (385, 212), (390, 191), (404, 211), (416, 198),
        (428, 187), (440, 174), (453, 161), (466, 153), (495, 142),
        (506, 150), (523, 154), (540, 163), (554, 173), (568, 181),
        (580, 191), (594, 204), (607, 154), (615, 174), (621, 196),
        (628, 215), (634, 236), (640, 256)
    ].map { UnitPoint(x: CGFloat($0.0) / 750, y: CGFloat($0.1) / 422) }

    private var hero: some View {
        Color.clear
            .aspectRatio(1.85, contentMode: .fit)
            .overlay {
                LodgePhoto(name: "lodge")
                    .overlay {
                        if festive { ChristmasPhotoLights(positions: Self.porchLights) }
                    }
            }
            .overlay {
                LinearGradient(colors: [.clear, .black.opacity(0.82)], startPoint: .center, endPoint: .bottom)
            }
            .overlay { if festive { ChristmasSnow(animated: true) } }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("North Pole Lodge").font(.system(.title, design: .serif, weight: .bold))
                    Label("Dec 23 – 25   ·   1 room   ·   2 guests", systemImage: "calendar")
                        .font(.subheadline)
                }
                .foregroundStyle(.white)
                .padding()
            }
            .clipShape(.rect(cornerRadius: 18))
            .accessibilityElement(children: .combine)
    }
}

private struct RoomCard: View {
    let room: Room
    let accent: Color
    @Environment(\.showsChristmasTheme) private var festive
    @State private var expanded = false

    private func photoLabel(_ suffix: String) -> String {
        switch suffix {
        case "-lounge": "Seating area and view"
        case "-reverse": "Bedroom from the window"
        case "-bathroom": "North Pole bathroom"
        default: "Room overview"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color.clear
                .aspectRatio(16.0 / 9.0, contentMode: .fit)
                .overlay {
                    TabView {
                        ForEach(["", "-lounge", "-reverse", "-bathroom"], id: \.self) { suffix in
                            LodgePhoto(name: room.id + suffix)
                                .accessibilityLabel("\(room.name), \(photoLabel(suffix))")
                        }
                    }
                    .tabViewStyle(.page)
                    .indexViewStyle(.page(backgroundDisplayMode: .always))
                }
                .clipped()
            VStack(alignment: .leading, spacing: 12) {
                Text(room.name).font(.title3.bold())
                Label(room.beds, systemImage: "bed.double")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                HStack {
                    Text("$\(room.rate)").font(.title2.bold()).foregroundStyle(accent)
                    Text("/ night").font(.footnote).foregroundStyle(.secondary)
                    Spacer()
                    Button(expanded ? "Hide rates" : "View rates") {
                        withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() }
                    }
                    .font(.subheadline.bold())
                    .buttonStyle(.borderedProminent)
                    .buttonBorderShape(.roundedRectangle(radius: 10))
                    .controlSize(.large)
                    .tint(festive ? ChristmasTheme.evergreen : ChristmasTheme.midnight)
                }
                if expanded {
                    Divider()
                    LabeledContent("Member rate · 2 nights", value: "$\(room.rate * 2)")
                    LabeledContent("Standard rate · 2 nights", value: "$\((room.rate + 25) * 2)")
                }
            }
            .padding()
        }
        .background(.background)
        .clipShape(.rect(cornerRadius: 16))
    }
}

private struct LodgePhoto: View {
    let name: String

    private static let photos: [String: UIImage] = {
        let urls = Bundle.main.urls(forResourcesWithExtension: "jpg", subdirectory: nil) ?? []
        var images: [String: UIImage] = [:]
        for url in urls {
            images[url.deletingPathExtension().lastPathComponent] = UIImage(contentsOfFile: url.path)
        }
        return images
    }()

    var body: some View {
        if let photo = Self.photos[name] {
            Image(uiImage: photo).resizable().scaledToFill()
        }
    }
}
