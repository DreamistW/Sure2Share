import { http } from '@kit.NetworkKit';

// 分享文案可能混有标题和口令，转换链路只处理其中第一个 HTTP(S) 地址。
export async function getShareLink(content: string): Promise<string> {
  const urlRegex = /https?:\/\/[^\s\u4e00-\u9fa5]+/;
  const match = urlRegex.exec(content);
  return match ? match[0] : "";
}

// 淘宝商品链接只保留商品 id，避免把追踪参数继续写入转换结果。
// 无法提取 id 时返回空串，由上层按“完整链接获取失败”处理。
export function cleanTaobaoItemUrl(url: string): string {
  const normalizedUrl = url.replace(/&amp;/g, '&').replace(/\\u0026/g, '&');
  const itemUrlMatch: RegExpExecArray | null =
    /(https?:\/\/[^'"<>\s]+\/item\.htm\?[^'"<>\s]+)/.exec(normalizedUrl);
  const itemUrl = itemUrlMatch && itemUrlMatch[1] ? itemUrlMatch[1] : normalizedUrl;
  const queryStartIndex = itemUrl.indexOf('?');
  if (queryStartIndex < 0) {
    return itemUrl;
  }

  const path = itemUrl.substring(0, queryStartIndex);
  const query = itemUrl.substring(queryStartIndex + 1);
  const idMatch: RegExpExecArray | null = /(^|&)id=([^&#]+)/.exec(query);
  if (idMatch && idMatch[2]) {
    return `${path}?id=${idMatch[2]}`;
  }

  return "";
}

function isTaobaoItemUrl(url: string): boolean {
  const normalizedUrl = url.replace(/&amp;/g, '&').replace(/\\u0026/g, '&');
  return /^https?:\/\/[^\/]*(taobao|tmall)\.com\/[^?]*item\.htm\?/.test(normalizedUrl);
}

export async function getFullLink(link: string): Promise<string> {
  try {
    // 已展开的淘宝商品页无需再请求，直接规范化可避免页面反爬或超时影响转换。
    if (isTaobaoItemUrl(link)) {
      return cleanTaobaoItemUrl(link);
    }

    let httpRequest = http.createHttp();
    const response = await httpRequest.request(link, {
      method: http.RequestMethod.GET,
      connectTimeout: 5000,
      readTimeout: 5000,
      header: {
        'User-Agent': 'Mozilla/5.0 (Linux; Android 13; SM-G991B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/112.0.0.0 Mobile Safari/537.36'
      }
    });
    if (response.responseCode === 200) {
      // tb.cn 的目标地址写在响应脚本中；其它平台沿用响应头中的重定向地址。
      if (link.match("tb.cn") != null) {
        const html: string = response.result as string;
        const urlMatch: RegExpExecArray | null =
          /var\s+url\s*=\s*'([^']+)'/m.exec(html);
        if (urlMatch && urlMatch[1]) {
          const taobaoUrl: string = urlMatch[1];
          return cleanTaobaoItemUrl(taobaoUrl);
        }
      } else {
        const fullUrl: string = response.header['location'] ? response.header['location'] : "";
        return fullUrl.split('?')[0];
      }
    }
  } catch (err) {
    console.error(`Failed to parse full url, error message: ${err.message}`);
  }
  // 网络异常、非 200 或缺少平台约定字段均统一降级为空串。
  return "";
}

// 保留原分享文案，只替换首个链接；空串专门表示替换阶段失败。
export async function replaceOutputText(originalText: string, fullLink: string): Promise<string> {
  try {
    const urlRegex = /https?:\/\/[^\s\u4e00-\u9fa5]+/;
    const result = originalText.replace(urlRegex, (match) => {
      if (!match.startsWith('http')) {
        return match;
      }
      return fullLink;
    });
    return result;
  } catch (err) {
    console.error(`Failed to replace url, error message: ${err.message}`);
    return "";
  }
}
