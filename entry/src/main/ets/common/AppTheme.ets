export class AppColor {
  static readonly BACKDROP: string = '#FF070B16';
  static readonly SURFACE: string = '#FF0E1526';
  static readonly SURFACE_RAISED: string = '#FF141D33';
  static readonly SURFACE_SUNKEN: string = '#FF0A0F1D';

  static readonly BORDER: string = '#FF22304C';
  static readonly BORDER_STRONG: string = '#FF33456B';

  static readonly ACCENT: string = '#FF35D0E8';
  static readonly VIOLET: string = '#FF7C5CFF';
  static readonly SUCCESS: string = '#FF3ED598';
  static readonly WARNING: string = '#FFFFB020';
  static readonly DANGER: string = '#FFFF5C7A';

  static readonly TEXT_PRIMARY: string = '#FFE9EFFA';
  static readonly TEXT_SECONDARY: string = '#FF9BA9C8';
  static readonly TEXT_MUTED: string = '#FF66738F';
  static readonly TEXT_INVERSE: string = '#FF06101C';

  static readonly TRANSPARENT: string = '#00000000';

  static alpha(argb: string, opacity: number): string {
    const clamped: number = Math.max(0, Math.min(1, opacity));
    const channel: number = Math.round(clamped * 255);
    const hex: string = channel.toString(16).toUpperCase().padStart(2, '0');
    return `#${hex}${argb.substring(3)}`;
  }
}

export class AppSize {
  static readonly RAIL_WIDTH: number = 236;
  static readonly INSPECTOR_WIDTH: number = 372;
  static readonly HEADER_HEIGHT: number = 66;
  static readonly STATUS_BAR_HEIGHT: number = 34;
  static readonly TAB_STRIP_HEIGHT: number = 54;

  static readonly RADIUS_S: number = 6;
  static readonly RADIUS_M: number = 10;
  static readonly RADIUS_L: number = 16;
  static readonly RADIUS_PILL: number = 999;

  static readonly GAP_XS: number = 4;
  static readonly GAP_S: number = 8;
  static readonly GAP_M: number = 14;
  static readonly GAP_L: number = 20;

  static readonly BORDER_W: number = 1;
  static readonly CARD_HEIGHT_COMPACT: number = 84;
  static readonly CARD_HEIGHT_REGULAR: number = 112;
  static readonly CARD_HEIGHT_COMFORTABLE: number = 138;
}

export class AppFont {
  static readonly DISPLAY: number = 21;
  static readonly TITLE: number = 16;
  static readonly SUBTITLE: number = 14;
  static readonly BODY: number = 13;
  static readonly CAPTION: number = 11;
  static readonly MICRO: number = 10;
  static readonly CODE: number = 12;
}

export class AppMotion {
  static readonly FAST: number = 140;
  static readonly BASE: number = 240;
}
