import { pasteboard, BusinessError } from '@kit.BasicServicesKit';
import { common } from '@kit.AbilityKit';
import { getShareLink } from '../util/ParseLink';
import { inputMethod } from '@kit.IMEKit';
import { LinkService } from '../util/LinkService';
import { HistoryRepository } from '../util/HistoryRepository';
import { copyText, shareText } from '../util/SystemActionUtil';
import {
  clearPendingSharedContent,
  consumePendingSharedContent,
  SHARED_CONTENT_EVENT,
  SharedContentPayload
} from '../util/ShareReceiveUtil';

@Entry
@Component
struct Index {
  @State hint: string =
    '这是一款帮你整理分享链接的应用，你可以把分享链接复制到这里。\n目前支持淘宝、京东、哔哩哔哩、小红书、抖音等平台的分享链接。';
  @State inputText: string = '';
  @State outputText: string = '';
  private linkService: LinkService = new LinkService();
  private historyRepository: HistoryRepository = new HistoryRepository();
  private sharedContentEventRegistered: boolean = false;
  private sharedContentListener: Function = (payload: SharedContentPayload) => {
    this.handleSharedContent(payload.content);
  }
  pathInfos: NavPathStack = new NavPathStack();
  indexBtn: NavigationMenuItem = {
    'value': 'Index',
    'icon': 'resources/base/media/house_fill.svg',
    'action': () => {
      this.getUIContext().getPromptAction().showToast({
        message: `已经在主页了`
      });
    }
  }
  historyBtn: NavigationMenuItem = {
    'value': 'History',
    'icon': 'resources/base/media/history_fill.svg',
    'action': () => {
      this.pathInfos.pushPath({ name: 'History' });
    }
  }
  aboutBtn: NavigationMenuItem = {
    'value': 'About',
    'icon': 'resources/base/media/about_fill.svg',
    'action': () => {
      this.pathInfos.pushPath({ name: 'About' });
    }
  }

  aboutToAppear() {
    // 监听处理运行期分享，暂存槽处理监听建立前到达的冷启动分享。
    this.registerSharedContentListener();
    const pendingSharedContent = consumePendingSharedContent();
    if (pendingSharedContent !== '') {
      this.handleSharedContent(pendingSharedContent);
    }
  }

  registerSharedContentListener() {
    // 页面重复出现时不得重复注册，否则同一分享会触发多次转换和历史写入。
    if (this.sharedContentEventRegistered) {
      return;
    }

    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      context.eventHub.on(SHARED_CONTENT_EVENT, this.sharedContentListener);
      this.sharedContentEventRegistered = true;
    } catch (err) {
      console.error(`Failed to register shared content listener. Error: ${JSON.stringify(err)}`);
    }
  }

  async handleSharedContent(content: string) {
    const sharedContent = content.trim();
    if (sharedContent === '') {
      return;
    }

    // 接管分享后清除 Ability 暂存并回到首页根路径，再启动与手动输入相同的转换流程。
    clearPendingSharedContent();
    this.pathInfos.clear(false);
    this.inputText = sharedContent;
    this.outputText = '';
    await this.convertLink();
  }

  async convertLink() {
    try {
      this.outputText = await this.linkService.convertContent(this.inputText);
    } catch (err) {
      const error = err as Error;
      this.getUIContext().getPromptAction().showToast({
        message: this.getConvertErrorMessage(error.message)
      });
      return;
    }

    // 转换结果先对用户生效；历史持久化失败只降级提示，不撤销成功结果。
    try {
      await this.historyRepository.add(this.outputText);
      this.getUIContext().getPromptAction().showToast({
        message: `转换成功, 已保存至历史记录`
      });
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to save history. Error: ${error.message}`);
      this.getUIContext().getPromptAction().showToast({
        message: `转换成功, 保存历史记录失败`
      });
    }
  }

  getConvertErrorMessage(errorMessage: string): string {
    // LinkService 的稳定错误码在页面边界转换为用户可读文案。
    if (errorMessage === 'NO_SHARE_LINK') {
      return '没有发现分享链接';
    }
    if (errorMessage === 'GET_FULL_LINK_FAILED') {
      return '获取完整链接失败';
    }
    if (errorMessage === 'REPLACE_LINK_FAILED') {
      return '替换链接失败';
    }
    return '转换分享链接失败';
  }

  async copyLink(text: string) {
    if (text == "") {
      this.getUIContext().getPromptAction().showToast({
        message: `请先转换分享链接`
      });
      return;
    }
    try {
      await copyText(text);
      this.getUIContext().getPromptAction().showToast({
        message: `复制成功`
      });
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to set paste data. Message is ${error.message}.`);
      this.getUIContext().getPromptAction().showToast({
        message: `复制失败, 错误信息: ${error.message}`
      });
    }
  }

  async shareLink(text: string, shareLink: boolean) {
    if (text == "") {
      this.getUIContext().getPromptAction().showToast({
        message: `请先转换分享链接`
      });
      return;
    }
    try {
      await shareText(this.getUIContext(), text, shareLink);
    } catch (err) {
      const error = err as Error;
      console.error(`Failed to show share panel. Message is ${error.message}.`);
      this.getUIContext().getPromptAction().showToast({
        message: `分享失败, 错误信息: ${error.message}`
      });
    }
  }

  build() {
    Navigation(this.pathInfos) {
      Column() {
        Text(this.hint)
          .alignRules({
            middle: { anchor: '__container__', align: HorizontalAlign.Center }
          })
          .margin({
            left: "5%",
            right: "5%",
            bottom: "10%"
          })
        Text('粘贴分享链接')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .align(Alignment.Start)
          .width('90%')

        TextArea({ text: this.inputText })
          .id('beforeLink')
          .height('20%')
          .width('90%')
          .margin({ top: 12, bottom: 12 })
          .onChange((value: string) => {
            this.inputText = value;
          })

        Row() {
          PasteButton()
            .width('30%')
            .height('6%')
            .onClick((event: ClickEvent, result: PasteButtonOnClickResult) => {
              if (PasteButtonOnClickResult.SUCCESS === result) {
                pasteboard.getSystemPasteboard()
                  .getData(async (err: BusinessError, pasteData: pasteboard.PasteData) => {
                    if (err) {
                      console.error(`Failed to get paste data. Code is ${err.code}, message is ${err.message}.`);
                      return;
                    }
                    this.inputText = pasteData.getPrimaryText();
                    this.convertLink();
                  })
              }
            })
          Button('转换')
            .margin({ left: '7%' })
            .width('30%')
            .height('6%')
            .onClick(() => {
              try {
                inputMethod.getController().stopInputSession();
              } catch (err) {
                const error = err as BusinessError;
                console.error(`Failed to stop input session. Code is ${error.code}, message is ${error.message}.`);
                return;
              }
              this.convertLink();
            })
        }

        Text('转换后的链接')
          .id('afterLink')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .align(Alignment.Start)
          .width('90%')
          .margin({ top: 40 })

        TextArea({ text: this.outputText })
          .height('20%')
          .width('90%')
          .margin({ top: 12 })
          .focusable(false)

        Row() {
          Button('复制')
            .margin(12)
            .width('30%')
            .bindMenu([
              {
                value: '复制完整内容',
                action: () => {
                  this.copyLink(this.outputText);
                }
              },
              {
                value: '仅复制链接',
                action: async () => {
                  const link: string = await getShareLink(this.outputText);
                  this.copyLink(link);
                }
              }
            ])

          Button('分享')
            .margin(12)
            .width('30%')
            .bindMenu([
              {
                value: '分享完整内容',
                action: () => {
                  this.shareLink(this.outputText, false);
                }
              },
              {
                value: '仅分享链接',
                action: async () => {
                  const link: string = await getShareLink(this.outputText);
                  this.shareLink(link, true);
                }
              }
            ])
        }
      }
      .padding(20)
      .height('100%')
      .width('100%')
    }
    .title('主页')
    .titleMode(NavigationTitleMode.Mini)
    .menus([this.historyBtn, this.aboutBtn])
    .hideBackButton(true)
    .mode(NavigationMode.Stack)
  }
}
