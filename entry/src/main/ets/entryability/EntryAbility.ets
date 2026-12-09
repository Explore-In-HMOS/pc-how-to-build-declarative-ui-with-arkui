import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { display, window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { AppColor } from '../common/AppTheme';
import { StudioLog } from '../common/StudioLog';
import { DeclarativeUIStudioViewModel } from '../viewmodel/DeclarativeUIStudioViewModel';

const DESIGN_WIDTH_VP: number = 1440;
const DESIGN_HEIGHT_VP: number = 900;
const MIN_WIDTH_VP: number = 1024;
const MIN_HEIGHT_VP: number = 680;
const MAX_SCREEN_FRACTION: number = 0.92;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext()
        .setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.error('EntryAbility',
        `setColorMode failed: ${businessError.code} ${businessError.message}`);
    }

    AppStorage.setOrCreate<number>('studioBootTime', Date.now());
    AppStorage.setOrCreate<string>('studioLaunchReason', launchParam.launchReason.toString());

    StudioLog.info('EntryAbility', `onCreate (${want.abilityName})`);
  }

  onDestroy(): void {
    DeclarativeUIStudioViewModel.shared().dispose();
    StudioLog.info('EntryAbility', 'onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (error) => {
      if (error.code) {
        StudioLog.error('EntryAbility', `loadContent failed: ${JSON.stringify(error)}`);
        return;
      }
      StudioLog.info('EntryAbility', 'content loaded');
      this.applyDesktopWindowMetrics(windowStage);
    });
  }

  onWindowStageDestroy(): void {
    StudioLog.info('EntryAbility', 'onWindowStageDestroy');
  }

  onForeground(): void {
    StudioLog.info('EntryAbility', 'onForeground');
  }

  onBackground(): void {
    DeclarativeUIStudioViewModel.shared().stopStream();
    StudioLog.info('EntryAbility', 'onBackground - telemetry stream paused');
  }

  private applyDesktopWindowMetrics(windowStage: window.WindowStage): void {
    let mainWindow: window.Window;
    try {
      mainWindow = windowStage.getMainWindowSync();
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.error('EntryAbility',
        `getMainWindowSync failed: ${businessError.code} ${businessError.message}`);
      return;
    }

    try {
      mainWindow.setWindowBackgroundColor(AppColor.BACKDROP);
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.warn('EntryAbility',
        `setWindowBackgroundColor skipped: ${businessError.code} ${businessError.message}`);
    }

    let density: number = 1;
    let screenWidthPx: number = DESIGN_WIDTH_VP;
    let screenHeightPx: number = DESIGN_HEIGHT_VP;
    try {
      const defaultDisplay: display.Display = display.getDefaultDisplaySync();
      density = defaultDisplay.densityPixels;
      screenWidthPx = defaultDisplay.width;
      screenHeightPx = defaultDisplay.height;
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.warn('EntryAbility', `display query failed: ${businessError.code}`);
    }

    const targetWidthPx: number = Math.round(Math.min(
      DESIGN_WIDTH_VP * density, screenWidthPx * MAX_SCREEN_FRACTION));
    const targetHeightPx: number = Math.round(Math.min(
      DESIGN_HEIGHT_VP * density, screenHeightPx * MAX_SCREEN_FRACTION));

    try {
      mainWindow.setWindowLimits({
        minWidth: Math.round(MIN_WIDTH_VP * density),
        minHeight: Math.round(MIN_HEIGHT_VP * density)
      }).catch((error: BusinessError) => {
        StudioLog.warn('EntryAbility', `setWindowLimits unsupported: ${error.message}`);
      });
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.warn('EntryAbility', `setWindowLimits skipped: ${businessError.code}`);
    }

    try {
      mainWindow.resize(targetWidthPx, targetHeightPx).then(() => {
        StudioLog.info('EntryAbility',
          `window ${targetWidthPx}x${targetHeightPx}px @${density}x ` +
          `= ${Math.round(targetWidthPx / density)}x${Math.round(targetHeightPx / density)}vp`);
      }).catch((error: BusinessError) => {
        StudioLog.warn('EntryAbility', `resize unsupported: ${error.message}`);
      });
    } catch (error) {
      const businessError: BusinessError = error as BusinessError;
      StudioLog.warn('EntryAbility', `resize skipped: ${businessError.code}`);
    }
  }
}
