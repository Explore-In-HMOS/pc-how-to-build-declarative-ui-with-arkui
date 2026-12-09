import { AppColor, AppFont, AppSize } from '../common/AppTheme';
import { DynamicSlotWrapper, SlotContext } from './DynamicSlotWrapper';

@Styles
function tileSurface() {
  .padding(AppSize.GAP_M)
  .backgroundColor(AppColor.SURFACE_RAISED)
  .borderRadius(AppSize.RADIUS_M)
  .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
}

@Styles
function codeSurface() {
  .padding(AppSize.GAP_M)
  .backgroundColor(AppColor.SURFACE_SUNKEN)
  .borderRadius(AppSize.RADIUS_S)
  .border({ width: AppSize.BORDER_W, color: AppColor.BORDER })
}

@Extend(Text)
function tileText(color: string, size: number, weight: FontWeight) {
  .fontSize(size)
  .fontColor(color)
  .fontWeight(weight)
  .maxLines(2)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Extend(Text)
function codeText(color: string) {
  .fontSize(AppFont.CODE)
  .fontColor(color)
  .lineHeight(19)
  .textAlign(TextAlign.Start)
}

class ChipSpec {
  readonly label: string;
  readonly tint: string;

  constructor(label: string, tint: string) {
    this.label = label;
    this.tint = tint;
  }
}

@Builder
function DecoratorChip(spec: ChipSpec) {
  Text(spec.label)
    .tileText(spec.tint, AppFont.MICRO, FontWeight.Medium)
    .padding({ left: AppSize.GAP_S, right: AppSize.GAP_S, top: 3, bottom: 3 })
    .borderRadius(AppSize.RADIUS_S)
    .backgroundColor(AppColor.alpha(spec.tint, 0.14))
}

export class ShowcaseTile {
  readonly id: string;
  readonly decorator: string;
  readonly title: string;
  readonly blurb: string;
  readonly accent: string;
  readonly code: string;
  readonly notes: string[];

  constructor(id: string, decorator: string, title: string, blurb: string, accent: string,
              code: string, notes: string[]) {
    this.id = id;
    this.decorator = decorator;
    this.title = title;
    this.blurb = blurb;
    this.accent = accent;
    this.code = code;
    this.notes = notes;
  }
}

function buildTiles(): ShowcaseTile[] {
  return [
    new ShowcaseTile('styles', '@Styles', 'Universal attribute bundles',
      'Reusable groups of universal attributes. No parameters, no component-specific attributes.',
      AppColor.ACCENT,
      '@Styles\n' +
      'function tileSurface() {\n' +
      '  .padding(AppSize.GAP_M)\n' +
      '  .backgroundColor(AppColor.SURFACE_RAISED)\n' +
      '  .borderRadius(AppSize.RADIUS_M)\n' +
      '  .border({ width: 1, color: AppColor.BORDER })\n' +
      '}\n\n' +
      'Column() { /* ... */ }.tileSurface()',
      ['Universal attributes only', 'No parameters', 'File-scoped when global']),

    new ShowcaseTile('extend', '@Extend', 'Typed, parameterised styles',
      'Bound to one component type, accepts arguments, must be declared at file scope.',
      AppColor.SUCCESS,
      '@Extend(Text)\n' +
      'function tileText(color: string, size: number,\n' +
      '                  weight: FontWeight) {\n' +
      '  .fontSize(size)\n' +
      '  .fontColor(color)\n' +
      '  .fontWeight(weight)\n' +
      '}\n\n' +
      "Text('Reuse').tileText(AppColor.ACCENT, 13,\n" +
      '  FontWeight.Medium)',
      ['Component-typed', 'Takes parameters', 'Global declaration only']),

    new ShowcaseTile('builder', '@Builder', 'Composable UI factories',
      'Member builders read the owner state; global builders are value-semantic.',
      AppColor.VIOLET,
      '// TWO params -> value semantics, never refreshes\n' +
      '@Builder function Chip(label: string, tint: string)\n\n' +
      '// ONE object param -> by reference, DOES refresh\n' +
      '@Builder\n' +
      'function DecoratorChip(spec: ChipSpec) {\n' +
      '  Text(spec.label)\n' +
      '    .tileText(spec.tint, AppFont.MICRO, FontWeight.Medium)\n' +
      '}',
      ['Multi-param -> value semantics', 'Single object param -> by reference']),

    new ShowcaseTile('builderparam', '@BuilderParam', 'Slot injection',
      'Turns a component into a shell. One @BuilderParam unlocks trailing-closure syntax.',
      AppColor.WARNING,
      '@BuilderParam bodySlot: () => void =\n' +
      '  this.defaultBodySlot;\n\n' +
      '// the slot must be @LocalBuilder in the CALLER:\n' +
      '// a plain @Builder rebinds `this` to the wrapper\n' +
      '// and crashes on the first parent-state read.\n' +
      '@LocalBuilder detailBodySlot() { /* ... */ }\n\n' +
      '// trailing closure needs exactly ONE slot\n' +
      'FreezeableContainer({ config: cfg,\n' +
      '                      pulse: $studioPulse }) {\n' +
      "  Text('injected body')\n" +
      '}',
      ['@LocalBuilder pins `this` to the definer', 'Plain @Builder rebinds to the wrapper']),

    new ShowcaseTile('reusable', '@Reusable', 'Node recycling',
      'Pools the node instead of destroying it. aboutToReuse replaces construction.',
      AppColor.SUCCESS,
      '@Reusable\n' +
      '@Component\n' +
      'struct ReusableCardItem {\n' +
      '  aboutToReuse(params: Record<string, Object>) {\n' +
      '    this.expanded = false;   // local @State only\n' +
      '  }\n' +
      '  aboutToRecycle() { /* release handles */ }\n' +
      '}',
      ['Needs LazyForEach to pay off', 'Never re-assign @ObjectLink here']),

    new ShowcaseTile('freeze', 'freezeWhenInactive', 'Component freezing',
      'Suspends state notifications for inactive branches. This IS the freeze API.',
      AppColor.DANGER,
      '@Component({ freezeWhenInactive: true })\n' +
      'struct FreezeableContainer {\n' +
      '  @Link pulse: number;  // keeps ticking; we do not\n' +
      '}',
      ['Hidden TabContent', 'Off-stack Navigation destination', 'LazyForEach cache']),

    new ShowcaseTile('observed', '@Observed / @ObjectLink', 'Nested observation',
      'One observation level per binding. Nest a component to reach the next level.',
      AppColor.ACCENT,
      '@Observed class NestedMetricBadge { score: number }\n' +
      '@Observed class NestedDataItem { badge: NestedMetricBadge }\n\n' +
      '// card sees item.badge = <new>\n' +
      '// card does NOT see item.badge.score = 91\n' +
      '@ObjectLink badge: NestedMetricBadge  // <- second level',
      ['Class decorator + binding decorator', 'Arrays: re-assign, never mutate']),

    new ShowcaseTile('hittest', 'HitTestMode', 'Pointer routing',
      'Desktop pointers need explicit routing so overlays never eat a click.',
      AppColor.VIOLET,
      '// decorative overlay - fully transparent to pointers\n' +
      '.hitTestBehavior(HitTestMode.None)\n\n' +
      '// inert region collapsed into ONE click target\n' +
      '.hitTestBehavior(HitTestMode.Block)\n\n' +
      '// interactive root - descendants stay addressable\n' +
      '.hitTestBehavior(HitTestMode.Default)',
      ['None: self inert, children live', 'Block: self live, children inert'])
  ];
}

@Component
// code-linter-disable-next-line @performance/avoid-overusing-custom-component-check
struct ShowcaseTileCard {
  @Prop tileId: string = '';
  @Prop decorator: string = '';
  @Prop title: string = '';
  @Prop blurb: string = '';
  @Prop accent: string = AppColor.ACCENT;
  @Prop focused: boolean = false;
  onPick?: (id: string) => void;

  build() {
    Stack({ alignContent: Alignment.TopEnd }) {
      Column({ space: AppSize.GAP_S }) {
        DecoratorChip(new ChipSpec(this.decorator, this.accent))
        Text(this.title)
          .tileText(AppColor.TEXT_PRIMARY, AppFont.SUBTITLE, FontWeight.Medium)
          .width('100%')
        Text(this.blurb)
          .tileText(AppColor.TEXT_SECONDARY, AppFont.CAPTION, FontWeight.Normal)
          .width('100%')
        Blank()
        Row({ space: AppSize.GAP_XS }) {
          Column()
            .width(this.focused ? 22 : 10)
            .height(3)
            .borderRadius(AppSize.RADIUS_PILL)
            .backgroundColor(this.focused ? this.accent : AppColor.BORDER_STRONG)
            .animation({ duration: 180, curve: Curve.EaseOut })
          Text(this.focused ? 'inspecting' : 'tap to inspect')
            .tileText(this.focused ? this.accent : AppColor.TEXT_MUTED, AppFont.MICRO,
              FontWeight.Normal)
        }
        .width('100%')
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Start)

      if (this.focused) {
        Column()
          .width('100%')
          .height('100%')
          .borderRadius(AppSize.RADIUS_M)
          .backgroundColor(AppColor.alpha(this.accent, 0.07))
          .hitTestBehavior(HitTestMode.None)
      }
    }
    .width('100%')
    .height('100%')
    .tileSurface()
    .border({
      width: AppSize.BORDER_W,
      color: this.focused ? AppColor.alpha(this.accent, 0.6) : AppColor.BORDER
    })
    .hitTestBehavior(HitTestMode.Block)
    .onClick(() => {
      if (this.onPick !== undefined) {
        this.onPick(this.tileId);
      }
    })
  }
}

@Component
export struct ExtensionShowcaseGrid {
  @Consume('inspectorDense') inspectorDense: boolean;
  @State private focusedId: string = 'styles';
  private readonly tiles: ShowcaseTile[] = buildTiles();

  onInspect?: (tileId: string) => void;

  aboutToAppear(): void {
    this.focusedId = this.tiles[0].id;
  }

  private focusedTile(): ShowcaseTile {
    const focused: string = this.focusedId;
    for (const tile of this.tiles) {
      if (tile.id === focused) {
        return tile;
      }
    }
    return this.tiles[0];
  }

  private pick(id: string): void {
    if (this.focusedId === id) {
      return;
    }
    this.focusedId = id;
    if (this.onInspect !== undefined) {
      this.onInspect(id);
    }
  }

  @LocalBuilder
  detailHeaderSlot(_ctx: SlotContext): void {
    Row({ space: AppSize.GAP_S }) {
      DecoratorChip(new ChipSpec(this.focusedTile().decorator, this.focusedTile().accent))
      Toggle({ type: ToggleType.Switch, isOn: this.inspectorDense })
        .selectedColor(this.focusedTile().accent)
        .width(38)
        .height(20)
        .onChange((isOn: boolean) => {
          this.inspectorDense = isOn;
        })
    }
    .alignItems(VerticalAlign.Center)
  }

  @LocalBuilder
  detailBodySlot(_ctx: SlotContext): void {
    Column({ space: AppSize.GAP_S }) {
      Text(this.focusedTile().blurb)
        .tileText(AppColor.TEXT_SECONDARY, AppFont.BODY, FontWeight.Normal)
        .width('100%')

      Scroll() {
        Text(this.focusedTile().code)
          .codeText(AppColor.TEXT_PRIMARY)
          .width('100%')
      }
      .width('100%')
      .height(this.inspectorDense ? 120 : 176)
      .align(Alignment.TopStart)
      .scrollBar(BarState.Auto)
      .codeSurface()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }

  @LocalBuilder
  detailFooterSlot(_ctx: SlotContext): void {
    Row({ space: AppSize.GAP_S }) {
      ForEach(this.focusedTile().notes, (note: string) => {
        DecoratorChip(new ChipSpec(note, AppColor.TEXT_SECONDARY))
      }, (note: string, index: number) => `${this.focusedId}-note-${index}`)
    }
    .width('100%')
  }

  build() {
    Column({ space: AppSize.GAP_M }) {
      Grid() {
        ForEach(this.tiles, (tile: ShowcaseTile) => {
          GridItem() {
            ShowcaseTileCard({
              tileId: tile.id,
              decorator: tile.decorator,
              title: tile.title,
              blurb: tile.blurb,
              accent: tile.accent,
              focused: this.focusedId === tile.id,
              onPick: (id: string): void => {
                this.pick(id);
              }
            })
          }
        }, (tile: ShowcaseTile) => tile.id)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .rowsTemplate('1fr 1fr')
      .columnsGap(AppSize.GAP_M)
      .rowsGap(AppSize.GAP_M)
      .width('100%')
      .height(this.inspectorDense ? 260 : 300)

      DynamicSlotWrapper({
        slotTitle: this.focusedTile().title,
        slotCaption: `${this.focusedTile().decorator} - live source from this codebase`,
        accent: this.focusedTile().accent,
        dense: this.inspectorDense,
        slotRevision: this.focusedId,
        headerSlot: this.detailHeaderSlot,
        bodySlot: this.detailBodySlot,
        footerSlot: this.detailFooterSlot
      })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
