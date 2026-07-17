import { getFullLink, getShareLink, replaceOutputText } from './ParseLink';

// 编排“提取、展开、回填”三阶段，并用稳定错误码隔离底层失败与页面提示文案。
export class LinkService {
  async convertContent(content: string): Promise<string> {
    const shareLink = await getShareLink(content);
    // 三个错误码是 LinkService 与页面层的约定，不应替换为底层异常文本。
    if (shareLink === '') {
      throw new Error('NO_SHARE_LINK');
    }

    const fullLink = await getFullLink(shareLink);
    if (fullLink === '') {
      throw new Error('GET_FULL_LINK_FAILED');
    }

    const outputText = await replaceOutputText(content, fullLink);
    if (outputText === '') {
      throw new Error('REPLACE_LINK_FAILED');
    }

    return outputText;
  }
}
