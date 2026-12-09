import { ComponentStatus } from './ComponentStatusEnum';

@Observed
export class FreezeToggleConfig {
  readonly key: string;
  readonly accent: string;
  label: string;
  description: string;
  frozen: boolean;
  blockDescendantHitTest: boolean;
  activations: number;
  status: ComponentStatus;

  constructor(key: string, label: string, description: string, accent: string, frozen: boolean,
              blockDescendantHitTest: boolean) {
    this.key = key;
    this.accent = accent;
    this.label = label;
    this.description = description;
    this.frozen = frozen;
    this.blockDescendantHitTest = blockDescendantHitTest;
    this.activations = 0;
    this.status = frozen ? ComponentStatus.FROZEN : ComponentStatus.ACTIVE;
  }

  toggle(): boolean {
    this.frozen = !this.frozen;
    this.activations += 1;
    this.status = this.frozen ? ComponentStatus.FROZEN : ComponentStatus.ACTIVE;
    return this.frozen;
  }

  setFrozen(frozen: boolean): boolean {
    if (this.frozen === frozen) {
      return false;
    }
    this.frozen = frozen;
    this.activations += 1;
    this.status = frozen ? ComponentStatus.FROZEN : ComponentStatus.ACTIVE;
    return true;
  }

  statusLabel(): string {
    return this.frozen ? 'FROZEN' : 'LIVE';
  }

  hitTestLabel(): string {
    return this.blockDescendantHitTest ? 'HitTestMode.Block' : 'HitTestMode.Default';
  }
}

export class FreezeToggleFactory {
  static createDefaults(accents: string[]): FreezeToggleConfig[] {
    return [
      new FreezeToggleConfig(
        'pipeline-monitor',
        'Pipeline Monitor',
        'Recycle-pool histogram, rebuilt on every page pulse while live.',
        accents[0], false, true
      ),
      new FreezeToggleConfig(
        'telemetry-graph',
        'Telemetry Graph',
        'Rolling counter plot - the heaviest subtree in the console.',
        accents[1], true, false
      ),
      new FreezeToggleConfig(
        'layout-tree',
        'Layout Tree Probe',
        'Synthetic 48-node layout walk that makes render cost visible.',
        accents[2], false, true
      ),
      new FreezeToggleConfig(
        'render-budget',
        'Render Budget Meter',
        'Per-tick build budget. Gated by default to show the delta.',
        accents[3], true, false
      )
    ];
  }
}
