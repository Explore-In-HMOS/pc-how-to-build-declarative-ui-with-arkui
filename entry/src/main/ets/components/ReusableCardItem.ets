import { AppColor, AppFont, AppSize } from '../common/AppTheme';
import { StudioLog } from '../common/StudioLog';
import { LifecyclePhase, StudioPalette } from '../model/ComponentStatusEnum';
import { NestedDataItem, NestedMetricBadge } from '../model/NestedDataItem';
import { PerformanceMonitorService } from '../services/PerformanceMonitorService';

export type CardLifecycleReporter = (itemId: string, phase: LifecyclePhase) => void;

@Extend(Text)
function cardLabel(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Styles
function chipShell() {
  .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S, top: 2, bottom: 2 })
  .borderRadius(AppSize.RADIUS_S)
  .backgroundColor(AppColor.SURFACE_SUNKEN)
}

@Component
export struct BadgeMeter {
  @ObjectLink badge: NestedMetricBadge;
  @Prop compact: boolean = false;

  build() {
    Column({ space: 2 }) {
      Row() {
        Text(this.badge.score.toString())
          .cardLabel(StudioPalette.forSeverity(this.badge.tone), AppFont.SUBTITLE)
          .fontWeight(FontWeight.Medium)
        Blank()
        if (!this.compact) {
          Text(`x${this.badge.pulses}`)
            .cardLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
        }
      }
      .width('100%')

      Stack({ alignContent: Alignment.Start }) {
        Column()
          .width('100%')
          .height(4)
          .borderRadius(AppSize.RADIUS_PILL)
          .backgroundColor(AppColor.SURFACE_SUNKEN)
        Column()
          .width(`${Math.max(3, this.badge.ratio() * 100)}%`)
          .height(4)
          .borderRadius(AppSize.RADIUS_PILL)
          .backgroundColor(StudioPalette.forSeverity(this.badge.tone))
      }
      .width('100%')
      .hitTestBehavior(HitTestMode.None)

      if (!this.compact) {
        Text(this.badge.caption)
          .cardLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
          .width('100%')
      }
    }
    .width(this.compact ? 72 : 108)
    .alignItems(HorizontalAlign.Start)
  }
}

@Reusable
@Component
export struct ReusableCardItem {
  @ObjectLink item: NestedDataItem;
  @Prop rowIndex: number = 0;
  @Prop itemId: string = '';
  @Prop density: number = 1;
  @Prop accent: string = AppColor.ACCENT;

  @State expanded: boolean = false;
  @State pressed: boolean = false;

  onSelect?: (item: NestedDataItem) => void;
  onPulse?: (item: NestedDataItem) => void;
  onLifecycle?: CardLifecycleReporter;

  private readonly monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();
  private servedRows: number = 0;
  private buildTally: number = 0;

  aboutToAppear(): void {
    this.monitor.markReuseMiss();
    this.monitor.markMaterialised(1);
    this.servedRows = 1;
    this.report(this.item.id, LifecyclePhase.ABOUT_TO_APPEAR);
  }

  aboutToReuse(params: Record<string, Object>): void {
    this.monitor.markReuseHit();
    this.servedRows += 1;

    this.expanded = false;
    this.pressed = false;

    const incoming: Object | undefined = params.itemId;
    const nextId: string = incoming === undefined ? this.itemId : incoming.toString();
    this.report(nextId, LifecyclePhase.ABOUT_TO_REUSE);
  }

  aboutToRecycle(): void {
    this.monitor.markRecycle();
    this.expanded = false;
    this.pressed = false;
    this.report(this.item.id, LifecyclePhase.ABOUT_TO_RECYCLE);
  }

  aboutToDisappear(): void {
    this.monitor.markDispose();
    this.monitor.markMaterialised(-1);
    StudioLog.debug('ReusableCard', `dispose ${this.itemId} after ${this.servedRows} row(s)`);
  }

  onDidBuild(): void {
    this.buildTally += 1;
    this.monitor.markBuild();
  }

  private report(itemId: string, phase: LifecyclePhase): void {
    if (this.onLifecycle !== undefined) {
      this.onLifecycle(itemId, phase);
    }
  }

  private rowHeight(): number {
    switch (this.density) {
      case 0:
        return AppSize.CARD_HEIGHT_COMPACT;
      case 2:
        return AppSize.CARD_HEIGHT_COMFORTABLE;
      default:
        return AppSize.CARD_HEIGHT_REGULAR;
    }
  }

  private statusTint(): string {
    return StudioPalette.forStatus(this.item.status);
  }

  @Builder
  tagChips(): void {
    Row({ space: AppSize.GAP_XS }) {
      ForEach(this.item.tags, (tag: string) => {
        Text(tag)
          .cardLabel(AppColor.TEXT_SECONDARY, AppFont.MICRO)
          .chipShell()
      }, (tag: string, index: number) => `${this.item.id}-tag-${index}`)
    }
  }

  @Builder
  actionCluster(): void {
    Row({ space: AppSize.GAP_S }) {
      Button(this.item.selected ? 'Deselect' : 'Select')
        .fontSize(AppFont.CAPTION)
        .fontColor(this.item.selected ? AppColor.TEXT_INVERSE : AppColor.TEXT_PRIMARY)
        .backgroundColor(this.item.selected ? this.accent : AppColor.SURFACE_SUNKEN)
        .height(28)
        .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M })
        .onClick(() => {
          if (this.onSelect !== undefined) {
            this.onSelect(this.item);
          }
        })

      Button('Pulse badge')
        .fontSize(AppFont.CAPTION)
        .fontColor(AppColor.TEXT_PRIMARY)
        .backgroundColor(AppColor.SURFACE_SUNKEN)
        .height(28)
        .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M })
        .onClick(() => {
          if (this.onPulse !== undefined) {
            this.onPulse(this.item);
          }
        })

      Button(this.expanded ? 'Hide trace' : 'Trace')
        .fontSize(AppFont.CAPTION)
        .fontColor(AppColor.TEXT_SECONDARY)
        .backgroundColor(AppColor.TRANSPARENT)
        .height(28)
        .onClick(() => {
          this.expanded = !this.expanded;
        })
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Row({ space: AppSize.GAP_M }) {
        Column({ space: 2 }) {
          Text(this.rowIndex.toString())
            .cardLabel(AppColor.TEXT_PRIMARY, AppFont.SUBTITLE)
            .fontWeight(FontWeight.Medium)
          Text(`x${this.servedRows}`)
            .cardLabel(this.accent, AppFont.MICRO)
        }
        .width(46)
        .alignItems(HorizontalAlign.Center)

        Column()
          .width(2)
          .height('72%')
          .backgroundColor(this.statusTint())
          .borderRadius(AppSize.RADIUS_PILL)

        Column({ space: AppSize.GAP_XS }) {
          Row({ space: AppSize.GAP_S }) {
            Text(this.item.title)
              .cardLabel(AppColor.TEXT_PRIMARY, AppFont.SUBTITLE)
              .fontWeight(FontWeight.Medium)
            Text(StudioPalette.labelForStatus(this.item.status))
              .cardLabel(this.statusTint(), AppFont.MICRO)
              .chipShell()
          }

          if (this.density !== 0) {
            Text(this.item.subtitle)
              .cardLabel(AppColor.TEXT_SECONDARY, AppFont.CAPTION)
              .width('100%')
          }

          this.tagChips()

          if (this.expanded) {
            Text(`builds ${this.buildTally} | fresh mounts ${this.item.renderCount}` +
              ` | reuse ${this.item.reuseCount} | recycle ${this.item.recycleCount}`)
              .cardLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
              .width('100%')
          }
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        .hitTestBehavior(HitTestMode.Block)
        .onClick(() => {
          if (this.onSelect !== undefined) {
            this.onSelect(this.item);
          }
        })

        BadgeMeter({ badge: this.item.badge, compact: this.density === 0 })

        if (this.density === 2) {
          this.actionCluster()
        }
      }
      .width('100%')
      .height('100%')
      .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M })
      .alignItems(VerticalAlign.Center)

      if (this.item.selected) {
        Column()
          .width('100%')
          .height('100%')
          .borderRadius(AppSize.RADIUS_M)
          .backgroundColor(AppColor.alpha(this.accent, 0.08))
          .border({ width: AppSize.BORDER_W, color: AppColor.alpha(this.accent, 0.55) })
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height(this.rowHeight())
    .backgroundColor(AppColor.SURFACE_RAISED)
    .borderRadius(AppSize.RADIUS_M)
    .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
    .hitTestBehavior(HitTestMode.Default)
  }
}
