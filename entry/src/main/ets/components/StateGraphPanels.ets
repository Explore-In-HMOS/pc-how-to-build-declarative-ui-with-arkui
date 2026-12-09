import { AppColor, AppFont, AppSize } from '../common/AppTheme';
import { StateChannel, StudioPalette } from '../model/ComponentStatusEnum';
import { NestedDataItem } from '../model/NestedDataItem';
import { BadgeMeter } from './ReusableCardItem';

@Extend(Text)
function graphText(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Styles
function graphPanel() {
  .padding(AppSize.GAP_L)
  .backgroundColor(AppColor.SURFACE)
  .borderRadius(AppSize.RADIUS_L)
  .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
}

@Builder
function graphButton(label: string, tint: string, action: () => void) {
  Button(label)
    .fontSize(AppFont.CAPTION)
    .fontColor(tint)
    .backgroundColor(AppColor.SURFACE_SUNKEN)
    .height(30)
    .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M })
    .onClick(action)
}

@Component
export struct LinkProbePanel {
  @Link pulse: number;
  @Prop streaming: boolean = false;
  onNote?: (previous: number, current: number) => void;

  build() {
    Column({ space: AppSize.GAP_S }) {
      Row({ space: AppSize.GAP_S }) {
        Text('@Link studioPulse')
          .graphText(AppColor.VIOLET, AppFont.CAPTION)
          .layoutWeight(1)
        Text(this.streaming ? 'ticking' : 'idle')
          .graphText(this.streaming ? AppColor.SUCCESS : AppColor.TEXT_MUTED, AppFont.MICRO)
      }
      .width('100%')

      Text(this.pulse.toString())
        .fontSize(28)
        .fontColor(AppColor.TEXT_PRIMARY)
        .fontWeight(FontWeight.Medium)
        .width('100%')

      Text('Two-way binding: the page owns the value, this child writes to it, ' +
        'and every frozen panel stops seeing it while its tab is inactive.')
        .fontSize(AppFont.MICRO)
        .fontColor(AppColor.TEXT_SECONDARY)
        .maxLines(3)
        .width('100%')

      Row({ space: AppSize.GAP_S }) {
        graphButton('+10 from child', AppColor.VIOLET, () => {
          const previous: number = this.pulse;
          this.pulse += 10;
          if (this.onNote !== undefined) {
            this.onNote(previous, this.pulse);
          }
        })
        graphButton('reset', AppColor.TEXT_SECONDARY, () => {
          const previous: number = this.pulse;
          this.pulse = 0;
          if (this.onNote !== undefined) {
            this.onNote(previous, 0);
          }
        })
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .graphPanel()
  }
}

@Component
export struct NestedObservationNode {
  @ObjectLink item: NestedDataItem;
  onNote?: (channel: StateChannel, source: string, property: string, previous: string,
            current: string) => void;

  private note(property: string, previous: string, current: string): void {
    if (this.onNote !== undefined) {
      this.onNote(StateChannel.OBJECT_LINK, this.item.id, property, previous, current);
    }
  }

  build() {
    Column({ space: AppSize.GAP_S }) {
      Row({ space: AppSize.GAP_S }) {
        Text(this.item.title)
          .graphText(AppColor.TEXT_PRIMARY, AppFont.CAPTION)
          .layoutWeight(1)
        Text(StudioPalette.labelForStatus(this.item.status))
          .graphText(StudioPalette.forStatus(this.item.status), AppFont.MICRO)
      }
      .width('100%')

      Row({ space: AppSize.GAP_M }) {
        Column({ space: 2 }) {
          Text('level 1 - item.weight')
            .graphText(AppColor.TEXT_MUTED, AppFont.MICRO)
          Text(this.item.weight.toString())
            .graphText(AppColor.ACCENT, AppFont.SUBTITLE)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column({ space: 2 }) {
          Text('level 2 - item.badge')
            .graphText(AppColor.TEXT_MUTED, AppFont.MICRO)
          BadgeMeter({ badge: this.item.badge, compact: true })
        }
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: AppSize.GAP_S }) {
        graphButton('weight +17', AppColor.ACCENT, () => {
          const previous: number = this.item.weight;
          this.item.weight = (this.item.weight + 17) % 100;
          this.note('weight', previous.toString(), this.item.weight.toString());
        })
        graphButton('badge.score +9', AppColor.WARNING, () => {
          const previous: number = this.item.badge.score;
          this.item.badge.bump(9);
          this.note('badge.score', previous.toString(), this.item.badge.score.toString());
        })
        graphButton('replace badge', AppColor.DANGER, () => {
          const previous: number = this.item.badge.score;
          this.item.reseatBadge();
          this.note('badge', `#${previous}`, `#${this.item.badge.score}`);
        })
      }
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppSize.GAP_M)
    .backgroundColor(AppColor.SURFACE)
    .borderRadius(AppSize.RADIUS_M)
    .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
  }
}
