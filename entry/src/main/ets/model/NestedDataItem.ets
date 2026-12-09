import { ComponentStatus, MetricSeverity } from './ComponentStatusEnum';

@Observed
export class NestedMetricBadge {
  score: number;
  caption: string;
  tone: MetricSeverity;
  pulses: number;

  constructor(score: number, caption: string) {
    this.score = score;
    this.caption = caption;
    this.tone = NestedMetricBadge.toneFor(score);
    this.pulses = 0;
  }

  bump(delta: number): void {
    this.score = Math.max(0, Math.min(100, this.score + delta));
    this.tone = NestedMetricBadge.toneFor(this.score);
    this.pulses += 1;
  }

  ratio(): number {
    return this.score / 100;
  }

  private static toneFor(score: number): MetricSeverity {
    if (score >= 80) {
      return MetricSeverity.CRITICAL;
    }
    if (score >= 55) {
      return MetricSeverity.WARN;
    }
    return MetricSeverity.INFO;
  }
}

@Observed
export class NestedDataItem {
  readonly id: string;
  readonly ordinal: number;
  title: string;
  subtitle: string;
  category: string;
  weight: number;
  status: ComponentStatus;
  renderCount: number;
  reuseCount: number;
  recycleCount: number;
  selected: boolean;
  badge: NestedMetricBadge;
  tags: string[];

  constructor(ordinal: number, title: string, subtitle: string, category: string,
              weight: number, badge: NestedMetricBadge, tags: string[]) {
    this.id = `node-${ordinal}`;
    this.ordinal = ordinal;
    this.title = title;
    this.subtitle = subtitle;
    this.category = category;
    this.weight = weight;
    this.status = ComponentStatus.IDLE;
    this.renderCount = 0;
    this.reuseCount = 0;
    this.recycleCount = 0;
    this.selected = false;
    this.badge = badge;
    this.tags = tags;
  }

  markMounted(): void {
    this.status = ComponentStatus.MOUNTED;
    this.renderCount += 1;
  }

  markReused(): void {
    this.status = ComponentStatus.REUSED;
    this.reuseCount += 1;
    this.renderCount += 1;
  }

  markRecycled(): void {
    this.status = ComponentStatus.RECYCLED;
    this.recycleCount += 1;
  }

  markDisposed(): void {
    this.status = ComponentStatus.DISPOSED;
  }

  toggleSelection(): boolean {
    this.selected = !this.selected;
    this.status = this.selected ? ComponentStatus.ACTIVE : ComponentStatus.MOUNTED;
    return this.selected;
  }

  rotate(): void {
    this.weight = (this.weight + 17) % 100;
    this.badge.bump(7);
  }

  reseatBadge(): void {
    this.badge = new NestedMetricBadge((this.badge.score + 23) % 100, this.badge.caption);
  }

  ratio(): number {
    return this.weight / 100;
  }
}

class SeededRandom {
  private state: number;

  constructor(seed: number) {
    this.state = seed >>> 0;
  }

  next(): number {
    this.state = (this.state * 1664525 + 1013904223) >>> 0;
    return this.state / 4294967296;
  }

  between(min: number, max: number): number {
    return min + Math.floor(this.next() * (max - min + 1));
  }

  pick(pool: string[]): string {
    return pool[Math.floor(this.next() * pool.length) % pool.length];
  }
}

export class NestedDataItemFactory {
  private static readonly CATEGORIES: string[] =
    ['Layout', 'Composition', 'Reuse', 'Freeze', 'State', 'Telemetry'];
  private static readonly SUBJECTS: string[] =
    ['RenderNode', 'LayoutPass', 'MeasureSpec', 'DirtyRegion', 'BuildScope', 'ObserverSet'];
  private static readonly TAG_POOL: string[] =
    ['@Reusable', '@ObjectLink', '@Prop', 'lazy', 'cached', 'pooled', 'inactive', 'hot'];

  private static random: SeededRandom = new SeededRandom(0x5EED1234);

  static create(ordinal: number): NestedDataItem {
    const random: SeededRandom = NestedDataItemFactory.random;
    const category: string = random.pick(NestedDataItemFactory.CATEGORIES);
    const subject: string = random.pick(NestedDataItemFactory.SUBJECTS);
    const weight: number = random.between(6, 98);
    const score: number = random.between(4, 96);
    const tags: string[] = [
      random.pick(NestedDataItemFactory.TAG_POOL),
      random.pick(NestedDataItemFactory.TAG_POOL)
    ];
    const badge: NestedMetricBadge = new NestedMetricBadge(score, `${category} pressure`);
    return new NestedDataItem(
      ordinal,
      `${subject} #${ordinal}`,
      `${category} node - recycled through the shared card pool`,
      category,
      weight,
      badge,
      tags
    );
  }

  static createBatch(count: number, offset: number): NestedDataItem[] {
    const batch: NestedDataItem[] = [];
    for (let index = 0; index < count; index++) {
      batch.push(NestedDataItemFactory.create(offset + index));
    }
    return batch;
  }
}

export class NestedDataSource implements IDataSource {
  private items: NestedDataItem[] = [];
  private listeners: DataChangeListener[] = [];
  private index: Map<string, NestedDataItem> = new Map<string, NestedDataItem>();

  totalCount(): number {
    return this.items.length;
  }

  getData(index: number): NestedDataItem {
    return this.items[index];
  }

  registerDataChangeListener(listener: DataChangeListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unregisterDataChangeListener(listener: DataChangeListener): void {
    const position: number = this.listeners.indexOf(listener);
    if (position >= 0) {
      this.listeners.splice(position, 1);
    }
  }

  seed(count: number): void {
    this.items = NestedDataItemFactory.createBatch(count, 1);
    this.index.clear();
    for (const item of this.items) {
      this.index.set(item.id, item);
    }
    this.notifyReload();
  }

  append(count: number): number {
    const batch: NestedDataItem[] = NestedDataItemFactory.createBatch(count, this.items.length + 1);
    for (const item of batch) {
      this.items.push(item);
      this.index.set(item.id, item);
      this.notifyAdd(this.items.length - 1);
    }
    return this.items.length;
  }

  trim(count: number): number {
    const removable: number = Math.min(count, this.items.length);
    for (let step = 0; step < removable; step++) {
      const index: number = this.items.length - 1;
      const removed: NestedDataItem[] = this.items.splice(index, 1);
      if (removed.length > 0) {
        this.index.delete(removed[0].id);
      }
      this.notifyDelete(index);
    }
    return this.items.length;
  }

  rotate(step: number): void {
    const shift: number = Math.min(step, this.items.length);
    if (shift <= 0) {
      return;
    }
    const head: NestedDataItem[] = this.items.splice(0, shift);
    for (const item of head) {
      this.items.push(item);
    }
    this.notifyReload();
  }

  pulse(stride: number): number {
    let touched: number = 0;
    for (let index = 0; index < this.items.length; index += Math.max(1, stride)) {
      this.items[index].rotate();
      touched += 1;
    }
    return touched;
  }

  find(id: string): NestedDataItem | undefined {
    return this.index.get(id);
  }

  head(count: number): NestedDataItem[] {
    return this.items.slice(0, Math.min(count, this.items.length));
  }

  private notifyReload(): void {
    for (const listener of this.listeners) {
      listener.onDataReloaded();
    }
  }

  private notifyAdd(index: number): void {
    for (const listener of this.listeners) {
      listener.onDataAdd(index);
    }
  }

  private notifyDelete(index: number): void {
    for (const listener of this.listeners) {
      listener.onDataDelete(index);
    }
  }
}
