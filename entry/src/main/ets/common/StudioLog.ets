import { hilog } from '@kit.PerformanceAnalysisKit';

export class StudioLog {
  private static readonly DOMAIN: number = 0x00A1;
  private static readonly TAG: string = 'ArkUIStudio';

  static debug(scope: string, message: string): void {
    hilog.debug(StudioLog.DOMAIN, StudioLog.TAG, '[%{public}s] %{public}s', scope, message);
  }

  static info(scope: string, message: string): void {
    hilog.info(StudioLog.DOMAIN, StudioLog.TAG, '[%{public}s] %{public}s', scope, message);
  }

  static warn(scope: string, message: string): void {
    hilog.warn(StudioLog.DOMAIN, StudioLog.TAG, '[%{public}s] %{public}s', scope, message);
  }

  static error(scope: string, message: string): void {
    hilog.error(StudioLog.DOMAIN, StudioLog.TAG, '[%{public}s] %{public}s', scope, message);
  }
}

export class StudioFormat {
  static clock(timestamp: number): string {
    const date: Date = new Date(timestamp);
    const hh: string = date.getHours().toString().padStart(2, '0');
    const mm: string = date.getMinutes().toString().padStart(2, '0');
    const ss: string = date.getSeconds().toString().padStart(2, '0');
    const ms: string = date.getMilliseconds().toString().padStart(3, '0');
    return `${hh}:${mm}:${ss}.${ms}`;
  }

  static compact(value: number): string {
    if (value < 1000) {
      return value.toString();
    }
    if (value < 1000000) {
      return `${(value / 1000).toFixed(1)}k`;
    }
    return `${(value / 1000000).toFixed(1)}M`;
  }

  static percent(ratio: number): string {
    return `${(Math.max(0, Math.min(1, ratio)) * 100).toFixed(1)}%`;
  }

  static millis(value: number): string {
    return `${value.toFixed(1)} ms`;
  }
}
