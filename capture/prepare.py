"""Prepare only a scratch checkout of the locked upstream for UI capture."""
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
SWIFT_FILES = {
    "EDCB/ChannelStore.swift": [
        (
            "    private static let showSubChannelsKey",
            """    init() {
        guard NativeCaptureFixture.screen != nil else { return }
        config = ServerConfig(host: "", tcpPortText: ServerConfig.defaultTCPPort,
                              httpPortText: ServerConfig.defaultHTTPPort)
        guard NativeCaptureFixture.hasSampleGuide else { return }
        let now = Date()
        (services, eventsByService) = NativeCaptureFixture.seed(now: now)
        recomputePrograms(now: now)
        state = .loaded
        epgRevision += 1
    }

    private static let showSubChannelsKey""",
        ),
        (
            "    func refreshIfNeeded(force: Bool = false) async {",
            """    func refreshIfNeeded(force: Bool = false) async {
        guard NativeCaptureFixture.screen == nil else { return }""",
        ),
    ],
    "Views/RootView.swift": [
        (
            "@State private var selectedTab: String = ChannelTab.terrestrial.id",
            """@State private var selectedTab: String = NativeCaptureFixture.screen == .guide ? "epg" : ChannelTab.terrestrial.id""",
        ),
        (
            "if store.config.isConfigured {",
            "if store.config.isConfigured || NativeCaptureFixture.hasSampleGuide {",
        ),
        (
            "SettingsView(isInitialSetup: true)",
            "SettingsView(isInitialSetup: true).onAppear { NativeCaptureFixture.ready(.setup) }",
        ),
    ],
    "Views/ChannelGridView.swift": [
        (
            "                    grid(channels)",
            "                    grid(channels).onAppear { NativeCaptureFixture.ready(.channels) }",
        ),
    ],
    "Views/EPGView.swift": [
        (
            "            rebuild()\n        }\n        .onChange(of: store.availableTabs)",
            """            rebuild()
            if !columns.isEmpty { NativeCaptureFixture.ready(.guide) }
        }
        .onChange(of: store.availableTabs)""",
        ),
    ],
}


def prepare(checkout: Path) -> None:
    source = checkout / "EDCBTV" / "EDCBTV"
    fixture = source / "NativeCaptureFixture.swift"
    if fixture.exists():
        raise ValueError("Expected an unmodified upstream checkout.")
    updates = {}
    for name, edits in SWIFT_FILES.items():
        path = source / name
        body = path.read_text(encoding="utf-8")
        for before, after in edits:
            if body.count(before) != 1:
                raise ValueError(f"{name}: upstream changed at {before.splitlines()[0]!r}")
            body = body.replace(before, after, 1)
        updates[path] = body
    updates[fixture] = (HERE / fixture.name).read_text(encoding="utf-8")
    for path, body in updates.items():
        path.write_text(body, encoding="utf-8", newline="\n")


if __name__ == "__main__":
    prepare(Path(sys.argv[1]).resolve(strict=True))
