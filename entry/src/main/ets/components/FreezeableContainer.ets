import { AppColor, AppFont, AppSize } from '../common/AppTheme';
import { StudioFormat, StudioLog } from '../common/StudioLog';
import { FreezeToggleConfig } from '../model/FreezeToggleConfig';
import { PerformanceMonitorService } from '../services/PerformanceMonitorService';

const PROBE_NODE_COUNT: number = 48;

@Extend(Text)
function panelLabel(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Component({ freezeWhenInactive: true })
export struct FreezeableContainer {
  @ObjectLink config: FreezeToggleConfig;
  @Link pulse: number;
  @Prop paneWidth: number = 320;

  @BuilderParam bodySlot: () => void = this.defaultBodySlot;

  onToggle?: (key: string) => void;
  onResetPulse?: () => void;

  private readonly monitor: PerformanceMonitorService = PerformanceMonitorService.getInstance();
  private renderTally: number = 0;
  private suppressedTally: number = 0;

  aboutToAppear(): void {
    StudioLog.info('FreezeablePanel', `${this.config.label} mounted (frozen=${this.config.frozen})`);
  }

  aboutToDisappear(): void {
    StudioLog.info('FreezeablePanel',
      `${this.config.label} disposed after ${this.renderTally} build(s)`);
  }

  onDidBuild(): void {
    this.renderTally += 1;
    this.monitor.markBuild();
    if (this.config.frozen) {
      this.suppressedTally += 1;
      this.monitor.markSuppressed();
    }
    this.monitor.notePanel(this.config.key, this.renderTally, this.suppressedTally);
  }

  @Builder
  defaultBodySlot(): void {
    Text('No body slot injected into this panel.')
      .panelLabel(AppColor.TEXT_MUTED, AppFont.CAPTION)
  }

  @Builder
  probeSubtree(): void {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(this.probeNodes(), (node: number) => {
        Column()
          .width(10)
          .height(10)
          .margin(2)
          .borderRadius(2)
          .backgroundColor(AppColor.alpha(this.config.accent,
            0.18 + 0.82 * (((node + this.pulse) % PROBE_NODE_COUNT) / PROBE_NODE_COUNT)))
      }, (node: number) => `probe-${this.config.key}-${node}`)
    }
    .width('100%')
    .hitTestBehavior(HitTestMode.None)
  }

  @Builder
  frozenPlaceholder(): void {
    Row({ space: AppSize.GAP_S }) {
      Column()
        .width(8)
        .height(8)
        .borderRadius(AppSize.RADIUS_PILL)
        .backgroundColor(AppColor.TEXT_MUTED)
      Text(`subtree gated - ${this.suppressedTally} build(s) skipped`)
        .panelLabel(AppColor.TEXT_MUTED, AppFont.CAPTION)
    }
    .width('100%')
    .height(48)
    .padding({ left: AppSize.GAP_S })
    .borderRadius(AppSize.RADIUS_S)
    .backgroundColor(AppColor.SURFACE_SUNKEN)
    .hitTestBehavior(HitTestMode.None)
  }

  private probeNodes(): number[] {
    const nodes: number[] = [];
    for (let index = 0; index < PROBE_NODE_COUNT; index++) {
      nodes.push(index);
    }
    return nodes;
  }

  private savingsRatio(): number {
    const total: number = this.renderTally + this.suppressedTally;
    return total === 0 ? 0 : this.suppressedTally / total;
  }

  build() {
    Column({ space: AppSize.GAP_S }) {
      Row({ space: AppSize.GAP_S }) {
        Column()
          .width(8)
          .height(8)
          .borderRadius(AppSize.RADIUS_PILL)
          .backgroundColor(this.config.frozen ? AppColor.TEXT_MUTED : this.config.accent)

        Column({ space: 1 }) {
          Text(this.config.label)
            .panelLabel(AppColor.TEXT_PRIMARY, AppFont.SUBTITLE)
            .fontWeight(FontWeight.Medium)
          Text(this.config.hitTestLabel())
            .panelLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: this.config.frozen })
          .selectedColor(this.config.accent)
          .width(38)
          .height(20)
          .onChange(() => {
            if (this.onToggle !== undefined) {
              this.onToggle(this.config.key);
            }
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.config.description)
        .fontSize(AppFont.MICRO)
        .fontColor(AppColor.TEXT_SECONDARY)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)

      Column() {
        if (this.config.frozen) {
          this.frozenPlaceholder()
        } else {
          this.probeSubtree()
        }
      }
      .width('100%')
      .hitTestBehavior(this.config.blockDescendantHitTest ? HitTestMode.Block : HitTestMode.None)
      .onClick(() => {
        if (this.config.blockDescendantHitTest && this.onToggle !== undefined) {
          this.onToggle(this.config.key);
        }
      })

      Column() {
        this.bodySlot()
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)

      Row({ space: AppSize.GAP_M }) {
        Column({ space: 1 }) {
          Text('builds')
            .panelLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
          Text(this.renderTally.toString())
            .panelLabel(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
        }
        .alignItems(HorizontalAlign.Start)

        Column({ space: 1 }) {
          Text('suppressed')
            .panelLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
          Text(this.suppressedTally.toString())
            .panelLabel(AppColor.WARNING, AppFont.CAPTION)
        }
        .alignItems(HorizontalAlign.Start)

        Column({ space: 1 }) {
          Text('page pulse')
            .panelLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
          Text(this.pulse.toString())
            .panelLabel(this.config.accent, AppFont.CAPTION)
        }
        .alignItems(HorizontalAlign.Start)

        Blank()

        Button('zero pulse')
          .fontSize(AppFont.MICRO)
          .fontColor(AppColor.TEXT_SECONDARY)
          .backgroundColor(AppColor.SURFACE_SUNKEN)
          .height(24)
          .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S })
          .onClick(() => {
            this.pulse = 0;
            if (this.onResetPulse !== undefined) {
              this.onResetPulse();
            }
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(`skip ratio ${StudioFormat.percent(this.savingsRatio())} | toggles ${this.config.activations}`)
        .panelLabel(AppColor.TEXT_MUTED, AppFont.MICRO)
        .width('100%')
    }
    .width(this.paneWidth)
    .alignItems(HorizontalAlign.Start)
    .padding(AppSize.GAP_M)
    .backgroundColor(AppColor.SURFACE)
    .borderRadius(AppSize.RADIUS_L)
    .border({
      width: AppSize.BORDER_W,
      color: this.config.frozen ? AppColor.BORDER : AppColor.alpha(this.config.accent, 0.45)
    })
    .hitTestBehavior(HitTestMode.Default)
  }
}
