import { describe, it, expect } from '@ohos/hypium';
import { cleanTaobaoItemUrl, getFullLink, getShareLink, replaceOutputText } from '../main/ets/util/ParseLink';

export default function parseLinkTest() {
  describe('parseLinkTest', () => {
    it('extractsFirstShareLink', 0, async () => {
      const link = await getShareLink('复制这条分享文案 https://v.douyin.com/abc123/ 后打开应用');
      expect(link).assertEqual('https://v.douyin.com/abc123/');
    });

    it('returnsEmptyWhenNoShareLinkExists', 0, async () => {
      const link = await getShareLink('这条分享文案里没有链接');
      expect(link).assertEqual('');
    });

    it('replacesShareLinkInOriginalText', 0, async () => {
      const output = await replaceOutputText('商品链接 https://tb.cn/a123 快看看', 'https://item.taobao.com/item.htm?id=1');
      expect(output).assertEqual('商品链接 https://item.taobao.com/item.htm?id=1 快看看');
    });

    it('keepsOnlyIdWhenTaobaoItemIdIsFirstQueryParam', 0, () => {
      const output = cleanTaobaoItemUrl('https://item.taobao.com/item.htm?id=123456&spm=a21n57.1.0.0&abbucket=1');
      expect(output).assertEqual('https://item.taobao.com/item.htm?id=123456');
    });

    it('keepsOnlyIdWhenTaobaoItemIdIsMiddleQueryParam', 0, () => {
      const output = cleanTaobaoItemUrl('https://item.taobao.com/item.htm?spm=a21n57.1.0.0&id=987654&ns=1&abbucket=1');
      expect(output).assertEqual('https://item.taobao.com/item.htm?id=987654');
    });

    it('handlesEscapedTaobaoQuerySeparator', 0, () => {
      const output = cleanTaobaoItemUrl('https://item.taobao.com/item.htm?spm=a21n57.1.0.0\\u0026id=24680\\u0026ns=1');
      expect(output).assertEqual('https://item.taobao.com/item.htm?id=24680');
    });

    it('cleansFullTaobaoItemLinkWithoutNetworkRequest', 0, async () => {
      const output = await getFullLink('https://item.taobao.com/item.htm?spm=a21n57.1.0.0&id=13579&skuId=1');
      expect(output).assertEqual('https://item.taobao.com/item.htm?id=13579');
    });

    it('returnsEmptyWhenTaobaoItemIdIsMissing', 0, () => {
      const output = cleanTaobaoItemUrl('https://item.taobao.com/item.htm?spm=a21n57.1.0.0&abbucket=1');
      expect(output).assertEqual('');
    });
  });
}
