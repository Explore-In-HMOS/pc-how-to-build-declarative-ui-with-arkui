import { AppColor, AppFont, AppSize } from '../common/AppTheme';

@Extend(Text)
function navText(color: string, size: number) {
  .fontSize(size)
  .fontColor(color)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

export class StudioWorkspace {
  readonly key: string;
  readonly title: string;
  readonly caption: string;
  readonly accent: string;

  constructor(key: string, title: string, caption: string, accent: string) {
    this.key = key;
    this.title = title;
    this.caption = caption;
    this.accent = accent;
  }
}

export const WORKSPACES: StudioWorkspace[] = [
  new StudioWorkspace('syntax', 'Syntax Lab',
    '@Styles / @Extend / @Builder / @BuilderParam', AppColor.ACCENT),
  new StudioWorkspace('reuse', 'Reuse Pipeline',
    '@Reusable recycling over LazyForEach', AppColor.SUCCESS),
  new StudioWorkspace('freeze', 'Freeze Console',
    'freezeWhenInactive + application gates', AppColor.VIOLET),
  new StudioWorkspace('state', 'State Graph',
    '@Provide / @Consume / @Observed / @ObjectLink', AppColor.WARNING)
];

@Component
// code-linter-disable-next-line @performance/avoid-overusing-custom-component-check
export struct StudioTabChip {
  @Prop title: string = '';
  @Prop caption: string = '';
  @Prop accent: string = AppColor.ACCENT;
  @Prop active: boolean = false;
  @Prop index: number = 0;
  onPick?: (index: number) => void;

  build() {
    Column({ space: 1 }) {
      Text(this.title)
        .navText(this.active ? AppColor.TEXT_PRIMARY : AppColor.TEXT_SECONDARY, AppFont.SUBTITLE)
        .fontWeight(this.active ? FontWeight.Medium : FontWeight.Normal)
      Text(this.caption)
        .navText(this.active ? this.accent : AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .alignItems(HorizontalAlign.Start)
    .padding({ left: AppSize.GAP_M, right: AppSize.GAP_M, top: AppSize.GAP_S, bottom: AppSize.GAP_S })
    .borderRadius(AppSize.RADIUS_M)
    .backgroundColor(this.active ? AppColor.SURFACE_RAISED : AppColor.TRANSPARENT)
    .border({
      width: AppSize.BORDER_W,
      color: this.active ? AppColor.alpha(this.accent, 0.5) : AppColor.TRANSPARENT
    })
    .hitTestBehavior(HitTestMode.Block)
    .onClick(() => {
      if (this.onPick !== undefined) {
        this.onPick(this.index);
      }
    })
  }
}

@Component
// code-linter-disable-next-line @performance/avoid-overusing-custom-component-check
export struct RailEntry {
  @Prop title: string = '';
  @Prop caption: string = '';
  @Prop accent: string = AppColor.ACCENT;
  @Prop active: boolean = false;
  @Prop index: number = 0;
  onPick?: (index: number) => void;

  build() {
    Column({ space: 2 }) {
      Text(this.title)
        .navText(this.active ? AppColor.TEXT_PRIMARY : AppColor.TEXT_SECONDARY, AppFont.BODY)
        .fontWeight(this.active ? FontWeight.Medium : FontWeight.Normal)
      Text(this.caption)
        .navText(AppColor.TEXT_MUTED, AppFont.MICRO)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding({ top: AppSize.GAP_S, bottom: AppSize.GAP_S, left: AppSize.GAP_S, right: AppSize.GAP_S })
    .borderRadius(AppSize.RADIUS_S)
    .backgroundColor(this.active ? AppColor.SURFACE : AppColor.TRANSPARENT)
    .hitTestBehavior(HitTestMode.Block)
    .onClick(() => {
      if (this.onPick !== undefined) {
        this.onPick(this.index);
      }
    })
  }
}
