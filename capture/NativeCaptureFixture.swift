import Foundation

// Injected only into the pinned capture copy. No source or stream server is needed.
enum NativeCaptureFixture {
    enum Screen: String {
        case setup, channels, guide
    }

    static let screen = ProcessInfo.processInfo.environment["EDCB_NATIVE_CAPTURE"].flatMap { Screen(rawValue: $0) }
    static var hasSampleGuide: Bool { screen == .channels || screen == .guide }

    static func ready(_ expected: Screen) {
        guard screen == expected else { return }
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("capture-ready")
        try? Data(expected.rawValue.utf8).write(to: path, options: .atomic)
    }

    static func seed(now: Date) -> ([EDCBService], [Int64: [EDCBEvent]]) {
        let scheduleStart = floor(now.timeIntervalSince1970 / 1800) * 1800
        let start = Date(timeIntervalSince1970: scheduleStart)
        let names = [
            "架空・中央放送", "架空・みなとテレビ", "架空・青葉放送",
            "架空・北空テレビ", "架空・星野テレビ", "架空・夕凪放送"
        ]
        let schedule: [(String, Int)] = [
            ("街角ニュース", 0x0), ("北の海をゆく", 0x8), ("山の音楽会", 0x4),
            ("週末スポーツ特集", 0x1), ("映画の時間", 0x6), ("小さな旅と喫茶店", 0x2),
            ("季節の台所", 0x2), ("光を集めて", 0x3), ("天気と暮らし", 0x0),
            ("夜の水族館", 0x8), ("ものづくり研究所", 0xA), ("まちの図書室", 0xA)
        ]
        let services = names.enumerated().map { (index, name) in
            EDCBService(onid: 0x7FE0 + index, tsid: 0x7FE0 + index, sid: 1001 + index,
                        serviceType: 1, partialReceptionFlag: 0, providerName: "Capture fixture",
                        serviceName: name, networkName: "Capture fixture", tsName: "", remoteControlKeyId: index + 1)
        }
        let tables = services.enumerated().map { (channel, service) in
            let events = (-2...12).map { offset in
                let item = schedule[(channel * 2 + offset + schedule.count) % schedule.count]
                return EDCBEvent(onid: service.onid, tsid: service.tsid, sid: service.sid, eid: offset + 3,
                                 startTime: start.addingTimeInterval(Double(offset) * 1800), durationSec: 1800,
                                 title: item.0, text: "画面検証用の架空番組です。",
                                 genres: [EPGGenre(cn: item.1, un: 0)])
            }
            return (service.serviceKey, events)
        }
        return (services, Dictionary(uniqueKeysWithValues: tables))
    }
}
