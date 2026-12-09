import { describe, it, expect } from '@ohos/hypium';
import { LifecyclePhase, MetricSeverity, StateChannel } from '../main/ets/model/ComponentStatusEnum';
import { NestedDataItem, NestedDataSource, NestedMetricBadge } from '../main/ets/model/NestedDataItem';
import { StateMetricModel } from '../main/ets/model/StateMetricModel';
import { FreezeToggleConfig } from '../main/ets/model/FreezeToggleConfig';
import { PerformanceMonitorService } from '../main/ets/services/PerformanceMonitorService';
import { StateTrackerService } from '../main/ets/services/StateTrackerService';
import { DeclarativeUIStudioViewModel } from '../main/ets/viewmodel/DeclarativeUIStudioViewModel';

export default function studioLogicTest() {
  describe('studioLogicTest', () => {

    it('apply() re-assigns the sample array so @ObjectLink observers fire', 0, () => {
      const metric: StateMetricModel = new StateMetricModel(
        'm', 'metric', StateChannel.STATE, 'desc', 10, 100);
      const before: number[] = metric.samples;
      metric.apply(20);
      expect(metric.samples === before).assertFalse();
      expect(metric.value).assertEqual(20);
      expect(metric.delta).assertEqual(10);
    });

    it('the sample window stays bounded under sustained streaming', 0, () => {
      const metric: StateMetricModel = new StateMetricModel(
        'm', 'metric', StateChannel.STATE, 'desc', 0, 1000);
      for (let step = 0; step < 400; step++) {
        metric.bump(1);
      }
      expect(metric.samples.length <= 28).assertTrue();
      expect(metric.value).assertEqual(400);
    });

    it('values clamp to [0, ceiling] and escalate severity', 0, () => {
      const metric: StateMetricModel = new StateMetricModel(
        'm', 'metric', StateChannel.STATE, 'desc', 0, 100);
      metric.apply(-50);
      expect(metric.value).assertEqual(0);
      expect(metric.severity).assertEqual(MetricSeverity.INFO);
      metric.apply(500);
      expect(metric.value).assertEqual(100);
      expect(metric.severity).assertEqual(MetricSeverity.CRITICAL);
      expect(metric.ratio()).assertEqual(1);
    });

    it('find() resolves by id after a rotation, not by position', 0, () => {
      const source: NestedDataSource = new NestedDataSource();
      source.seed(50);
      const first: NestedDataItem = source.getData(0);
      source.rotate(24);
      const found: NestedDataItem | undefined = source.find(first.id);
      expect(found !== undefined).assertTrue();
      expect(source.getData(0).id === first.id).assertFalse();
      expect(source.totalCount()).assertEqual(50);
    });

    it('append/trim keep totalCount and the id index in agreement', 0, () => {
      const source: NestedDataSource = new NestedDataSource();
      source.seed(20);
      expect(source.append(10)).assertEqual(30);
      const tail: NestedDataItem = source.getData(29);
      expect(source.find(tail.id) !== undefined).assertTrue();
      expect(source.trim(10)).assertEqual(20);
      expect(source.find(tail.id) === undefined).assertTrue();
    });

    it('pulse() deep-mutates the nested @Observed badge', 0, () => {
      const source: NestedDataSource = new NestedDataSource();
      source.seed(10);
      const before: number = source.getData(0).badge.pulses;
      const touched: number = source.pulse(1);
      expect(touched).assertEqual(10);
      expect(source.getData(0).badge.pulses).assertEqual(before + 1);
    });

    it('reseatBadge() swaps the nested object identity', 0, () => {
      const source: NestedDataSource = new NestedDataSource();
      source.seed(4);
      const item: NestedDataItem = source.getData(0);
      const original: NestedMetricBadge = item.badge;
      item.reseatBadge();
      expect(item.badge === original).assertFalse();
    });

    it('the journal stays bounded and reports newest first', 0, () => {
      const tracker: StateTrackerService = StateTrackerService.getInstance();
      tracker.reset();
      for (let step = 0; step < 300; step++) {
        tracker.record(StateChannel.STATE, 'src', 'prop', step.toString(), (step + 1).toString());
      }
      expect(tracker.total()).assertEqual(300);
      expect(tracker.size() <= 160).assertTrue();
      expect(tracker.latest(5)[0].sequence).assertEqual(300);
      expect(tracker.counterOf(StateChannel.STATE)).assertEqual(300);
      tracker.reset();
    });

    it('subscribers receive each record and detach cleanly', 0, () => {
      const tracker: StateTrackerService = StateTrackerService.getInstance();
      tracker.reset();
      let seen: number = 0;
      const token: number = tracker.subscribe(() => {
        seen += 1;
      });
      tracker.record(StateChannel.LINK, 'src', 'prop', 'a', 'b');
      tracker.record(StateChannel.LINK, 'src', 'prop', 'b', 'c');
      expect(seen).assertEqual(2);
      tracker.unsubscribe(token);
      tracker.record(StateChannel.LINK, 'src', 'prop', 'c', 'd');
      expect(seen).assertEqual(2);
      tracker.reset();
    });

    it('the filter matches channel, signature and value', 0, () => {
      const tracker: StateTrackerService = StateTrackerService.getInstance();
      tracker.reset();
      tracker.record(StateChannel.OBJECT_LINK, 'node-1', 'weight', '10', '27');
      tracker.record(StateChannel.STATE, 'Workspace', 'activeTab', '0', '2');
      expect(tracker.latestFiltered(10, 'objectlink').length).assertEqual(1);
      expect(tracker.latestFiltered(10, 'activetab').length).assertEqual(1);
      expect(tracker.latestFiltered(10, 'nothing-here').length).assertEqual(0);
      expect(tracker.latestFiltered(10, '').length).assertEqual(2);
      tracker.reset();
    });

    it('hot-path counters only reach the observed snapshot on flush', 0, () => {
      const monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();
      monitor.reset();
      for (let step = 0; step < 500; step++) {
        monitor.markBuild();
        monitor.markReuseHit();
      }
      monitor.markReuseMiss();
      expect(monitor.view().buildCount).assertEqual(0);

      monitor.flush(500, 400, 2, 12);
      expect(monitor.view().buildCount).assertEqual(500);
      expect(monitor.view().reuseHits).assertEqual(500);
      expect(monitor.view().datasetSize).assertEqual(400);
      expect(monitor.view().frozenPanels).assertEqual(2);
      expect(monitor.view().mutationCount).assertEqual(12);
      expect(monitor.view().reuseHitRate() > 0.99).assertTrue();
      monitor.reset();
    });

    it('per-panel tallies are readable without an observation edge', 0, () => {
      const monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();
      monitor.reset();
      expect(monitor.panelTally('missing').renders).assertEqual(0);
      monitor.notePanel('layout-tree', 40, 10);
      expect(monitor.panelTally('layout-tree').renders).assertEqual(40);
      expect(monitor.panelTally('layout-tree').suppressed).assertEqual(10);
      expect(monitor.panelTally('layout-tree').savingsRatio()).assertEqual(0.2);
      monitor.reset();
    });

    it('shared() bootstraps before any binding can observe it', 0, () => {
      const vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
      expect(vm.bootstrapped).assertTrue();
      expect(vm.metrics.length).assertEqual(8);
      expect(vm.freezeConfigs.length).assertEqual(4);
      expect(vm.dataSource.totalCount()).assertEqual(400);
      expect(DeclarativeUIStudioViewModel.shared() === vm).assertTrue();
    });

    it('collection identity is stable across a full reset', 0, () => {
      const vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
      const metrics: StateMetricModel[] = vm.metrics;
      const configs: FreezeToggleConfig[] = vm.freezeConfigs;
      const source: NestedDataSource = vm.dataSource;
      vm.resetAll();
      expect(vm.metrics === metrics).assertTrue();
      expect(vm.freezeConfigs === configs).assertTrue();
      expect(vm.dataSource === source).assertTrue();
      expect(vm.dataSource.totalCount()).assertEqual(400);
    });

    it('freeze toggles are counted and reported', 0, () => {
      const vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
      vm.setAllFrozen(false);
      expect(vm.frozenPanelCount()).assertEqual(0);
      vm.setAllFrozen(true);
      expect(vm.frozenPanelCount()).assertEqual(4);
      vm.toggleFreeze('layout-tree');
      expect(vm.frozenPanelCount()).assertEqual(3);
      expect(vm.freezeConfigById('layout-tree')?.frozen).assertFalse();
      expect(vm.freezeConfigById('does-not-exist') === undefined).assertTrue();
      vm.setAllFrozen(false);
    });

    it('density changes clamp and journal a @Prop mutation', 0, () => {
      const vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
      vm.setDensity(0);
      expect(vm.densityLabel()).assertEqual('compact');
      vm.setDensity(99);
      expect(vm.density).assertEqual(2);
      expect(vm.densityLabel()).assertEqual('comfortable');
      vm.setDensity(1);
      expect(vm.densityLabel()).assertEqual('regular');
    });

    it('card lifecycle reports land on the right row and ignore stale ids', 0, () => {
      const vm: DeclarativeUIStudioViewModel = DeclarativeUIStudioViewModel.shared();
      const item: NestedDataItem = vm.dataSource.getData(0);
      const before: number = item.reuseCount;
      vm.noteCardLifecycle(item.id, LifecyclePhase.ABOUT_TO_REUSE);
      expect(item.reuseCount).assertEqual(before + 1);
      vm.noteCardLifecycle('node-does-not-exist', LifecyclePhase.ABOUT_TO_REUSE);
    });
  });
}
