import { AppColor, AppFont, AppMotion, AppSize } from '../common/AppTheme';
import { StudioFormat, StudioLog } from '../common/StudioLog';
import { LifecyclePhase, StateChannel, StudioPalette } from '../model/ComponentStatusEnum';
import { FreezeToggleConfig } from '../model/FreezeToggleConfig';
import { NestedDataItem } from '../model/NestedDataItem';
import { StateMetricModel, StateMutationRecord } from '../model/StateMetricModel';
import { TelemetrySnapshot } from '../services/PerformanceMonitorService';
import { StateTrackerService } from '../services/StateTrackerService';
import { DeclarativeUIStudioViewModel } from '../viewmodel/DeclarativeUIStudioViewModel';
import { CardLifecycleReporter, ReusableCardItem } from '../components/ReusableCardItem';
import { ExtensionShowcaseGrid } from '../components/ExtensionShowcaseGrid';
import { FreezeableContainer } from '../components/FreezeableContainer';
import { MetricGaugeRow, StateInspectorPane } from '../components/StateInspectorPane';
import { LinkProbePanel, NestedObservationNode } from '../components/StateGraphPanels';
import { RailEntry, StudioTabChip, StudioWorkspace, WORKSPACES } from '../components/WorkspaceNav';

const PULSE_INTERVAL_MS: number = 400;
const LIST_CACHED_COUNT: number = 6;
const INSPECTOR_MIN_VP: number = 1180;
const RAIL_MIN_VP: number = 900;

@Extend(Text)
function studioText(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Styles
function toolbarShell() {
  .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M, top: AppSize.GAP_S, bottom: AppSize.GAP_S })
  .backgroundColor(AppColor.SURFACE_RAISED)
  .borderRadius(AppSize.RADIUS_M)
  .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
}

@Builder
function toolButton(label: string, tint: string, action: () => void) {
  Button(label)
    .fontSize(AppFont.CAPTION)
    .fontColor(tint)
    .backgroundColor(AppColor.SURFACE_SUNKEN)
    .height(30)
    .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M })
    .onClick(action)
}

@Entry
@Component
struct Index {
  @State vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
  @State studioPulse: number = 0;

  @Provide('studioTelemetry') telemetry: TelemetrySnapshot =
    DeclarativeUIStudioViewModel.shared().telemetry;
  @Provide('studioMetrics') studioMetrics: StateMetricModel[] =
    DeclarativeUIStudioViewModel.shared().metrics;
  @Provide('freezeConfigs') freezeConfigs: FreezeToggleConfig[] =
    DeclarativeUIStudioViewModel.shared().freezeConfigs;
  @Provide('mutationTick') mutationTick: number = 0;
  @Provide('inspectorDense') inspectorDense: boolean = false;

  @StorageProp('studioBootTime') bootTime: number = 0;

  @State private viewportWidthVp: number = 0;

  private readonly tabsController: TabsController = new TabsController();
  private readonly tracker: StateTrackerService = StateTrackerService.getInstance();
  private journalToken: number = -1;
  private pulseTimer: number = -1;

  private readonly reportLifecycle: CardLifecycleReporter =
    (itemId: string, phase: LifecyclePhase): void => {
      this.vm.noteCardLifecycle(itemId, phase);
    };
  private readonly handleSelect: (item: NestedDataItem) => void =
    (item: NestedDataItem): void => {
      this.vm.selectRow(item);
    };
  private readonly handlePulse: (item: NestedDataItem) => void =
    (item: NestedDataItem): void => {
      this.vm.pulseRowBadge(item);
    };
  private readonly handleFreezeToggle: (key: string) => void =
    (key: string): void => {
      this.vm.toggleFreeze(key);
    };
  private readonly handleMetricStep: (id: string, delta: number) => void =
    (id: string, delta: number): void => {
      this.vm.mutateMetric(id, delta);
    };
  private readonly handleWorkspacePick: (index: number) => void =
    (index: number): void => {
      this.vm.selectTab(index);
    };

  aboutToAppear(): void {
    this.journalToken = this.tracker.subscribe((record: StateMutationRecord): void => {
      this.mutationTick = record.sequence;
    });

    this.pulseTimer = setInterval(() => {
      if (this.vm.streaming) {
        this.studioPulse += 1;
      }
    }, PULSE_INTERVAL_MS);

    this.vm.record(StateChannel.STORAGE, 'EntryAbility', 'studioBootTime', '0',
      this.bootTime.toString());
    StudioLog.info('Index', 'workspace mounted');
  }

  aboutToDisappear(): void {
    if (this.journalToken >= 0) {
      this.tracker.unsubscribe(this.journalToken);
      this.journalToken = -1;
    }
    if (this.pulseTimer >= 0) {
      clearInterval(this.pulseTimer);
      this.pulseTimer = -1;
    }
    this.vm.dispose();
    StudioLog.info('Index', 'workspace disposed');
  }

  private static lengthToVp(value: Length): number {
    return typeof value === 'number' ? value : 0;
  }

  private showInspector(): boolean {
    return this.vm.inspectorVisible &&
      (this.viewportWidthVp === 0 || this.viewportWidthVp >= INSPECTOR_MIN_VP);
  }

  private showRail(): boolean {
    return this.viewportWidthVp === 0 || this.viewportWidthVp >= RAIL_MIN_VP;
  }

  private activeWorkspace(): StudioWorkspace {
    const index: number = Math.max(0, Math.min(WORKSPACES.length - 1, this.vm.activeTab));
    return WORKSPACES[index];
  }

  @Builder
  telemetryChip(label: string, value: string, tint: string): void {
    Row({ space: AppSize.GAP_XS }) {
      Column()
        .width(6)
        .height(6)
        .borderRadius(AppSize.RADIUS_PILL)
        .backgroundColor(tint)
      Text(value)
        .studioText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
      Text(label)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S, top: 4, bottom: 4 })
    .borderRadius(AppSize.RADIUS_S)
    .backgroundColor(AppColor.SURFACE_RAISED)
    .alignItems(VerticalAlign.Center)
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  studioHeader(): void {
    Row({ space: AppSize.GAP_M }) {
      Column({ space: 1 }) {
        Text('Declarative UI Studio')
          .studioText(AppColor.TEXT_PRIMARY, AppFont.DISPLAY)
          .fontWeight(FontWeight.Medium)
        Text('ArkUI composition, recycling, freezing and state engineering on HarmonyOS PC')
          .studioText(AppColor.TEXT_MUTED, AppFont.CAPTION)
      }
      .alignItems(HorizontalAlign.Start)

      Blank()

      Row({ space: AppSize.GAP_S }) {
        this.telemetryChip('builds', StudioFormat.compact(this.telemetry.buildCount),
          AppColor.ACCENT)
        this.telemetryChip('reuse', StudioFormat.percent(this.telemetry.reuseHitRate()),
          AppColor.SUCCESS)
        this.telemetryChip('frozen', this.telemetry.frozenPanels.toString(), AppColor.VIOLET)
        this.telemetryChip('rows', StudioFormat.compact(this.telemetry.datasetSize),
          AppColor.WARNING)
      }
      .alignItems(VerticalAlign.Center)

      Row({ space: AppSize.GAP_S }) {
        toolButton(this.vm.streaming ? 'Pause stream' : 'Start stream',
          this.vm.streaming ? AppColor.WARNING : AppColor.SUCCESS, () => {
            this.vm.toggleStream();
          })
        toolButton('Reset', AppColor.TEXT_SECONDARY, () => {
          this.vm.resetAll();
          this.studioPulse = 0;
        })
        toolButton(this.vm.inspectorVisible ? 'Hide inspector' : 'Show inspector',
          AppColor.ACCENT, () => {
            this.vm.toggleInspector();
          })
      }
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .height(AppSize.HEADER_HEIGHT)
    .padding({ left: AppSize.GAP_L, right: AppSize.GAP_L })
    .backgroundColor(AppColor.SURFACE)
    .border({ width: { bottom: AppSize.BORDER_W }, color: { bottom: AppColor.BORDER } })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  navigationRail(): void {
    Column({ space: AppSize.GAP_S }) {
      Text('WORKSPACES')
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
        .width('100%')

      ForEach(WORKSPACES, (workspace: StudioWorkspace, index: number) => {
        RailEntry({
          title: workspace.title,
          caption: workspace.caption,
          active: this.vm.activeTab === index,
          accent: workspace.accent,
          index: index,
          onPick: this.handleWorkspacePick
        })
      }, (workspace: StudioWorkspace) => workspace.key)

      Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)

      Text('SESSION')
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
        .width('100%')

      Column({ space: AppSize.GAP_XS }) {
        Text(`uptime ${this.telemetry.uptimeLabel()}`)
          .studioText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .width('100%')
        Text(`density ${this.vm.densityLabel()}`)
          .studioText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .width('100%')
        Text(`mutations ${this.mutationTick}`)
          .studioText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .width('100%')
        Text(`booted ${this.bootTime > 0 ? StudioFormat.clock(this.bootTime) : 'n/a'}`)
          .studioText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Blank()

      Text(this.vm.lastAction)
        .fontSize(AppFont.MICRO)
        .fontColor(AppColor.TEXT_MUTED)
        .maxLines(3)
        .width('100%')
    }
    .width(AppSize.RAIL_WIDTH)
    .height('100%')
    .padding(AppSize.GAP_M)
    .alignItems(HorizontalAlign.Start)
    .backgroundColor(AppColor.SURFACE)
    .border({ width: { right: AppSize.BORDER_W }, color: { right: AppColor.BORDER } })
  }

  @Builder
  workspaceStrip(): void {
    Row({ space: AppSize.GAP_S }) {
      ForEach(WORKSPACES, (workspace: StudioWorkspace, index: number) => {
        StudioTabChip({
          title: workspace.title,
          caption: workspace.caption,
          active: this.vm.activeTab === index,
          accent: workspace.accent,
          index: index,
          onPick: this.handleWorkspacePick
        })
      }, (workspace: StudioWorkspace) => `chip-${workspace.key}`)

      Blank()

      Text(this.activeWorkspace().caption)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .width('100%')
    .height(AppSize.TAB_STRIP_HEIGHT)
    .padding({ left: AppSize.GAP_L, right: AppSize.GAP_L })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  statusBar(): void {
    Row({ space: AppSize.GAP_M }) {
      Text(`ArkTS | Stage Model | 2in1`)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
      Text(`tick ${this.telemetry.tickIntervalMs}ms (drift ${StudioFormat.millis(this.telemetry.tickDriftMs)})`)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
      Text(`pool hits ${StudioFormat.compact(this.telemetry.reuseHits)} / misses ${StudioFormat.compact(this.telemetry.reuseMisses)}`)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
      Blank()
      Text(`pulse ${this.studioPulse}`)
        .studioText(AppColor.VIOLET, AppFont.MICRO)
      Text(this.vm.streaming ? 'STREAMING' : 'IDLE')
        .studioText(this.vm.streaming ? AppColor.SUCCESS : AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .width('100%')
    .height(AppSize.STATUS_BAR_HEIGHT)
    .padding({ left: AppSize.GAP_L, right: AppSize.GAP_L })
    .backgroundColor(AppColor.SURFACE_SUNKEN)
    .border({ width: { top: AppSize.BORDER_W }, color: { top: AppColor.BORDER } })
    .alignItems(VerticalAlign.Center)
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  syntaxLabPane(): void {
    Scroll() {
      Column({ space: AppSize.GAP_M }) {
        Text('Declarative composition and component extension')
          .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
          .width('100%')
        Text('Every tile is backed by the corresponding construct in this codebase. ' +
          'The detail panel below is a DynamicSlotWrapper with three @BuilderParam slots ' +
          'injected from this component.')
          .fontSize(AppFont.CAPTION)
          .fontColor(AppColor.TEXT_SECONDARY)
          .maxLines(2)
          .width('100%')

        ExtensionShowcaseGrid({
          onInspect: (tileId: string): void => {
            this.vm.record(StateChannel.STATE, 'SyntaxLab', 'focusedTile', '-', tileId);
          }
        })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(AppSize.GAP_L)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Auto)
  }

  @Builder
  pipelineToolbar(): void {
    Row({ space: AppSize.GAP_S }) {
      Text(`${this.telemetry.datasetSize} rows`)
        .studioText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
      Text(`| ${this.telemetry.materialisedCards} materialised`)
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
      Text(`| hit rate ${StudioFormat.percent(this.telemetry.reuseHitRate())}`)
        .studioText(AppColor.SUCCESS, AppFont.MICRO)
      Text(`| ${StudioFormat.compact(this.telemetry.constructionsAvoided())} constructions avoided`)
        .studioText(AppColor.ACCENT, AppFont.MICRO)

      Blank()

      Text('density')
        .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
      Slider({
        value: this.vm.density,
        min: 0,
        max: 2,
        step: 1,
        style: SliderStyle.InSet
      })
        .width(110)
        .selectedColor(AppColor.ACCENT)
        .trackColor(AppColor.SURFACE_SUNKEN)
        .onChange((value: number) => {
          this.vm.setDensity(value);
        })

      toolButton('+50 rows', AppColor.SUCCESS, () => {
        this.vm.appendRows(50);
      })
      toolButton('-50 rows', AppColor.WARNING, () => {
        this.vm.trimRows(50);
      })
      toolButton('Rotate 24', AppColor.VIOLET, () => {
        this.vm.rotateRows();
      })
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
    .toolbarShell()
  }

  @Builder
  reusePipelinePane(): void {
    Column({ space: AppSize.GAP_M }) {
      this.pipelineToolbar()

      List({ space: AppSize.GAP_S }) {
        LazyForEach(this.vm.dataSource, (item: NestedDataItem, index: number) => {
          ListItem() {
            ReusableCardItem({
              item: item,
              rowIndex: index,
              itemId: item.id,
              density: this.vm.density,
              accent: AppColor.ACCENT,
              onSelect: this.handleSelect,
              onPulse: this.handlePulse,
              onLifecycle: this.reportLifecycle
            })
              .reuseId(`studio-card-${this.vm.density}`)
          }
        }, (item: NestedDataItem) => item.id)
      }
      .width('100%')
      .layoutWeight(1)
      .cachedCount(LIST_CACHED_COUNT)
      .scrollBar(BarState.Auto)
      .divider({ strokeWidth: 0 })
    }
    .width('100%')
    .height('100%')
    .padding(AppSize.GAP_L)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  freezeConsolePane(): void {
    Scroll() {
      Column({ space: AppSize.GAP_M }) {
        Row({ space: AppSize.GAP_S }) {
          Column({ space: 2 }) {
            Text('Component freezing')
              .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            Text('Switch to another workspace, wait, then come back: the build counters ' +
              'below advance by ONE, not by the number of pulses that elapsed.')
              .fontSize(AppFont.CAPTION)
              .fontColor(AppColor.TEXT_SECONDARY)
              .maxLines(2)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          toolButton('Freeze all', AppColor.VIOLET, () => {
            this.vm.setAllFrozen(true);
          })
          toolButton('Thaw all', AppColor.SUCCESS, () => {
            this.vm.setAllFrozen(false);
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.Start }) {
          ForEach(this.freezeConfigs, (config: FreezeToggleConfig) => {
            Column() {
              FreezeableContainer({
                config: config,
                pulse: $studioPulse,
                paneWidth: 316,
                onToggle: this.handleFreezeToggle,
                onResetPulse: (): void => {
                  this.vm.record(StateChannel.LINK, 'FreezeConsole', 'studioPulse', 'n', '0');
                }
              }) {
                Column({ space: 2 }) {
                  Text(`page density: ${this.vm.densityLabel()}`)
                    .studioText(AppColor.TEXT_SECONDARY, AppFont.MICRO)
                  Text(`stream: ${this.vm.streaming ? 'on' : 'off'}`)
                    .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
                }
                .alignItems(HorizontalAlign.Start)
                .width('100%')
              }
            }
            .margin(AppSize.GAP_S)
          }, (config: FreezeToggleConfig) => config.key)
        }
        .width('100%')
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)
      .padding(AppSize.GAP_L)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Auto)
  }

  @Builder
  stateGraphPane(): void {
    Scroll() {
      Row({ space: AppSize.GAP_M }) {
        Column({ space: AppSize.GAP_M }) {
          Text('State channels')
            .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            .width('100%')
          Text('Each gauge binds ONE @Observed model through @ObjectLink, so a write ' +
            'repaints one row instead of the pane.')
            .fontSize(AppFont.MICRO)
            .fontColor(AppColor.TEXT_SECONDARY)
            .maxLines(2)
            .width('100%')

          ForEach(this.studioMetrics, (metric: StateMetricModel) => {
            Column({ space: AppSize.GAP_XS }) {
              MetricGaugeRow({
                metric: metric,
                dense: false,
                onStep: this.handleMetricStep
              })
              Text(StudioPalette.depthHintForChannel(metric.channel))
                .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
                .width('100%')
            }
            .width('100%')
            .padding(AppSize.GAP_S)
            .borderRadius(AppSize.RADIUS_S)
            .backgroundColor(AppColor.SURFACE_RAISED)
          }, (metric: StateMetricModel) => `graph-${metric.id}`)
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Column({ space: AppSize.GAP_M }) {
          Text('Two-way binding')
            .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            .width('100%')
          LinkProbePanel({
            pulse: $studioPulse,
            streaming: this.vm.streaming,
            onNote: (previous: number, current: number): void => {
              this.vm.record(StateChannel.LINK, 'StateGraph', 'studioPulse',
                previous.toString(), current.toString());
            }
          })

          Text('Broadcast')
            .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            .width('100%')
          Column({ space: AppSize.GAP_S }) {
            Text('@Provide keys published by this page')
              .studioText(AppColor.TEXT_MUTED, AppFont.MICRO)
              .width('100%')
            Text('studioTelemetry -> TelemetrySnapshot')
              .studioText(AppColor.ACCENT, AppFont.MICRO)
              .width('100%')
            Text('studioMetrics -> StateMetricModel[]')
              .studioText(AppColor.ACCENT, AppFont.MICRO)
              .width('100%')
            Text('freezeConfigs -> FreezeToggleConfig[]')
              .studioText(AppColor.ACCENT, AppFont.MICRO)
              .width('100%')
            Text('mutationTick -> number')
              .studioText(AppColor.ACCENT, AppFont.MICRO)
              .width('100%')
            Text('inspectorDense -> boolean (written from BOTH ends)')
              .studioText(AppColor.WARNING, AppFont.MICRO)
              .width('100%')
            Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)
            Text(`inspectorDense is currently ${this.inspectorDense ? 'dense' : 'roomy'} - ` +
              'toggled from the Syntax Lab or the inspector, both @Consume sites.')
              .fontSize(AppFont.MICRO)
              .fontColor(AppColor.TEXT_SECONDARY)
              .maxLines(3)
              .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(AppSize.GAP_L)
          .backgroundColor(AppColor.SURFACE)
          .borderRadius(AppSize.RADIUS_L)
          .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
        }
        .width(320)
        .alignItems(HorizontalAlign.Start)

        Column({ space: AppSize.GAP_M }) {
          Text('Nested observation')
            .studioText(AppColor.TEXT_PRIMARY, AppFont.TITLE)
            .width('100%')
          Text('ArkUI V1 observes ONE property level per binding. Level 2 needs its own ' +
            '@ObjectLink component - which also confines the repaint to that component.')
            .fontSize(AppFont.MICRO)
            .fontColor(AppColor.TEXT_SECONDARY)
            .maxLines(3)
            .width('100%')

          ForEach(this.vm.dataSource.head(3), (item: NestedDataItem) => {
            NestedObservationNode({
              item: item,
              onNote: (channel: StateChannel, source: string, property: string,
                       previous: string, current: string): void => {
                this.vm.record(channel, source, property, previous, current);
              }
            })
          }, (item: NestedDataItem) => `nested-${item.id}`)
        }
        .width(360)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
      .padding(AppSize.GAP_L)
    }
    .width('100%')
    .height('100%')
    .align(Alignment.TopStart)
    .scrollBar(BarState.Auto)
  }

  build() {
    Column() {
      this.studioHeader()

      Row() {
        if (this.showRail()) {
          this.navigationRail()
        }

        Column() {
          this.workspaceStrip()

          Tabs({
            barPosition: BarPosition.Start,
            index: this.vm.activeTab,
            controller: this.tabsController
          }) {
            TabContent() {
              this.syntaxLabPane()
            }
            TabContent() {
              this.reusePipelinePane()
            }
            TabContent() {
              this.freezeConsolePane()
            }
            TabContent() {
              this.stateGraphPane()
            }
          }
          .barHeight(0)
          .scrollable(false)
          .animationDuration(AppMotion.BASE)
          .layoutWeight(1)
          .width('100%')
          .onChange((index: number) => {
            this.vm.selectTab(index);
          })
        }
        .layoutWeight(1)
        .height('100%')

        if (this.showInspector()) {
          StateInspectorPane({
            onDismiss: (): void => {
              this.vm.toggleInspector();
            },
            onStepMetric: this.handleMetricStep
          })
        }
      }
      .width('100%')
      .layoutWeight(1)
      .alignItems(VerticalAlign.Top)

      this.statusBar()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColor.BACKDROP)
    .onAreaChange((_oldArea: Area, newArea: Area) => {
      const measured: number = Index.lengthToVp(newArea.width);
      const rounded: number = Math.round(measured);
      if (rounded !== this.viewportWidthVp) {
        this.viewportWidthVp = rounded;
      }
    })
  }
}
