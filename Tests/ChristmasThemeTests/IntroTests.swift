import Foundation
import Testing
@testable import ChristmasTheme

private typealias Timeline = RoomsAndRatesChristmasTimeline

@Test func giftsLandBeforeReveal() {
    var previousLanding = Timeline.sackReleaseTime
    for index in 0..<Timeline.presentCount {
        let release = Timeline.presentReleaseTime(at: index)
        let landing = Timeline.landingTime(at: index)
        #expect(release > Timeline.sackReleaseTime)
        #expect(release < landing)
        #expect(landing >= previousLanding)
        #expect(landing <= Timeline.themeRevealTime)
        #expect(Timeline(elapsed: release - 0.001).presentFallProgress(at: index) == nil)
        #expect(Timeline(elapsed: release).presentFallProgress(at: index) == 0)
        #expect(Timeline(elapsed: landing).presentFallProgress(at: index) == 1)
        #expect(Timeline(elapsed: Timeline.themeRevealTime).presentFallProgress(at: index) == 1)
        #expect(Timeline(elapsed: Timeline.endTime).presentFallProgress(at: index) == nil)
        previousLanding = landing
    }
    #expect(previousLanding == Timeline.themeRevealTime)
}

@Test func burstStartsWithThemeAndFadesOut() {
    #expect(Timeline(elapsed: 0).phase == .flying)
    #expect(Timeline(elapsed: Timeline.sackReleaseTime).phase == .falling)
    let reveal = Timeline(elapsed: Timeline.themeRevealTime)
    #expect(reveal.phase == .glitter)
    #expect(reveal.glitterProgress == 0)
    #expect(reveal.sackOpacity == 1)
    let end = Timeline(elapsed: Timeline.endTime)
    #expect(end.phase == .finished)
    #expect(end.glitterProgress == 1)
    #expect(!end.drawsSack)
}

@Test func replayRequiresACompletedFlight() {
    let start = Date.now
    let flight = ChristmasIntroPlayback.flying(start)
    let burst = ChristmasIntroPlayback.celebrating(start)
    #expect(!ChristmasIntroPlayback.waiting.canReplay)
    #expect(!flight.canReplay)
    #expect(!burst.canReplay)
    #expect(!ChristmasIntroPlayback.skipped.canReplay)
    #expect(ChristmasIntroPlayback.finished.canReplay)
    #expect(!flight.showsTheme)
    #expect(burst.showsTheme)
    #expect(flight.startedAt == burst.startedAt)
    #expect(ChristmasIntroPlayback.finished.startedAt == nil)
}
