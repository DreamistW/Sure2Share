import { HistoryItem } from '../model/historyModel';
import { getShareLink } from '../util/ParseLink';
import { HistoryRepository } from '../util/HistoryRepository';
import { copyText, shareText } from '../util/SystemActionUtil';
import {
  getHistoryPlatform,
  getPlatformLabel,
  PLATFORM_ALL,
  PLATFORM_FILTER_OPTIONS,
  PlatformOption
} from '../util/PlatformClassifier';
import { UserSettingsUtil } from '../util/UserSettingsUtil';
import { common } from '@kit.AbilityKit';

@Builder
export function HistoryPageBuilder() {
  History();
}

@Component
struct History {
  pathStack: NavPathStack = new NavPathStack();
  @State searchText: string = '';
  @State selectedPlatform: string = PLATFORM_ALL;
  @State longPressCopyOnlyLink: boolean = false;
  @State historyList: HistoryItem[] = [];
  @State filteredList: HistoryItem[] = [];
  private historyRepository: HistoryRepository = new HistoryRepository();
  private platformOptions: PlatformOption[] = PLATFORM_FILTER_OPTIONS;

  async aboutToAppear() {
    await this.loadLongPressCopySetting();
    await this.loadHistory();
  }

  async loadLongPressCopySetting() {
    try {
      const context = this.getUIContext().getHostContext() as common.UIAbilityContext;
      this.longPressCopyOnlyLink = await UserSettingsUtil.getLongPressCopyOnlyLink(context);
    } catch (err) {
      console.error(`Failed to load long press copy setting. Error: ${JSON.stringify(err)}`);
    }
  }

  // 文本条件交给数据库查询，平台条件再基于结果做内存筛选。
  async loadHistory() {
    try {
      this.historyList = await this.historyRepository.search(this.searchText);
      this.applyPlatformFilter();
    } catch (err) {
      console.error(`Failed to load history. Error: ${JSON.stringify(err)}`);
      this.getUIContext().getPromptAction().showToast({
        message: '加载历史记录失败'
      });
    }
  }

  // 一周内使用相对时间，较早记录退回固定月日以保持列表紧凑。
  formatTime(timestamp: number): string {
    const date = new Date(timestamp);
    const now = new Date();
    const diff = now.getTime() - date.getTime();
    const minutes = Math.floor(diff / 60000);
    const hours = Math.floor(diff / 3600000);
    const days = Math.floor(diff / 86400000);

    if (minutes < 1) {
      return '刚刚';
    } else if (minutes < 60) {
      return `${minutes}分钟前`;
    } else if (hours < 24) {
      return `${hours}小时前`;
    } else if (days < 7) {
      return `${days}天前`;
    } else {
      return date.toLocaleDateString('zh-CN', { month: '2-digit', day: '2-digit' });
    }
  }

  // 搜索条件变化后重查数据库，确保列表仍遵守仓储层的倒序规则。
  async onSearchChange(value: string) {
    this.searchText = value;
    await this.loadHistory();
  }

  applyPlatformFilter() {
    if (this.selectedPlatform === PLATFORM_ALL) {
      this.filteredList = this.historyList;
      return;
    }

    const result: HistoryItem[] = [];
    for (let i = 0; i < this.historyList.length; i++) {
      const item = this.historyList[i];
      if (getHistoryPlatform(item.content) === this.selectedPlatform) {
        result.push(item);
      }
    }
    this.filteredList = result;
  }

  onPlatformTagClick(platformId: string) {
    // 再次点击已选平台等价于清除筛选，“全部”标签自身不执行反选。
    if (this.selectedPlatform === platformId && platformId !== PLATFORM_ALL) {
      this.clearPlatformFilter();
      return;
    }

    this.selectedPlatform = platformId;
    this.applyPlatformFilter();
  }

  clearPlatformFilter() {
    this.selectedPlatform = PLATFORM_ALL;
    this.applyPlatformFilter();
  }

  getEmptyText(): string {
    if (this.selectedPlatform === PLATFORM_ALL) {
      return '暂无历史记录';
    }
    return `暂无${getPlatformLabel(this.selectedPlatform)}历史记录`;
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

  async deleteItem(item: HistoryItem) {
    try {
      await this.historyRepository.delete(item.id);
      // 删除后重新查询，避免手工同步搜索和平台筛选下的两份列表。
      await this.loadHistory();
      this.getUIContext().getPromptAction().showToast({
        message: '删除成功'
      });
    } catch (err) {
      console.error(`Failed to delete item. Error: ${JSON.stringify(err)}`);
      this.getUIContext().getPromptAction().showToast({
        message: '删除失败'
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

  async copyLongPressContent(content: string) {
    // 操作前重读偏好，使关于页刚修改的设置无需重建历史页即可生效。
    await this.loadLongPressCopySetting();
    if (!this.longPressCopyOnlyLink) {
      await this.copyLink(content);
      return;
    }

    const link = await getShareLink(content);
    if (link === '') {
      this.getUIContext().getPromptAction().showToast({
        message: '没有发现分享链接'
      });
      return;
    }
    await this.copyLink(link);
  }

  build() {
    NavDestination() {
      Column() {
        Search({
          value: this.searchText,
          placeholder: '搜索历史记录'
        })
          .searchButton('搜索')
          .onChange((value: string) => {
            this.onSearchChange(value);
          })
          .margin({
            top: 12,
            left: 16,
            right: 16,
            bottom: 12
          })

        Scroll() {
          Row() {
            ForEach(this.platformOptions, (option: PlatformOption) => {
              this.PlatformFilterTag(option);
            }, (option: PlatformOption) => option.id)
          }
          .padding({ left: 16, right: 16 })
        }
        .scrollable(ScrollDirection.Horizontal)
        .scrollBar(BarState.Off)
        .width('100%')
        .margin({ bottom: 8 })

        if (this.filteredList.length > 0) {
          List({ space: 8 }) {
            ForEach(this.filteredList, (item: HistoryItem) => {
              ListItem() {
                this.HistoryItemBuilder(item);
              }
              .swipeAction({
                end: {
                  builder: () => {
                    this.ActionBuilder(item);
                  },
                },
                edgeEffect: SwipeEdgeEffect.None
              })
            }, (item: HistoryItem) => item.id)
          }
          .width('100%')
          .layoutWeight(1)
        } else {
          Column() {
            Text(this.getEmptyText())
              .fontSize(16)
              .fontColor('#999999')
          }
          .width('100%')
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        }
      }
      .width('100%')
      .height('100%')
    }
    .title('历史记录')
  }

  @Builder
  PlatformFilterTag(option: PlatformOption) {
    Row() {
      Text(option.label)
        .fontSize(14)
        .fontColor(this.selectedPlatform === option.id ? '#FFFFFF' : '#333333')

      if (this.selectedPlatform === option.id && option.id !== PLATFORM_ALL) {
        Text('×')
          .fontSize(16)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Bold)
          .margin({ left: 6 })
      }
    }
    .padding({
      left: 12,
      right: this.selectedPlatform === option.id && option.id !== PLATFORM_ALL ? 10 : 12,
      top: 6,
      bottom: 6
    })
    .borderRadius(16)
    .backgroundColor(this.selectedPlatform === option.id ? '#007DFF' : '#F2F3F5')
    .margin({ right: 8 })
    .onClick(() => {
      this.onPlatformTagClick(option.id);
    })
  }

  @Builder
  HistoryItemBuilder(item: HistoryItem) {
    Row() {
      Column() {
        Text(item.content)
          .fontSize(16)
          .maxLines(5)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .align(Alignment.Start)
          .width('100%')
          .padding({ right: 12 })

        Row() {
          Text(this.formatTime(item.timestamp))
            .fontSize(12)
            .fontColor('#999999')

          Text(getPlatformLabel(getHistoryPlatform(item.content)))
            .fontSize(12)
            .fontColor('#007DFF')
            .margin({ left: 12 })
        }
          .width('100%')
          .margin({ top: 8 })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding({
        left: 16,
        right: 16,
        top: 12,
        bottom: 12
      })
    }
    .width('100%')
    .borderRadius(8)
    .margin({ left: 16, right: 16 })
    .gesture(
      LongPressGesture()
        .onAction(() => {
          this.copyLongPressContent(item.content);
        })
    )
  }

  @Builder
  ActionBuilder(item: HistoryItem) {
    Column() {
      Button('复制')
        .type(ButtonType.Normal)
        .backgroundColor('#007DFF')
        .width(80)
        .height('33%')
        .bindMenu([
          {
            value: '复制完整内容',
            action: () => {
              this.copyLink(item.content);
            }
          },
          {
            value: '仅复制链接',
            action: async () => {
              const link: string = await getShareLink(item.content);
              this.copyLink(link);
            }
          }
        ])

      Button('分享')
        .type(ButtonType.Normal)
        .backgroundColor('#FFA500')
        .width(80)
        .height('33%')
        .bindMenu([
          {
            value: '分享完整内容',
            action: () => {
              this.shareLink(item.content, false);
            }
          },
          {
            value: '仅分享链接',
            action: async () => {
              const link: string = await getShareLink(item.content);
              this.shareLink(link, true);
            }
          }
        ])

      Button('删除')
        .type(ButtonType.Normal)
        .backgroundColor('#FF3B30')
        .width(80)
        .height('33%')
        .onClick(() => {
          this.deleteItem(item);
        })
    }
    .width(80)
    .height('100%')
  }
}
