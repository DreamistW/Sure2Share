import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { DatabaseUtil } from '../util/DatabaseUtil';
import {
  createSharedContentPayload,
  getPendingSharedContent,
  getSharedContentFromWant,
  setPendingSharedContent,
  SHARED_CONTENT_EVENT
} from '../util/ShareReceiveUtil';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  private windowStageLoaded: boolean = false;

  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    // 数据库初始化失败不阻断首页加载，具体历史操作再向用户反馈失败。
    try {
      await DatabaseUtil.init(this.context);
    } catch (err) {
      console.error(`Failed to init database. Error: ${JSON.stringify(err)}`);
    }
    await this.cacheSharedWant(want);
  }

  onNewWant(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onNewWant');
    // 已运行实例收到新分享时复用同一缓存协议，不重新创建页面。
    this.cacheSharedWant(want);
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
      this.windowStageLoaded = true;
      // 页面加载完成后补发冷启动期间缓存的分享内容。
      this.emitPendingSharedContent();
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
    this.windowStageLoaded = false;
  }

  onForeground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }

  private async cacheSharedWant(want: Want): Promise<void> {
    try {
      const sharedContent = await getSharedContentFromWant(want);
      if (sharedContent === '') {
        return;
      }

      // 单槽缓存采用最后一次分享覆盖前一次；首页负责消费并清空。
      setPendingSharedContent(sharedContent);
      this.emitPendingSharedContent();
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to get shared data. Cause: %{public}s', JSON.stringify(err));
    }
  }

  private emitPendingSharedContent(): void {
    // EventHub 只能在页面就绪后通知；未就绪时内容继续留在暂存槽中。
    if (!this.windowStageLoaded) {
      return;
    }

    const sharedContent = getPendingSharedContent();
    if (sharedContent === '') {
      return;
    }

    this.context.eventHub.emit(SHARED_CONTENT_EVENT, createSharedContentPayload(sharedContent));
  }
}
