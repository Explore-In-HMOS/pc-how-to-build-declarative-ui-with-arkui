import { MetricSeverity, StateChannel } from './ComponentStatusEnum';

const SAMPLE_WINDOW: number = 28;

@Observed
export class StateMetricModel {
  readonly id: string;
  readonly channel: StateChannel;
  readonly ceiling: number;
  label: string;
  description: string;
  value: number;
  delta: number;
  severity: MetricSeverity;
  updatedAt: number;
  samples: number[];

  constructor(id: string, label: string, channel: StateChannel, description: string,
              seed: number, ceiling: number) {
    this.id = id;
    this.label = label;
    this.channel = channel;
    this.description = description;
    this.ceiling = Math.max(1, ceiling);
    this.value = Math.max(0, Math.min(this.ceiling, seed));
    this.delta = 0;
    this.severity = MetricSeverity.INFO;
    this.updatedAt = Date.now();
    this.samples = [this.value];
  }

  apply(next: number): void {
    const clamped: number = Math.max(0, Math.min(this.ceiling, Math.round(next)));
    this.delta = clamped - this.value;
    this.value = clamped;
    this.updatedAt = Date.now();
    this.severity = this.severityFor(clamped);

    const window: number[] = this.samples.length >= SAMPLE_WINDOW
      ? this.samples.slice(this.samples.length - SAMPLE_WINDOW + 1)
      : this.samples.slice(0);
    window.push(clamped);
    this.samples = window;
  }

  bump(delta: number): void {
    this.apply(this.value + delta);
  }

  reset(): void {
    this.delta = 0;
    this.value = 0;
    this.severity = MetricSeverity.INFO;
    this.updatedAt = Date.now();
    this.samples = [0];
  }

  ratio(): number {
    return this.value / this.ceiling;
  }

  peak(): number {
    let peak: number = 1;
    for (const sample of this.samples) {
      if (sample > peak) {
        peak = sample;
      }
    }
    return peak;
  }

  trendLabel(): string {
    if (this.delta > 0) {
      return `+${this.delta}`;
    }
    if (this.delta < 0) {
      return this.delta.toString();
    }
    return 'steady';
  }

  private severityFor(value: number): MetricSeverity {
    const ratio: number = value / this.ceiling;
    if (ratio >= 0.85) {
      return MetricSeverity.CRITICAL;
    }
    if (ratio >= 0.6) {
      return MetricSeverity.WARN;
    }
    return MetricSeverity.INFO;
  }
}

export class StateMutationRecord {
  readonly sequence: number;
  readonly channel: StateChannel;
  readonly source: string;
  readonly property: string;
  readonly previous: string;
  readonly current: string;
  readonly timestamp: number;

  constructor(sequence: number, channel: StateChannel, source: string, property: string,
              previous: string, current: string) {
    this.sequence = sequence;
    this.channel = channel;
    this.source = source;
    this.property = property;
    this.previous = previous;
    this.current = current;
    this.timestamp = Date.now();
  }

  signature(): string {
    return `${this.source}.${this.property}`;
  }

  transition(): string {
    return `${StateMutationRecord.clip(this.previous)} -> ${StateMutationRecord.clip(this.current)}`;
  }

  private static clip(value: string): string {
    return value.length > 22 ? `${value.substring(0, 21)}...` : value;
  }
}
