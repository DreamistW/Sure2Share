import { bundleManager } from '@kit.AbilityKit';
import { Want } from '@kit.AbilityKit';
import { common } from '@kit.AbilityKit';
import { UserSettingsUtil } from '../util/UserSettingsUtil';

@Builder
export function AboutPageBuilder() {
  About();
}

@Component
struct About {
  pathStack: NavPathStack = new NavPathStack();
  @State versionName: string = '1.0.0';
  @State icpNumber: string = '';
  @State longPressCopyOnlyLink: boolean = false;

  aboutToAppear() {
    this.getVersionName();
    this.loadLongPressCopySetting();
  }

  // 读取包元数据失败时保留初始版本号，不影响关于页其它设置项。
  async getVersionName() {
    try {
      const bundleFlags = bundleManager.BundleFlag.GET_BUNDLE_INFO_DEFAULT;
      const bundleInfo = await bundleManager.getBundleInfoForSelf(bundleFlags);
      if (bundleInfo && bundleInfo.versionName) {
        this.versionName = bundleInfo.versionName;
      }
    } catch (err) {
      console.error(`Failed to get version name. Error: ${JSON.stringify(err)}`);
    }
  }

  async loadLongPressCopySetting() {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.longPressCopyOnlyLink = await UserSettingsUtil.getLongPressCopyOnlyLink(context);
    } catch (err) {
      console.error(`Failed to load long press copy setting. Error: ${JSON.stringify(err)}`);
    }
  }

  async onLongPressCopySettingChange(enabled: boolean) {
    // UI 先乐观更新；持久化失败必须回滚，避免界面状态与实际偏好不一致。
    const previousValue = this.longPressCopyOnlyLink;
    this.longPressCopyOnlyLink = enabled;
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      await UserSettingsUtil.setLongPressCopyOnlyLink(context, enabled);
    } catch (err) {
      this.longPressCopyOnlyLink = previousValue;
      console.error(`Failed to save long press copy setting. Error: ${JSON.stringify(err)}`);
      this.getUIContext().getPromptAction().showToast({
        message: '设置保存失败'
      });
    }
  }

  // 外部跳转同时处理同步上下文异常和 startAbility 的异步拒绝。
  openIcpWebsite() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      if (!context) {
        this.getUIContext().getPromptAction().showToast({
          message: '无法打开网站'
        });
        return;
      }
      const want: Want = {
        uri: 'https://beian.miit.gov.cn'
      };
      context.startAbility(want).catch((err: Error) => {
        console.error(`Failed to open ICP website. Error: ${err.message}`);
        this.getUIContext().getPromptAction().showToast({
          message: '无法打开网站'
        });
      });
    } catch (err) {
      console.error(`Failed to open ICP website. Error: ${JSON.stringify(err)}`);
      this.getUIContext().getPromptAction().showToast({
        message: '无法打开网站'
      });
    }
  }

  // 邮件 URI 交给系统匹配处理应用，无可用处理方时统一提示失败。
  openEmail() {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      if (!context) {
        this.getUIContext().getPromptAction().showToast({
          message: '无法打开邮箱'
        });
        return;
      }
      const want: Want = {
        uri: 'mailto:yume.w@outlook.com'
      };
      context.startAbility(want).catch((err: Error) => {
        console.error(`Failed to open email. Error: ${err.message}`);
        this.getUIContext().getPromptAction().showToast({
          message: '无法打开邮箱'
        });
      });
    } catch (err) {
      console.error(`Failed to open email. Error: ${JSON.stringify(err)}`);
      this.getUIContext().getPromptAction().showToast({
        message: '无法打开邮箱'
      });
    }
  }

  build() {
    NavDestination() {
      Column() {
        Image($r('app.media.icon'))
          .width(120)
          .height(120)
          .borderRadius(24)
          .margin({ top: 60, bottom: 40 })

        Text('安心分享')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 16 })

        Text(`版本号：${this.versionName}`)
          .fontSize(16)
          .margin({ bottom: 12 })

        Row() {
          Text('作者邮箱：')
            .fontSize(16)
          Text('yume.w@outlook.com')
            .fontSize(16)
            .fontColor('#007DFF')
            .decoration({ type: TextDecorationType.Underline })
            .onClick(() => {
              this.openEmail();
            })
        }
        .margin({ bottom: 12 })

        Row() {
          Column() {
            Text('长按历史记录仅复制链接')
              .fontSize(16)
              .width('100%')

            Text(this.longPressCopyOnlyLink ? '开启后长按历史记录只复制链接' : '关闭时长按历史记录复制完整内容')
              .fontSize(12)
              .fontColor('#999999')
              .margin({ top: 4 })
              .width('100%')
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Toggle({ type: ToggleType.Switch, isOn: this.longPressCopyOnlyLink })
            .onChange((isOn: boolean) => {
              this.onLongPressCopySettingChange(isOn);
            })
        }
        .width('100%')
        .margin({ top: 20 })
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)
      .padding({
        top: 20,
        left: 20,
        right: 20,
        bottom: 20
      })
    }
    .title('关于')
  }
}
