# EDCBTV native UI capture

Independent UI analysis of the open-source [EDCBTV](https://github.com/hegun/EDCBTV), built natively with Xcode 27.2 and run in the tvOS 27.2 1080p simulator. Upstream: [ddca636](https://github.com/hegun/EDCBTV/commit/ddca6369437bb00cad2c6f1bfa72003d80fc208b). [Successful Actions run](https://github.com/sdy623/edcbtv-native-ui-capture/actions/runs/50572960613).

All channel names and program descriptions are synthetic. No receiver, private source, personal information or broadcast recordings are used. See [upstream license](screenshots/LICENSE) and [third-party notices](screenshots/THIRD_PARTY_NOTICES.md).

## Native screenshots

### Channel grid
![Channel grid](screenshots/channels.png)

### Program guide
![Program guide](screenshots/guide.png)

### Setup
![Initial server settings](screenshots/setup.png)

## Observations

- The platform's native tvOS TabView controls broadcast groups and settings. Channel cards separate the station name, secondary channel number, current program and progress.
- Guide uses time-proportional cells, persistent channel and time headers, a distinct current-time marker, genre colors, lower opacity for past programs and date navigation.
- The source supplies a separate macOS keyboard path and adaptive grid; the captured screenshots above are tvOS, not macOS.
- The setup uses a two-column explanation/form layout with native focus and disabled-state treatments.

These screenshots show native rendered SwiftUI surfaces fed by the capture fixture, not actual reception or a live-player usability test.