import { AppColor, AppFont, AppSize } from '../common/AppTheme';

export class SlotContext {
  readonly title: string;
  readonly accent: string;
  readonly dense: boolean;
  readonly revision: string;

  constructor(title: string, accent: string, dense: boolean, revision: string) {
    this.title = title;
    this.accent = accent;
    this.dense = dense;
    this.revision = revision;
  }
}

@Component
// code-linter-disable-next-line @performance/avoid-overusing-custom-component-check
export struct DynamicSlotWrapper {
  @Prop slotTitle: string = 'Slot';
  @Prop slotCaption: string = '';
  @Prop accent: string = AppColor.ACCENT;
  @Prop dense: boolean = false;
  @Prop slotRevision: string = '';

  @BuilderParam headerSlot: (ctx: SlotContext) => void = this.defaultHeaderSlot;
  @BuilderParam bodySlot: (ctx: SlotContext) => void = this.defaultBodySlot;
  @BuilderParam footerSlot: (ctx: SlotContext) => void = this.defaultFooterSlot;

  private slotContext(): SlotContext {
    return new SlotContext(this.slotTitle, this.accent, this.dense, this.slotRevision);
  }

  @Builder
  defaultHeaderSlot(_ctx: SlotContext): void {
    Text('')
      .fontSize(AppFont.CAPTION)
      .fontColor(AppColor.TEXT_MUTED)
  }

  @Builder
  defaultBodySlot(_ctx: SlotContext): void {
    Text('No body slot injected.')
      .fontSize(AppFont.BODY)
      .fontColor(AppColor.TEXT_MUTED)
      .width('100%')
  }

  @Builder
  defaultFooterSlot(_ctx: SlotContext): void {
    Text('')
      .fontSize(AppFont.MICRO)
      .fontColor(AppColor.TEXT_MUTED)
  }

  build() {
    Column({ space: this.dense ? AppSize.GAP_S : AppSize.GAP_M }) {
      Row({ space: AppSize.GAP_M }) {
        Column()
          .width(3)
          .height(this.dense ? 30 : 40)
          .backgroundColor(this.accent)
          .borderRadius(AppSize.RADIUS_PILL)
          .hitTestBehavior(HitTestMode.None)

        Row() {
          Column({ space: 2 }) {
            Text(this.slotTitle)
              .fontSize(this.dense ? AppFont.BODY : AppFont.TITLE)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColor.TEXT_PRIMARY)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            if (this.slotCaption.length > 0) {
              Text(this.slotCaption)
                .fontSize(AppFont.CAPTION)
                .fontColor(AppColor.TEXT_SECONDARY)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
            }
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          this.headerSlot(this.slotContext())
        }
        .layoutWeight(1)
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)

      Column() {
        this.bodySlot(this.slotContext())
      }
      .width('100%')
      .alignItems(HorizontalAlign.Start)

      Divider().color(AppColor.BORDER).strokeWidth(AppSize.BORDER_W)

      Row() {
        this.footerSlot(this.slotContext())
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(this.dense ? AppSize.GAP_M : AppSize.GAP_L)
    .backgroundColor(AppColor.SURFACE_RAISED)
    .borderRadius(AppSize.RADIUS_L)
    .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
    .hitTestBehavior(HitTestMode.Default)
  }
}
