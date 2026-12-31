> **Note:** To access all shared projects, get information about environment setup, and view other guides, please visit [Explore-In-HMOS Index](https://github.com/Explore-In-HMOS/hmos-index).
>
> **Catalog:** See this project with related samples on the [catalog website](https://explore-in-hmos.github.io/projects/pc-how-to-build-declarative-ui-with-arkui/), or [browse all samples](https://explore-in-hmos.github.io/). New here? Read the [introduction article](https://medium.com/huawei-developers/600-open-source-samples-for-building-harmonyos-apps-24bbb370caf6).

# How To Build Declarative UI With ArkUI

A HarmonyOS PC application demonstrating advanced ArkUI declarative UI paradigms, custom component patterns, component reuse (`@Reusable`), component freezing (`@Freeze`), and comprehensive state management using ArkTS. Designed for desktop app architects, the application showcases high-performance UI composition, lifecycle optimization, and reactive object modeling.

# Preview

<div>
  <img src="./screenshots/ss1.png" width="24%" />
  <img src="./screenshots/ss2.png" width="24%" />
  <img src="./screenshots/ss3.png" width="24%" />
  <img src="./screenshots/ss4.png" width="24%" />
</div>

# Use Cases

- Modern ArkUI declarative UI layout composition and custom component structuring.
- High-performance list rendering via `@Reusable` component recycling pipelines.
- UI render suppression using `@Freeze` for background viewports and hidden tabs.
- Full-spectrum state management implementation (`@State`, `@Prop`, `@Link`, `@Provide`, `@Consume`).
- Fine-grained object state tracking for complex data models using `@Observed` and `@ObjectLink`.

# Technology

## Stack

- **Languages**: ArkTS, ArkUI
- **Frameworks**: HarmonyOS SDK 6.0.0 (PC / API 12+)
- **Tools**: DevEco Studio NEXT
- **Libraries**:
    - ArkUI Declarative UI Paradigm & Syntax
    - Custom Component Lifecycle & Reuse Framework (`@Reusable`, `@Freeze`)
    - Component State & Data Object Decorators (`@Observed`, `@ObjectLink`)
    - `@kit.AbilityKit` (`UIAbility`, `common`)
    - `@kit.PerformanceAnalysisKit` (`hilog`)

# Directory Structure

```
HowToBuildDeclarativeUiWithArkUi/
├── AppScope/
│   ├── app.json5                                  # Bundle identity, version, layered app icon
│   └── resources/base/element/string.json          # app_name -> "Declarative UI Studio"
├── entry/
│   ├── src/main/
│   │   ├── ets/
│   │   │   ├── common/
│   │   │   │   ├── AppTheme.ets                    # #AARRGGBB design tokens, AppColor.alpha() derivation
│   │   │   │   └── StudioLog.ets                   # HiLog wrapper + build()-safe formatting helpers
│   │   │   ├── model/
│   │   │   │   ├── ComponentStatusEnum.ets         # ComponentStatus / StateChannel / LifecyclePhase enums
│   │   │   │   ├── StateMetricModel.ets            # @Observed gauge model + immutable StateMutationRecord
│   │   │   │   ├── NestedDataItem.ets              # Two-level @Observed models + IDataSource with O(1) index
│   │   │   │   └── FreezeToggleConfig.ets          # @Observed freeze-panel configuration (user state only)
│   │   │   ├── services/
│   │   │   │   ├── StateTrackerService.ets         # Bounded, non-observable mutation journal + listeners
│   │   │   │   └── PerformanceMonitorService.ets   # Plain hot-path counters -> @Observed TelemetrySnapshot
│   │   │   ├── viewmodel/
│   │   │   │   └── DeclarativeUIStudioViewModel.ets# @Observed VM, studio ticker, single-writer bookkeeping
│   │   │   ├── components/
│   │   │   │   ├── ReusableCardItem.ets            # @Reusable row + BadgeMeter (2nd @ObjectLink level)
│   │   │   │   ├── FreezeableContainer.ets         # freezeWhenInactive panel + @Link + 1 @BuilderParam
│   │   │   │   ├── StateInspectorPane.ets          # @Consume x5 dock, gauges, journal, MetricGaugeRow
│   │   │   │   ├── ExtensionShowcaseGrid.ets       # @Styles / @Extend / @Builder / @BuilderParam lab
│   │   │   │   ├── DynamicSlotWrapper.ets          # Three-slot shell driven by @BuilderParam
│   │   │   │   ├── WorkspaceNav.ets                # Workspace descriptors + tab chip + rail entry
│   │   │   │   └── StateGraphPanels.ets            # @Link probe + nested-observation nodes
│   │   │   ├── pages/
│   │   │   │   └── Index.ets                       # @Entry workspace: header, rail, Tabs, inspector
│   │   │   ├── entryability/
│   │   │   │   └── EntryAbility.ets                # Stage lifecycle, AppStorage seeding, PC window metrics
│   │   │   └── entrybackupability/
│   │   │       └── EntryBackupAbility.ets          # Backup/restore extension ability
│   │   ├── resources/
│   │   │   ├── base/element/{string,color,float}.json
│   │   │   ├── base/media/                         # layered app icon assets
│   │   │   └── base/profile/{main_pages,backup_config}.json
│   │   └── module.json5                            # Stage model, deviceTypes: ["2in1"]
│   ├── src/test/
│   │   ├── List.test.ets                           # Local unit-test registry
│   │   ├── LocalUnit.test.ets                      # #AARRGGBB colour-contract tests
│   │   └── StudioLogic.test.ets                    # Model / service / view-model invariants
│   ├── src/ohosTest/                               # On-device instrumentation tests
│   └── build-profile.json5
├── screenshots/                                    # 1.png .. 4.png (see screenshots/README.md)
├── build-profile.json5                             # Products, SDK versions, strict mode
└── README.md
```

# Constraints and Restrictions

## Supported Devices

* HarmonyOS PC / Desktop
* DevEco Studio PC Emulator

# License

**How To Build Declarative UI With ArkUI** is distributed under the terms of the MIT License.
See the [LICENSE](./LICENSE) for more information.
