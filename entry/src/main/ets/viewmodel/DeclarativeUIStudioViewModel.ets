import { AppColor } from '../common/AppTheme';
import { StudioLog } from '../common/StudioLog';
import { LifecyclePhase, StateChannel } from '../model/ComponentStatusEnum';
import { FreezeToggleConfig, FreezeToggleFactory } from '../model/FreezeToggleConfig';
import { NestedDataItem, NestedDataSource } from '../model/NestedDataItem';
import { StateMetricModel } from '../model/StateMetricModel';
import {
  PanelTally,
  PerformanceMonitorService,
  TelemetrySnapshot
} from '../services/PerformanceMonitorService';
import { StateTrackerService } from '../services/StateTrackerService';

const TICK_INTERVAL_MS: number = 500;
const SEED_ROW_COUNT: number = 400;

export enum StudioDensity {
  COMPACT = 0,
  REGULAR = 1,
  COMFORTABLE = 2
}

@Observed
export class DeclarativeUIStudioViewModel {
  private static instance: DeclarativeUIStudioViewModel | null = null;

  readonly telemetry: TelemetrySnapshot;
  readonly dataSource: NestedDataSource = new NestedDataSource();
  readonly metrics: StateMetricModel[] = [];
  readonly freezeConfigs: FreezeToggleConfig[] = [];

  activeTab: number = 0;
  inspectorVisible: boolean = true;
  streaming: boolean = false;
  density: number = StudioDensity.REGULAR;
  selectedItemId: string = '';
  lastAction: string = 'studio ready';
  bootstrapped: boolean = false;

  private readonly tracker: StateTrackerService = StateTrackerService.getInstance();
  private readonly monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();
  private timerId: number = -1;
  private tickCount: number = 0;

  private constructor() {
    this.telemetry = this.monitor.view();
  }

  static shared(): DeclarativeUIStudioViewModel {
    if (DeclarativeUIStudioViewModel.instance === null) {
      const created: DeclarativeUIStudioViewModel = new DeclarativeUIStudioViewModel();
      created.bootstrap();
      DeclarativeUIStudioViewModel.instance = created;
    }
    return DeclarativeUIStudioViewModel.instance;
  }

  bootstrap(): void {
    if (this.bootstrapped) {
      return;
    }
    this.seedMetrics();
    this.seedFreezeConfigs();
    this.dataSource.seed(SEED_ROW_COUNT);
    this.monitor.flush(TICK_INTERVAL_MS, this.dataSource.totalCount(), this.frozenPanelCount(),
      this.tracker.total());
    this.bootstrapped = true;
    StudioLog.info('ViewModel', `bootstrapped with ${SEED_ROW_COUNT} rows`);
  }

  private seedMetrics(): void {
    this.metrics.push(new StateMetricModel('state-rebuild', '@State rebuilds', StateChannel.STATE,
      'Page-level rebuilds triggered by first-level property writes.', 12, 400));
    this.metrics.push(new StateMetricModel('prop-sync', '@Prop syncs', StateChannel.PROP,
      'One-way copies pushed into reusable cards on every parent build.', 8, 400));
    this.metrics.push(new StateMetricModel('link-writes', '@Link write-backs', StateChannel.LINK,
      'Two-way writes travelling from a child back up to the page.', 3, 200));
    this.metrics.push(new StateMetricModel('provide-fanout', '@Provide fan-out', StateChannel.PROVIDE,
      'Broadcasts pushed down the tree without prop drilling.', 5, 200));
    this.metrics.push(new StateMetricModel('consume-reads', '@Consume binds', StateChannel.CONSUME,
      'Descendants resolving the nearest matching @Provide key.', 5, 200));
    this.metrics.push(new StateMetricModel('objectlink-deep', '@ObjectLink deep updates',
      StateChannel.OBJECT_LINK, 'Nested @Observed property writes reaching a card.', 9, 600));
    this.metrics.push(new StateMetricModel('builderparam-slots', '@BuilderParam slots',
      StateChannel.BUILDER_PARAM, 'Slot closures re-evaluated inside their owner scope.', 4, 200));
    this.metrics.push(new StateMetricModel('storage-sync', 'AppStorage syncs', StateChannel.STORAGE,
      'Process-wide values mirrored into the page via @StorageProp.', 1, 60));
  }

  private seedFreezeConfigs(): void {
    const accents: string[] = [AppColor.ACCENT, AppColor.VIOLET, AppColor.SUCCESS, AppColor.WARNING];
    const defaults: FreezeToggleConfig[] = FreezeToggleFactory.createDefaults(accents);
    for (const config of defaults) {
      this.freezeConfigs.push(config);
    }
  }

  startStream(): void {
    if (this.timerId >= 0) {
      return;
    }
    this.streaming = true;
    this.timerId = setInterval(() => {
      this.onTick();
    }, TICK_INTERVAL_MS);
    this.note('telemetry stream started');
    this.record(StateChannel.STATE, 'StudioHeader', 'streaming', 'false', 'true');
  }

  stopStream(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    if (this.streaming) {
      this.record(StateChannel.STATE, 'StudioHeader', 'streaming', 'true', 'false');
    }
    this.streaming = false;
    this.note('telemetry stream paused');
  }

  toggleStream(): void {
    if (this.streaming) {
      this.stopStream();
    } else {
      this.startStream();
    }
  }

  private onTick(): void {
    this.tickCount += 1;

    const wave: number = (this.tickCount % 12) - 6;
    this.metricById('state-rebuild')?.bump(2 + Math.abs(wave));
    this.metricById('prop-sync')?.bump(1 + (this.tickCount % 3));
    this.metricById('objectlink-deep')?.bump(this.dataSource.pulse(64));
    this.metricById('consume-reads')?.bump(1);
    this.metricById('builderparam-slots')?.bump(this.tickCount % 2);

    this.monitor.flush(TICK_INTERVAL_MS, this.dataSource.totalCount(), this.frozenPanelCount(),
      this.tracker.total());

    if (this.tickCount % 4 === 0) {
      this.logHeartbeat();
    }
  }

  private logHeartbeat(): void {
    const panels: string[] = [];
    for (const config of this.freezeConfigs) {
      const tally: PanelTally = this.monitor.panelTally(config.key);
      panels.push(`${config.key}=${tally.renders}b/${tally.suppressed}s` +
        (config.frozen ? '(gated)' : ''));
    }
    StudioLog.info('Heartbeat',
      `tab=${this.activeTab} builds=${this.telemetry.buildCount}` +
      ` reuseHit=${this.telemetry.reuseHits} reuseMiss=${this.telemetry.reuseMisses}` +
      ` recycled=${this.telemetry.recycleEvents} live=${this.telemetry.materialisedCards}` +
      ` rows=${this.telemetry.datasetSize} drift=${this.telemetry.tickDriftMs}ms` +
      ` | ${panels.join(' ')}`);
  }

  selectTab(index: number): void {
    if (this.activeTab === index) {
      return;
    }
    const previous: number = this.activeTab;
    this.activeTab = index;
    this.record(StateChannel.STATE, 'StudioWorkspace', 'activeTab', previous.toString(),
      index.toString());
    this.note(`switched to workspace ${index}`);
  }

  toggleInspector(): void {
    this.inspectorVisible = !this.inspectorVisible;
    this.record(StateChannel.STATE, 'StudioWorkspace', 'inspectorVisible',
      (!this.inspectorVisible).toString(), this.inspectorVisible.toString());
  }

  setDensity(density: number): void {
    const next: number = Math.round(Math.max(0, Math.min(2, density)));
    if (next === this.density) {
      return;
    }
    const previous: number = this.density;
    this.density = next;
    this.record(StateChannel.PROP, 'ReusePipeline', 'density', previous.toString(), next.toString());
    this.metricById('prop-sync')?.bump(this.dataSource.totalCount() > 0 ? 12 : 0);
    this.note(`row density -> ${this.densityLabel()}`);
  }

  densityLabel(): string {
    switch (this.density) {
      case StudioDensity.COMPACT:
        return 'compact';
      case StudioDensity.COMFORTABLE:
        return 'comfortable';
      default:
        return 'regular';
    }
  }

  appendRows(count: number): void {
    const before: number = this.dataSource.totalCount();
    const after: number = this.dataSource.append(count);
    this.record(StateChannel.OBJECT_LINK, 'ReusePipeline', 'dataset', before.toString(),
      after.toString());
    this.note(`appended ${count} rows`);
  }

  trimRows(count: number): void {
    const before: number = this.dataSource.totalCount();
    const after: number = this.dataSource.trim(count);
    this.record(StateChannel.OBJECT_LINK, 'ReusePipeline', 'dataset', before.toString(),
      after.toString());
    this.note(`trimmed ${before - after} rows`);
  }

  rotateRows(): void {
    this.dataSource.rotate(24);
    this.record(StateChannel.OBJECT_LINK, 'ReusePipeline', 'rotate', 'head', 'tail');
    this.note('rotated 24 rows through the recycle pool');
  }

  noteCardLifecycle(itemId: string, phase: LifecyclePhase): void {
    const item: NestedDataItem | undefined = this.dataSource.find(itemId);
    if (item === undefined) {
      return;
    }
    switch (phase) {
      case LifecyclePhase.ABOUT_TO_APPEAR:
        item.markMounted();
        break;
      case LifecyclePhase.ABOUT_TO_REUSE:
        item.markReused();
        break;
      case LifecyclePhase.ABOUT_TO_RECYCLE:
        item.markRecycled();
        break;
      case LifecyclePhase.ABOUT_TO_DISAPPEAR:
        item.markDisposed();
        break;
      default:
        break;
    }
  }

  selectRow(item: NestedDataItem): void {
    const selected: boolean = item.toggleSelection();
    this.selectedItemId = selected ? item.id : '';
    this.record(StateChannel.OBJECT_LINK, item.id, 'selected', (!selected).toString(),
      selected.toString());
  }

  pulseRowBadge(item: NestedDataItem): void {
    const previous: number = item.badge.score;
    item.badge.bump(9);
    this.record(StateChannel.OBJECT_LINK, `${item.id}.badge`, 'score', previous.toString(),
      item.badge.score.toString());
    this.metricById('objectlink-deep')?.bump(1);
  }

  toggleFreeze(key: string): void {
    const config: FreezeToggleConfig | undefined = this.freezeConfigById(key);
    if (config === undefined) {
      return;
    }
    const previous: boolean = config.frozen;
    config.toggle();
    this.record(StateChannel.OBJECT_LINK, config.label, 'frozen', previous.toString(),
      config.frozen.toString());
    this.note(`${config.label} -> ${config.statusLabel()}`);
  }

  setAllFrozen(frozen: boolean): void {
    let changed: number = 0;
    for (const config of this.freezeConfigs) {
      if (config.setFrozen(frozen)) {
        changed += 1;
      }
    }
    if (changed > 0) {
      this.record(StateChannel.PROVIDE, 'FreezeConsole', 'freezeAll', (!frozen).toString(),
        frozen.toString());
      this.note(`${changed} panel(s) -> ${frozen ? 'FROZEN' : 'LIVE'}`);
    }
  }

  mutateMetric(id: string, delta: number): void {
    const metric: StateMetricModel | undefined = this.metricById(id);
    if (metric === undefined) {
      return;
    }
    const previous: number = metric.value;
    metric.bump(delta);
    this.record(metric.channel, 'StateGraph', metric.id, previous.toString(),
      metric.value.toString());
  }

  resetAll(): void {
    this.stopStream();
    for (const metric of this.metrics) {
      metric.reset();
    }
    this.dataSource.seed(SEED_ROW_COUNT);
    this.monitor.reset();
    this.tracker.reset();
    this.tickCount = 0;
    this.selectedItemId = '';
    this.density = StudioDensity.REGULAR;
    this.note('studio reset');
  }

  metricById(id: string): StateMetricModel | undefined {
    for (const metric of this.metrics) {
      if (metric.id === id) {
        return metric;
      }
    }
    return undefined;
  }

  freezeConfigById(key: string): FreezeToggleConfig | undefined {
    for (const config of this.freezeConfigs) {
      if (config.key === key) {
        return config;
      }
    }
    return undefined;
  }

  frozenPanelCount(): number {
    let total: number = 0;
    for (const config of this.freezeConfigs) {
      if (config.frozen) {
        total += 1;
      }
    }
    return total;
  }

  tickIntervalMs(): number {
    return TICK_INTERVAL_MS;
  }

  record(channel: StateChannel, source: string, property: string, previous: string,
         current: string): void {
    this.tracker.record(channel, source, property, previous, current);
  }

  private note(message: string): void {
    this.lastAction = message;
    StudioLog.info('ViewModel', message);
  }

  dispose(): void {
    this.stopStream();
    StudioLog.info('ViewModel', 'disposed');
  }
}
