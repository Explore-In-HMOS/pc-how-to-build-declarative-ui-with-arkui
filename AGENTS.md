# How To Build Declarative UI With ArkUI

HarmonyOS PC codelab, a "Declarative UI Studio" with four workspaces: Syntax Lab (`@Styles`, `@Extend`, `@Builder`, `@BuilderParam`), Reuse Pipeline (`@Reusable` rows over `LazyForEach`), Freeze Console (`freezeWhenInactive`) and State Graph (`@Provide`/`@Consume`, `@Observed`/`@ObjectLink`, `@Link`). An inspector pane shows gauges, telemetry and a journal of state changes. Part of the [Explore-In-HMOS sample catalog](https://github.com/Explore-In-HMOS/hmos-index).

## Project

| | |
|---|---|
| Platform | HarmonyOS PC, `deviceTypes: ["2in1"]` |
| Language | ArkTS with ArkUI, Stage model |
| SDK | HarmonyOS 6.1.1(24), target and compatible (`build-profile.json5`) |
| Kits | ArkUI (`window`, `display`), Ability Kit, Basic Services Kit, Performance Analysis Kit |
| Permissions | None |
| Tested on | HarmonyOS PC and the DevEco Studio PC emulator, listed as supported in the README |
| Native library | `libentry.so` (CMake, N-API), ABIs `arm64-v8a` and `x86_64` |

## Layout

| Path | Role |
|---|---|
| `entry/src/main/ets/pages/Index.ets` | Entry page: header, rail, `Tabs` with the four workspaces, inspector; publishes the `@Provide` keys |
| `entry/src/main/ets/viewmodel/DeclarativeUIStudioViewModel.ets` | Shared `@Observed` view model (`shared()`), 500 ms telemetry ticker, metrics, freeze configs |
| `entry/src/main/ets/services/StateTrackerService.ets` | Bounded mutation journal with subscribers |
| `entry/src/main/ets/services/PerformanceMonitorService.ets` | Plain hot-path counters, flushed into the observed `TelemetrySnapshot` |
| `entry/src/main/ets/components/ReusableCardItem.ets` | `@Reusable` row with reuse/recycle hooks and a nested `@ObjectLink` badge |
| `entry/src/main/ets/components/FreezeableContainer.ets` | `@Component({ freezeWhenInactive: true })` panel with `@Link` and a `@BuilderParam` slot |
| `entry/src/main/ets/components/` | Also `StateInspectorPane` (`@Consume`), `ExtensionShowcaseGrid`, `DynamicSlotWrapper`, `StateGraphPanels`, `WorkspaceNav` |
| `entry/src/main/ets/model/` | Observed models, `NestedDataSource` for `LazyForEach`, enums |
| `entry/src/main/ets/common/` | `AppTheme.ets` design tokens, `StudioLog.ets` `hilog` wrapper |
| `entry/src/main/ets/entryability/EntryAbility.ets` | Dark mode, `AppStorage` seeding, window size and limits (1440 x 900 vp design, 1024 x 680 vp minimum) |
| `entry/src/main/cpp/` | Template N-API `add` function; no ArkTS code imports `libentry.so` |

## State and performance rules

- Page and inspector share `@Provide`/`@Consume` keys by name: `studioTelemetry`, `studioMetrics`, `freezeConfigs`, `mutationTick`, `inspectorDense`. Rename both sides together.
- Count hot-path events in `PerformanceMonitorService`; only `flush` writes to observed state.
- In `aboutToReuse`, reset local `@State` and do not reassign the `@ObjectLink`.
- `onBackground` stops the telemetry stream and `onForeground` does not restart it; the user toggles it again.

## Tests

- `entry/src/test/StudioLogic.test.ets`: local unit tests for models, services and the view model.
- `entry/src/test/LocalUnit.test.ets`: color token tests. `entry/src/ohosTest/`: on-device tests.

## Build and run

1. Open the repository root in DevEco Studio 6.1 or later; the first sync runs `ohpm install`.
2. Signing: `signingConfigs` in `build-profile.json5` is empty on purpose. Use File > Project Structure > Signing Configs > Automatically generate signature.
3. Build: Build > Build Hap(s), or `hvigorw assembleHap --mode module -p product=default` with the DevEco command line tools.
4. Run on a HarmonyOS PC or the 2in1 emulator; resize the window to check the layout.

## Conventions

- Write "HarmonyOS", never "HarmonyOS NEXT" or "Harmony OS", in code, strings and docs.
- The first line of `README.md` is the catalog index note; keep it first. README titles use "How To ..." with every word capitalized.
- Never commit signing material (`*.p12`, `*.cer`, `*.p7b`).
- License: MIT, `Copyright (c) <year> Explore-In-HMOS`.
