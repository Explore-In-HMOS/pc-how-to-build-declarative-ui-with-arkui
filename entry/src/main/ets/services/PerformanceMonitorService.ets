import { StudioLog } from '../common/StudioLog';

@Observed
export class TelemetrySnapshot {
  buildCount: number = 0;
  reuseHits: number = 0;
  reuseMisses: number = 0;
  recycleEvents: number = 0;
  disposeEvents: number = 0;
  frozenPanels: number = 0;
  suppressedRenders: number = 0;
  materialisedCards: number = 0;
  datasetSize: number = 0;
  mutationCount: number = 0;
  tickIntervalMs: number = 0;
  tickDriftMs: number = 0;
  peakDriftMs: number = 0;
  flushCostMs: number = 0;
  uptimeMs: number = 0;

  reuseHitRate(): number {
    const total: number = this.reuseHits + this.reuseMisses;
    return total === 0 ? 0 : this.reuseHits / total;
  }

  constructionsAvoided(): number {
    return this.reuseHits;
  }

  uptimeLabel(): string {
    const seconds: number = Math.floor(this.uptimeMs / 1000);
    const mm: string = Math.floor(seconds / 60).toString().padStart(2, '0');
    const ss: string = (seconds % 60).toString().padStart(2, '0');
    return `${mm}:${ss}`;
  }
}

export class PanelTally {
  renders: number = 0;
  suppressed: number = 0;

  savingsRatio(): number {
    const total: number = this.renders + this.suppressed;
    return total === 0 ? 0 : this.suppressed / total;
  }
}

export class PerformanceMonitorService {
  private static instance: PerformanceMonitorService | null = null;

  private readonly snapshot: TelemetrySnapshot = new TelemetrySnapshot();
  private readonly startedAt: number = Date.now();

  private builds: number = 0;
  private reuseHits: number = 0;
  private reuseMisses: number = 0;
  private recycles: number = 0;
  private disposals: number = 0;
  private suppressed: number = 0;
  private materialised: number = 0;
  private lastTickAt: number = Date.now();
  private peakDrift: number = 0;
  private readonly panels: Map<string, PanelTally> = new Map<string, PanelTally>();

  static getInstance(): PerformanceMonitorService {
    if (PerformanceMonitorService.instance === null) {
      PerformanceMonitorService.instance = new PerformanceMonitorService();
    }
    return PerformanceMonitorService.instance;
  }

  view(): TelemetrySnapshot {
    return this.snapshot;
  }

  markBuild(): void {
    this.builds += 1;
  }

  markReuseHit(): void {
    this.reuseHits += 1;
  }

  markReuseMiss(): void {
    this.reuseMisses += 1;
  }

  markRecycle(): void {
    this.recycles += 1;
  }

  markDispose(): void {
    this.disposals += 1;
  }

  markSuppressed(): void {
    this.suppressed += 1;
  }

  markMaterialised(delta: number): void {
    this.materialised = Math.max(0, this.materialised + delta);
  }

  notePanel(key: string, renders: number, suppressed: number): void {
    let tally: PanelTally | undefined = this.panels.get(key);
    if (tally === undefined) {
      tally = new PanelTally();
      this.panels.set(key, tally);
    }
    tally.renders = renders;
    tally.suppressed = suppressed;
  }

  panelTally(key: string): PanelTally {
    const tally: PanelTally | undefined = this.panels.get(key);
    return tally === undefined ? new PanelTally() : tally;
  }

  flush(targetIntervalMs: number, datasetSize: number, frozenPanels: number,
        mutationCount: number): void {
    const enteredAt: number = Date.now();
    const interval: number = enteredAt - this.lastTickAt;
    this.lastTickAt = enteredAt;

    const drift: number = Math.abs(interval - targetIntervalMs);
    if (drift > this.peakDrift) {
      this.peakDrift = drift;
    }

    this.snapshot.buildCount = this.builds;
    this.snapshot.reuseHits = this.reuseHits;
    this.snapshot.reuseMisses = this.reuseMisses;
    this.snapshot.recycleEvents = this.recycles;
    this.snapshot.disposeEvents = this.disposals;
    this.snapshot.suppressedRenders = this.suppressed;
    this.snapshot.materialisedCards = this.materialised;
    this.snapshot.datasetSize = datasetSize;
    this.snapshot.frozenPanels = frozenPanels;
    this.snapshot.mutationCount = mutationCount;
    this.snapshot.tickIntervalMs = interval;
    this.snapshot.tickDriftMs = drift;
    this.snapshot.peakDriftMs = this.peakDrift;
    this.snapshot.uptimeMs = enteredAt - this.startedAt;
    this.snapshot.flushCostMs = Date.now() - enteredAt;
  }

  reset(): void {
    this.builds = 0;
    this.reuseHits = 0;
    this.reuseMisses = 0;
    this.recycles = 0;
    this.disposals = 0;
    this.suppressed = 0;
    this.materialised = 0;
    this.peakDrift = 0;
    this.panels.clear();
    this.lastTickAt = Date.now();
    this.snapshot.buildCount = 0;
    this.snapshot.reuseHits = 0;
    this.snapshot.reuseMisses = 0;
    this.snapshot.recycleEvents = 0;
    this.snapshot.disposeEvents = 0;
    this.snapshot.suppressedRenders = 0;
    this.snapshot.materialisedCards = 0;
    this.snapshot.tickDriftMs = 0;
    this.snapshot.peakDriftMs = 0;
    StudioLog.info('PerfMonitor', 'counters reset');
  }
}
