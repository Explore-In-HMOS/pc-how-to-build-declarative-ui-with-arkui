import { AppColor, AppFont, AppSize } from '../common/AppTheme';
import { StudioFormat } from '../common/StudioLog';
import { StudioPalette } from '../model/ComponentStatusEnum';
import { FreezeToggleConfig } from '../model/FreezeToggleConfig';
import { StateMetricModel, StateMutationRecord } from '../model/StateMetricModel';
import {
  PanelTally,
  PerformanceMonitorService,
  TelemetrySnapshot
} from '../services/PerformanceMonitorService';
import { StateTrackerService } from '../services/StateTrackerService';

const JOURNAL_VIEW_LIMIT: number = 26;
const SPARK_BARS: number = 28;

@Extend(Text)
function inspectorText(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Styles
function inspectorCard() {
  .padding(AppSize.GAP_M)
  .backgroundColor(AppColor.SURFACE_RAISED)
  .borderRadius(AppSize.RADIUS_M)
  .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
}

@Component
export struct MetricGaugeRow {
  @ObjectLink metric: StateMetricModel;
  @Prop dense: boolean = false;
  onStep?: (id: string, delta: number) => void;

  @Builder
  sparkline(): void {
    Row({ space: 1 }) {
      ForEach(this.metric.samples, (sample: number, index: number) => {
        Column()
          .width(3)
          .height(Math.max(2, (sample / this.metric.peak()) * 26))
          .borderRadius(1)
          .backgroundColor(index === this.metric.samples.length - 1
            ? StudioPalette.forSeverity(this.metric.severity)
            : AppColor.alpha(StudioPalette.forChannel(this.metric.channel), 0.42))
      }, (sample: number, index: number) => `${this.metric.id}-spark-${index}`)
    }
    .height(28)
    .width(SPARK_BARS * 4)
    .alignItems(VerticalAlign.Bottom)
    .hitTestBehavior(HitTestMode.None)
  }

  build() {
    Column({ space: AppSize.GAP_XS }) {
      Row({ space: AppSize.GAP_S }) {
        Text(this.metric.channel)
          .inspectorText(StudioPalette.forChannel(this.metric.channel), AppFont.MICRO)
          .padding({ left: 5, right: 5, top: 2, bottom: 2 })
          .borderRadius(AppSize.RADIUS_S)
          .backgroundColor(AppColor.alpha(StudioPalette.forChannel(this.metric.channel), 0.13))

        Text(this.metric.label)
          .inspectorText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
          .layoutWeight(1)

        Text(this.metric.value.toString())
          .inspectorText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
          .fontWeight(FontWeight.Medium)

        Text(this.metric.trendLabel())
          .inspectorText(this.metric.delta >= 0 ? AppColor.SUCCESS : AppColor.WARNING,
            AppFont.MICRO)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Stack({ alignContent: Alignment.Start }) {
        Column()
          .width('100%')
          .height(4)
          .borderRadius(AppSize.RADIUS_PILL)
          .backgroundColor(AppColor.SURFACE_SUNKEN)
        Column()
          .width(`${Math.max(2, this.metric.ratio() * 100)}%`)
          .height(4)
          .borderRadius(AppSize.RADIUS_PILL)
          .backgroundColor(StudioPalette.forSeverity(this.metric.severity))
          .animation({ duration: 160, curve: Curve.EaseOut })
      }
      .width('100%')
      .hitTestBehavior(HitTestMode.None)

      if (!this.dense) {
        Row({ space: AppSize.GAP_S }) {
          this.sparkline()
          Blank()
          if (this.onStep !== undefined) {
            Button('-')
              .fontSize(AppFont.MICRO)
              .fontColor(AppColor.TEXT_SECONDARY)
              .backgroundColor(AppColor.SURFACE_SUNKEN)
              .width(26)
              .height(22)
              .onClick(() => {
                if (this.onStep !== undefined) {
                  this.onStep(this.metric.id, -5);
                }
              })
            Button('+')
              .fontSize(AppFont.MICRO)
              .fontColor(AppColor.TEXT_INVERSE)
              .backgroundColor(StudioPalette.forChannel(this.metric.channel))
              .width(26)
              .height(22)
              .onClick(() => {
                if (this.onStep !== undefined) {
                  this.onStep(this.metric.id, 5);
                }
              })
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}

@Component
struct FreezeStatusRow {
  @ObjectLink config: FreezeToggleConfig;
  private readonly monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();

  build() {
    Row({ space: AppSize.GAP_S }) {
      Column()
        .width(6)
        .height(6)
        .borderRadius(AppSize.RADIUS_PILL)
        .backgroundColor(this.config.frozen ? AppColor.TEXT_MUTED : this.config.accent)

      Text(this.config.label)
        .inspectorText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
        .layoutWeight(1)

      Text(`${this.tally().renders}b`)
        .inspectorText(AppColor.TEXT_PRIMARY, AppFont.MICRO)

      Text(`${this.tally().suppressed}s`)
        .inspectorText(AppColor.WARNING, AppFont.MICRO)

      Text(this.config.statusLabel())
        .inspectorText(this.config.frozen ? AppColor.TEXT_MUTED : this.config.accent, AppFont.MICRO)
        .padding({ left: 4, right: 4 })
        .borderRadius(AppSize.RADIUS_S)
        .backgroundColor(AppColor.SURFACE_SUNKEN)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  private tally(): PanelTally {
    return this.monitor.panelTally(this.config.key);
  }
}

@Component
export struct StateInspectorPane {
  @Consume('studioTelemetry') telemetry: TelemetrySnapshot;
  @Consume('studioMetrics') studioMetrics: StateMetricModel[];
  @Consume('freezeConfigs') freezeConfigs: FreezeToggleConfig[];
  @Consume('inspectorDense') inspectorDense: boolean;
  @Consume('mutationTick') mutationTick: number;

  @State private filter: string = '';
  @State private showJournal: boolean = true;

  onDismiss?: () => void;
  onStepMetric?: (id: string, delta: number) => void;

  private readonly tracker: StateTrackerService = StateTrackerService.getInstance();

  aboutToAppear(): void {
    this.filter = '';
  }

  private journalRows(): StateMutationRecord[] {
    return this.tracker.latestFiltered(JOURNAL_VIEW_LIMIT, this.filter);
  }

  @Builder
  telemetryTile(label: string, value: string, tint: string): void {
    Column({ space: 2 }) {
      Text(value)
        .inspectorText(tint, AppFont.SUBTITLE)
        .fontWeight(FontWeight.Medium)
      Text(label)
        .inspectorText(AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .padding(AppSize.GAP_S)
    .borderRadius(AppSize.RADIUS_S)
    .backgroundColor(AppColor.SURFACE_SUNKEN)
  }

  @Builder
  sectionHeader(title: string, hint: string): void {
    Row({ space: AppSize.GAP_S }) {
      Text(title)
        .inspectorText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
        .fontWeight(FontWeight.Medium)
      Text(hint)
        .inspectorText(AppColor.TEXT_MUTED, AppFont.MICRO)
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  journalRow(record: StateMutationRecord): void {
    Row({ space: AppSize.GAP_S }) {
      Text(StudioFormat.clock(record.timestamp))
        .inspectorText(AppColor.TEXT_MUTED, AppFont.MICRO)
        .width(74)

      Text(record.channel)
        .inspectorText(StudioPalette.forChannel(record.channel), AppFont.MICRO)
        .width(84)

      Column({ space: 1 }) {
        Text(record.signature())
          .inspectorText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .width('100%')
        Text(record.transition())
          .inspectorText(AppColor.TEXT_PRIMARY, AppFont.MICRO)
          .width('100%')
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .padding({ top: 3, bottom: 3 })
    .alignItems(VerticalAlign.Center)
  }

  build() {
    Column({ space: AppSize.GAP_M }) {
      Row({ space: AppSize.GAP_S }) {
        Column({ space: 1 }) {
          Text('State Inspector')
            .inspectorText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            .fontWeight(FontWeight.Medium)
          Text(`@Consume x5 | uptime ${this.telemetry.uptimeLabel()}`)
            .inspectorText(AppColor.TEXT_MUTED, AppFont.MICRO)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Button(this.inspectorDense ? 'Dense' : 'Roomy')
          .fontSize(AppFont.MICRO)
          .fontColor(AppColor.TEXT_SECONDARY)
          .backgroundColor(AppColor.SURFACE_SUNKEN)
          .height(24)
          .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S })
          .onClick(() => {
            this.inspectorDense = !this.inspectorDense;
          })

        Button('Hide')
          .fontSize(AppFont.MICRO)
          .fontColor(AppColor.TEXT_SECONDARY)
          .backgroundColor(AppColor.SURFACE_SUNKEN)
          .height(24)
          .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S })
          .onClick(() => {
            if (this.onDismiss !== undefined) {
              this.onDismiss();
            }
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: AppSize.GAP_M }) {
          Column({ space: AppSize.GAP_S }) {
            this.sectionHeader('Telemetry', `tick ${this.telemetry.tickIntervalMs}ms`)
            Row({ space: AppSize.GAP_S }) {
              this.telemetryTile('builds', StudioFormat.compact(this.telemetry.buildCount),
                AppColor.ACCENT)
              this.telemetryTile('reuse hits', StudioFormat.compact(this.telemetry.reuseHits),
                AppColor.SUCCESS)
              this.telemetryTile('recycled', StudioFormat.compact(this.telemetry.recycleEvents),
                AppColor.VIOLET)
            }
            .width('100%')

            Row({ space: AppSize.GAP_S }) {
              this.telemetryTile('hit rate',
                StudioFormat.percent(this.telemetry.reuseHitRate()), AppColor.SUCCESS)
              this.telemetryTile('suppressed',
                StudioFormat.compact(this.telemetry.suppressedRenders), AppColor.WARNING)
              this.telemetryTile('live nodes',
                StudioFormat.compact(this.telemetry.materialisedCards), AppColor.TEXT_PRIMARY)
            }
            .width('100%')

            Row({ space: AppSize.GAP_S }) {
              this.telemetryTile('rows', StudioFormat.compact(this.telemetry.datasetSize),
                AppColor.TEXT_PRIMARY)
              this.telemetryTile('frozen', this.telemetry.frozenPanels.toString(),
                AppColor.TEXT_MUTED)
              this.telemetryTile('drift', StudioFormat.millis(this.telemetry.tickDriftMs),
                this.telemetry.tickDriftMs > 120 ? AppColor.DANGER : AppColor.TEXT_SECONDARY)
            }
            .width('100%')

            Text(`constructions avoided: ${StudioFormat.compact(this.telemetry.constructionsAvoided())}` +
              ` | peak drift ${StudioFormat.millis(this.telemetry.peakDriftMs)}` +
              ` | flush ${StudioFormat.millis(this.telemetry.flushCostMs)}`)
              .fontSize(AppFont.MICRO)
              .fontColor(AppColor.TEXT_MUTED)
              .maxLines(2)
              .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .inspectorCard()

          Column({ space: AppSize.GAP_S }) {
            this.sectionHeader('Freeze state', `${this.telemetry.frozenPanels}/${this.freezeConfigs.length} gated`)
            ForEach(this.freezeConfigs, (config: FreezeToggleConfig) => {
              FreezeStatusRow({ config: config })
            }, (config: FreezeToggleConfig) => config.key)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .inspectorCard()

          Column({ space: this.inspectorDense ? AppSize.GAP_S : AppSize.GAP_M }) {
            this.sectionHeader('State channels', `${this.studioMetrics.length} bindings`)
            ForEach(this.studioMetrics, (metric: StateMetricModel) => {
              MetricGaugeRow({
                metric: metric,
                dense: this.inspectorDense,
                onStep: this.onStepMetric
              })
            }, (metric: StateMetricModel) => metric.id)
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .inspectorCard()

          Column({ space: AppSize.GAP_S }) {
            Row({ space: AppSize.GAP_S }) {
              Text('Mutation journal')
                .inspectorText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
                .fontWeight(FontWeight.Medium)
              Text(`#${this.mutationTick}`)
                .inspectorText(AppColor.ACCENT, AppFont.MICRO)
                .layoutWeight(1)
              Button(this.showJournal ? 'Collapse' : 'Expand')
                .fontSize(AppFont.MICRO)
                .fontColor(AppColor.TEXT_SECONDARY)
                .backgroundColor(AppColor.SURFACE_SUNKEN)
                .height(22)
                .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S })
                .onClick(() => {
                  this.showJournal = !this.showJournal;
                })
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)

            Stack({ alignContent: Alignment.Center }) {
              TextInput({ placeholder: 'filter by channel, source or value', text: this.filter })
                .fontSize(AppFont.MICRO)
                .placeholderFont({ size: AppFont.MICRO })
                .placeholderColor(AppColor.TEXT_MUTED)
                .fontColor(AppColor.TEXT_PRIMARY)
                .backgroundColor(AppColor.SURFACE_SUNKEN)
                .height(30)
                .borderRadius(AppSize.RADIUS_S)
                .onChange((value: string) => {
                  this.filter = value;
                })

              Column()
                .width('100%')
                .height('100%')
                .borderRadius(AppSize.RADIUS_S)
                .border({ width: AppSize.BORDER_W, color: AppColor.alpha(AppColor.ACCENT, 0.22) })
                .hitTestBehavior(HitTestMode.None)
            }
            .width('100%')

            if (this.showJournal) {
              Column() {
                ForEach(this.journalRows(), (record: StateMutationRecord) => {
                  this.journalRow(record)
                }, (record: StateMutationRecord) => `mutation-${record.sequence}`)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)

              if (this.journalRows().length === 0) {
                Text('no mutations match the filter')
                  .inspectorText(AppColor.TEXT_MUTED, AppFont.MICRO)
                  .width('100%')
              }
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .inspectorCard()
        }
        .width('100%')
        .alignItems(HorizontalAlign.Start)
        .padding({ bottom: AppSize.GAP_L })
      }
      .layoutWeight(1)
      .width('100%')
      .align(Alignment.TopStart)
      .scrollBar(BarState.Auto)
    }
    .width(AppSize.INSPECTOR_WIDTH)
    .height('100%')
    .padding(AppSize.GAP_M)
    .backgroundColor(AppColor.SURFACE)
    .border({ width: { left: AppSize.BORDER_W }, color: { left: AppColor.BORDER } })
    .hitTestBehavior(HitTestMode.Default)
  }
}
