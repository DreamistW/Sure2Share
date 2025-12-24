import { bundleManager } from '@kit.AbilityKit';
import { Want } from '@kit.AbilityKit';
import { common } from '@kit.AbilityKit';

@Builder
export function AboutPageBuilder() {
  About();
}

@Component
struct About {
  pathStack: NavPathStack = new NavPathStack();
  @State versionName: string = '1.0.0';
  @State icpNumber: string = 'xxx'; // ICP备案号，请替换为实际备案号

  aboutToAppear() {
    this.getVersionName();
  }

  // 获取应用版本号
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

  // 打开ICP备案网站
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

  // 打开邮箱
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
        // 应用图标
        Image($r('app.media.icon'))
          .width(120)
          .height(120)
          .borderRadius(24)
          .margin({ top: 60, bottom: 40 })

        // 应用名称
        Text('安心分享')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .margin({ bottom: 16 })

        // 版本号
        Text(`版本号：${this.versionName}`)
          .fontSize(16)
          .margin({ bottom: 12 })

        // ICP备案号（超链接）
        // Row() {
        //   Text('ICP备案号：')
        //     .fontSize(16)
        //   Text(this.icpNumber)
        //     .fontSize(16)
        //     .fontColor('#007DFF')
        //     .decoration({ type: TextDecorationType.Underline })
        //     .onClick(() => {
        //       this.openIcpWebsite();
        //     })
        // }
        // .margin({ bottom: 12 })

        // 作者邮箱（超链接）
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
      }
      .width('100%')
      .height('100%')
      .justifyContent(FlexAlign.Start)
      .alignItems(HorizontalAlign.Center)
      .padding({ top: 20, left: 20, right: 20, bottom: 20 })
    }
    .title('关于')
  }
}