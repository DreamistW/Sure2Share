import { describe, it, expect } from '@ohos/hypium';
import {
  getHistoryPlatform,
  PLATFORM_BILIBILI,
  PLATFORM_DOUYIN,
  PLATFORM_JD,
  PLATFORM_OTHER,
  PLATFORM_TAOBAO,
  PLATFORM_XIAOHONGSHU
} from '../main/ets/util/PlatformClassifier';

export default function platformClassifierTest() {
  describe('platformClassifierTest', () => {
    it('recognizesTaobaoItemLink', 0, () => {
      const platform = getHistoryPlatform('商品链接 https://item.taobao.com/item.htm?id=123456 快看看');
      expect(platform).assertEqual(PLATFORM_TAOBAO);
    });

    it('recognizesJdItemLink', 0, () => {
      const platform = getHistoryPlatform('京东链接 https://item.jd.com/10001.html');
      expect(platform).assertEqual(PLATFORM_JD);
    });

    it('recognizesBilibiliLink', 0, () => {
      const platform = getHistoryPlatform('视频链接 https://www.bilibili.com/video/BV123');
      expect(platform).assertEqual(PLATFORM_BILIBILI);
    });

    it('recognizesXiaohongshuLink', 0, () => {
      const platform = getHistoryPlatform('笔记链接 https://www.xiaohongshu.com/explore/123');
      expect(platform).assertEqual(PLATFORM_XIAOHONGSHU);
    });

    it('recognizesDouyinLink', 0, () => {
      const platform = getHistoryPlatform('抖音链接 https://www.douyin.com/video/123');
      expect(platform).assertEqual(PLATFORM_DOUYIN);
    });

    it('usesOtherForUnknownWebsite', 0, () => {
      const platform = getHistoryPlatform('普通链接 https://example.com/article/1');
      expect(platform).assertEqual(PLATFORM_OTHER);
    });

    it('usesOtherWhenNoLinkExists', 0, () => {
      const platform = getHistoryPlatform('没有链接的历史记录');
      expect(platform).assertEqual(PLATFORM_OTHER);
    });
  });
}
