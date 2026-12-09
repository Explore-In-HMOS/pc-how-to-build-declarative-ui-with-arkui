import { describe, beforeAll, beforeEach, afterEach, afterAll, it, expect } from '@ohos/hypium';
import { AppColor } from '../main/ets/common/AppTheme';

export default function localUnitTest() {
  describe('localUnitTest', () => {
    beforeAll(() => {
    });
    beforeEach(() => {
    });
    afterEach(() => {
    });
    afterAll(() => {
    });

    it('every design token is a 9-character #AARRGGBB literal', 0, () => {
      const tokens: string[] = [
        AppColor.BACKDROP, AppColor.SURFACE, AppColor.SURFACE_SUNKEN,
        AppColor.BORDER, AppColor.ACCENT, AppColor.SUCCESS, AppColor.WARNING,
        AppColor.DANGER, AppColor.TEXT_PRIMARY, AppColor.TEXT_SECONDARY,
        AppColor.TEXT_MUTED, AppColor.TEXT_INVERSE, AppColor.TRANSPARENT
      ];
      for (const token of tokens) {
        expect(token.length).assertEqual(9);
        expect(token.charAt(0)).assertEqual('#');
        expect(/^#[0-9A-F]{8}$/.test(token)).assertTrue();
      }
    });

    it('opaque tokens carry alpha FF in the leading byte', 0, () => {
      expect(AppColor.ACCENT.substring(1, 3)).assertEqual('FF');
      expect(AppColor.BACKDROP.substring(1, 3)).assertEqual('FF');
      expect(AppColor.TRANSPARENT.substring(1, 3)).assertEqual('00');
    });

    it('alpha() rewrites only the leading alpha byte', 0, () => {
      const derived: string = AppColor.alpha(AppColor.ACCENT, 0.5);
      expect(derived.length).assertEqual(9);
      expect(derived.substring(3)).assertEqual(AppColor.ACCENT.substring(3));
      expect(derived.substring(1, 3)).assertEqual('80');
    });

    it('alpha() clamps out-of-range opacity instead of emitting a bad literal', 0, () => {
      expect(AppColor.alpha(AppColor.ACCENT, 2).substring(1, 3)).assertEqual('FF');
      expect(AppColor.alpha(AppColor.ACCENT, -1).substring(1, 3)).assertEqual('00');
      expect(AppColor.alpha(AppColor.ACCENT, 0.06).length).assertEqual(9);
      expect(AppColor.alpha(AppColor.ACCENT, 0.06).substring(1, 3)).assertEqual('0F');
    });
  });
}
