import { StateChannel } from '../model/ComponentStatusEnum';
import { StateMutationRecord } from '../model/StateMetricModel';
import { StudioLog } from '../common/StudioLog';

export type MutationListener = (record: StateMutationRecord) => void;

const JOURNAL_CAPACITY: number = 160;

export class StateTrackerService {
  private static instance: StateTrackerService | null = null;

  private sequence: number = 0;
  private journal: StateMutationRecord[] = [];
  private channelCounters: Map<StateChannel, number> = new Map<StateChannel, number>();
  private listeners: Map<number, MutationListener> = new Map<number, MutationListener>();
  private nextToken: number = 1;

  static getInstance(): StateTrackerService {
    if (StateTrackerService.instance === null) {
      StateTrackerService.instance = new StateTrackerService();
    }
    return StateTrackerService.instance;
  }

  record(channel: StateChannel, source: string, property: string,
         previous: string, current: string): StateMutationRecord {
    this.sequence += 1;
    const record: StateMutationRecord =
      new StateMutationRecord(this.sequence, channel, source, property, previous, current);

    this.journal.push(record);
    if (this.journal.length > JOURNAL_CAPACITY) {
      this.journal.splice(0, this.journal.length - JOURNAL_CAPACITY);
    }

    const previousCount: number = this.channelCounters.get(channel) ?? 0;
    this.channelCounters.set(channel, previousCount + 1);

    this.listeners.forEach((listener: MutationListener) => {
      listener(record);
    });
    return record;
  }

  latest(limit: number): StateMutationRecord[] {
    const size: number = Math.min(limit, this.journal.length);
    const slice: StateMutationRecord[] = this.journal.slice(this.journal.length - size);
    return slice.reverse();
  }

  latestFiltered(limit: number, needle: string): StateMutationRecord[] {
    const trimmed: string = needle.trim().toLowerCase();
    if (trimmed.length === 0) {
      return this.latest(limit);
    }
    const matches: StateMutationRecord[] = [];
    for (let index = this.journal.length - 1; index >= 0 && matches.length < limit; index--) {
      const record: StateMutationRecord = this.journal[index];
      const haystack: string = `${record.channel} ${record.signature()} ${record.current}`.toLowerCase();
      if (haystack.indexOf(trimmed) >= 0) {
        matches.push(record);
      }
    }
    return matches;
  }

  counterOf(channel: StateChannel): number {
    return this.channelCounters.get(channel) ?? 0;
  }

  total(): number {
    return this.sequence;
  }

  size(): number {
    return this.journal.length;
  }

  subscribe(listener: MutationListener): number {
    const token: number = this.nextToken;
    this.nextToken += 1;
    this.listeners.set(token, listener);
    return token;
  }

  unsubscribe(token: number): void {
    this.listeners.delete(token);
  }

  reset(): void {
    this.sequence = 0;
    this.journal = [];
    this.channelCounters.clear();
    StudioLog.info('StateTracker', 'journal cleared');
  }
}
