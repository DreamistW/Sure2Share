export const PLATFORM_ALL = 'all';
export const PLATFORM_TAOBAO = 'taobao';
export const PLATFORM_JD = 'jd';
export const PLATFORM_PDD = 'pdd';
export const PLATFORM_BILIBILI = 'bilibili';
export const PLATFORM_XIAOHONGSHU = 'xiaohongshu';
export const PLATFORM_DOUYIN = 'douyin';
export const PLATFORM_KUAISHOU = 'kuaishou';
export const PLATFORM_WEIBO = 'weibo';
export const PLATFORM_OTHER = 'other';

export interface PlatformOption {
  id: string;
  label: string;
}

export const PLATFORM_FILTER_OPTIONS: PlatformOption[] = [
  { id: PLATFORM_ALL, label: '全部' },
  { id: PLATFORM_TAOBAO, label: '淘宝' },
  { id: PLATFORM_JD, label: '京东' },
  { id: PLATFORM_PDD, label: '拼多多' },
  { id: PLATFORM_BILIBILI, label: '哔哩哔哩' },
  { id: PLATFORM_XIAOHONGSHU, label: '小红书' },
  { id: PLATFORM_DOUYIN, label: '抖音' },
  { id: PLATFORM_KUAISHOU, label: '快手' },
  { id: PLATFORM_WEIBO, label: '微博' },
  { id: PLATFORM_OTHER, label: '其它' }
];

// 平台 id 同时用于筛选状态和展示映射，未知值统一归入“其它”。
export function getPlatformLabel(platformId: string): string {
  for (let i = 0; i < PLATFORM_FILTER_OPTIONS.length; i++) {
    const option = PLATFORM_FILTER_OPTIONS[i];
    if (option.id === platformId) {
      return option.label;
    }
  }
  return '其它';
}

// 历史记录按首个链接的主机名分类；无链接、地址非法或未收录域名均归为其它。
export function getHistoryPlatform(content: string): string {
  const link = getFirstLink(content);
  if (link === '') {
    return PLATFORM_OTHER;
  }

  const host = getHost(link);
  if (host === '') {
    return PLATFORM_OTHER;
  }

  if (matchesAnyDomain(host, ['taobao.com', 'tmall.com', 'tb.cn'])) {
    return PLATFORM_TAOBAO;
  }
  if (matchesAnyDomain(host, ['jd.com', '360buy.com', '3.cn'])) {
    return PLATFORM_JD;
  }
  if (matchesAnyDomain(host, ['pinduoduo.com', 'yangkeduo.com'])) {
    return PLATFORM_PDD;
  }
  if (matchesAnyDomain(host, ['bilibili.com', 'b23.tv', 'bili2233.cn'])) {
    return PLATFORM_BILIBILI;
  }
  if (matchesAnyDomain(host, ['xiaohongshu.com', 'xhslink.com'])) {
    return PLATFORM_XIAOHONGSHU;
  }
  if (matchesAnyDomain(host, ['douyin.com', 'iesdouyin.com', 'amemv.com'])) {
    return PLATFORM_DOUYIN;
  }
  if (matchesAnyDomain(host, ['kuaishou.com', 'gifshow.com'])) {
    return PLATFORM_KUAISHOU;
  }
  if (matchesAnyDomain(host, ['weibo.com', 'weibo.cn'])) {
    return PLATFORM_WEIBO;
  }

  return PLATFORM_OTHER;
}

function getFirstLink(content: string): string {
  const urlRegex = /https?:\/\/[^\s\u4e00-\u9fa5]+/;
  const match = urlRegex.exec(content);
  return match && match[0] ? match[0] : '';
}

function getHost(link: string): string {
  const hostMatch: RegExpExecArray | null = /^https?:\/\/([^\/?#]+)/.exec(link.toLowerCase());
  return hostMatch && hostMatch[1] ? hostMatch[1] : '';
}

function matchesAnyDomain(host: string, domains: string[]): boolean {
  for (let i = 0; i < domains.length; i++) {
    if (matchesDomain(host, domains[i])) {
      return true;
    }
  }
  return false;
}

function matchesDomain(host: string, domain: string): boolean {
  // 只接受目标域本身或其子域，避免名称相似的恶意域名被误分类。
  return host === domain || host.endsWith(`.${domain}`);
}
