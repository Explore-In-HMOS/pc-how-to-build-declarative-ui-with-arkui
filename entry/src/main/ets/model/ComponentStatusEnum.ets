import { AppColor } from '../common/AppTheme';

export enum ComponentStatus {
  IDLE = 'IDLE',
  MOUNTED = 'MOUNTED',
  ACTIVE = 'ACTIVE',
  REUSED = 'REUSED',
  RECYCLED = 'RECYCLED',
  FROZEN = 'FROZEN',
  DISPOSED = 'DISPOSED'
}

export enum StateChannel {
  STATE = '@State',
  PROP = '@Prop',
  LINK = '@Link',
  PROVIDE = '@Provide',
  CONSUME = '@Consume',
  OBJECT_LINK = '@ObjectLink',
  BUILDER_PARAM = '@BuilderParam',
  STORAGE = 'AppStorage'
}

export enum LifecyclePhase {
  ABOUT_TO_APPEAR = 'aboutToAppear',
  ABOUT_TO_REUSE = 'aboutToReuse',
  ABOUT_TO_RECYCLE = 'aboutToRecycle',
  ABOUT_TO_DISAPPEAR = 'aboutToDisappear'
}

export enum MetricSeverity {
  INFO = 'INFO',
  WARN = 'WARN',
  CRITICAL = 'CRITICAL'
}

export class StudioPalette {
  static forStatus(status: ComponentStatus): string {
    switch (status) {
      case ComponentStatus.MOUNTED:
        return AppColor.ACCENT;
      case ComponentStatus.ACTIVE:
        return AppColor.SUCCESS;
      case ComponentStatus.REUSED:
        return AppColor.VIOLET;
      case ComponentStatus.RECYCLED:
        return AppColor.WARNING;
      case ComponentStatus.FROZEN:
        return AppColor.TEXT_MUTED;
      case ComponentStatus.DISPOSED:
        return AppColor.DANGER;
      default:
        return AppColor.TEXT_SECONDARY;
    }
  }

  static forSeverity(severity: MetricSeverity): string {
    switch (severity) {
      case MetricSeverity.WARN:
        return AppColor.WARNING;
      case MetricSeverity.CRITICAL:
        return AppColor.DANGER;
      default:
        return AppColor.SUCCESS;
    }
  }

  static forChannel(channel: StateChannel): string {
    switch (channel) {
      case StateChannel.STATE:
        return AppColor.ACCENT;
      case StateChannel.PROP:
        return AppColor.SUCCESS;
      case StateChannel.LINK:
        return AppColor.VIOLET;
      case StateChannel.PROVIDE:
        return AppColor.WARNING;
      case StateChannel.CONSUME:
        return AppColor.WARNING;
      case StateChannel.OBJECT_LINK:
        return AppColor.DANGER;
      case StateChannel.BUILDER_PARAM:
        return AppColor.TEXT_SECONDARY;
      default:
        return AppColor.TEXT_MUTED;
    }
  }

  static labelForStatus(status: ComponentStatus): string {
    switch (status) {
      case ComponentStatus.MOUNTED:
        return 'mounted';
      case ComponentStatus.ACTIVE:
        return 'active';
      case ComponentStatus.REUSED:
        return 'reused';
      case ComponentStatus.RECYCLED:
        return 'recycled';
      case ComponentStatus.FROZEN:
        return 'frozen';
      case ComponentStatus.DISPOSED:
        return 'disposed';
      default:
        return 'idle';
    }
  }

  static depthHintForChannel(channel: StateChannel): string {
    switch (channel) {
      case StateChannel.STATE:
        return 'first-level properties of the held object';
      case StateChannel.PROP:
        return 'one-way, deep copy on assignment';
      case StateChannel.LINK:
        return 'two-way, shares the parent reference';
      case StateChannel.PROVIDE:
        return 'broadcast down the component tree';
      case StateChannel.CONSUME:
        return 'binds to the nearest matching @Provide';
      case StateChannel.OBJECT_LINK:
        return 'first-level properties of an @Observed class';
      case StateChannel.BUILDER_PARAM:
        return 'slot content, evaluated in the owner scope';
      default:
        return 'process-wide, survives page navigation';
    }
  }
}
