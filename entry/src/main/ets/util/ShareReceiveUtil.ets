import { Want } from '@kit.AbilityKit';
import { systemShare } from '@kit.ShareKit';

// Ability 与首页通过“单槽暂存 + EventHub”交接分享内容，覆盖冷启动和已运行两种入口。
export const SHARED_CONTENT_EVENT: string = 'sharedContentReceived';

const SHARE_ACTION_SEND_DATA: string = 'ohos.want.action.sendData';

let pendingSharedContent: string = '';

export interface SharedContentPayload {
  content: string;
}

interface RevisitLinkData {
  appLink?: string;
  appLinkExtraInfo?: string;
  sourceTitle?: string;
  subtitle?: string;
}

export async function getSharedContentFromWant(want: Want): Promise<string> {
  // 仅消费系统分享动作，普通启动或其它 Want 不应改变首页输入。
  if (want.action !== SHARE_ACTION_SEND_DATA) {
    return '';
  }

  const sharedData = await systemShare.getSharedData(want);
  return getSharedContentFromRecords(sharedData.getRecords());
}

export function setPendingSharedContent(content: string): void {
  pendingSharedContent = content;
}

export function getPendingSharedContent(): string {
  return pendingSharedContent;
}

export function consumePendingSharedContent(): string {
  // 消费即清空，保证冷启动缓存不会在页面再次出现时重复触发转换。
  const content = pendingSharedContent;
  pendingSharedContent = '';
  return content;
}

export function clearPendingSharedContent(): void {
  pendingSharedContent = '';
}

export function createSharedContentPayload(content: string): SharedContentPayload {
  return { content };
}

function getSharedContentFromRecords(records: Array<systemShare.SharedRecord>): string {
  const candidates: Array<string> = [];
  for (let i = 0; i < records.length; i++) {
    const text = getSharedContentFromRecord(records[i]);
    if (text !== '') {
      candidates.push(text);
    }
  }

  // 多条候选优先选择含网页链接的文本，否则保留系统提供的第一条有效内容。
  for (let i = 0; i < candidates.length; i++) {
    if (hasWebLink(candidates[i])) {
      return candidates[i];
    }
  }

  if (candidates.length > 0) {
    return candidates[0];
  }
  return '';
}

function getSharedContentFromRecord(record: systemShare.SharedRecord): string {
  const content = normalizeText(record.content);
  const uri = normalizeText(record.uri);
  const revisitData = record.revisitShareRecordData as RevisitLinkData | undefined;
  const appLink = normalizeText(revisitData?.appLink);
  const appLinkExtraInfo = normalizeText(revisitData?.appLinkExtraInfo);

  const parts: Array<string> = [];
  if (content !== '') {
    // content 是主文案；仅当它不含链接时才补充 URI 和应用回访字段。
    appendUniqueText(parts, content);
    if (!hasWebLink(content)) {
      appendUniqueText(parts, uri);
      appendUniqueText(parts, appLink);
      appendUniqueText(parts, appLinkExtraInfo);
    }
    return parts.join('\n');
  }

  appendUniqueText(parts, normalizeText(record.title));
  appendUniqueText(parts, normalizeText(record.description));
  appendUniqueText(parts, normalizeText(record.label));
  appendUniqueText(parts, normalizeText(revisitData?.sourceTitle));
  appendUniqueText(parts, normalizeText(revisitData?.subtitle));
  appendUniqueText(parts, uri);
  appendUniqueText(parts, appLink);
  appendUniqueText(parts, appLinkExtraInfo);
  return parts.join('\n');
}

function appendUniqueText(parts: Array<string>, text: string): void {
  if (text === '') {
    return;
  }

  // 完全相同或已被较完整片段包含的字段不重复拼接，减少系统元数据噪声。
  for (let i = 0; i < parts.length; i++) {
    if (parts[i] === text || parts[i].indexOf(text) >= 0) {
      return;
    }
  }
  parts.push(text);
}

function normalizeText(text?: string): string {
  if (!text) {
    return '';
  }
  return text.trim();
}

function hasWebLink(text: string): boolean {
  return /https?:\/\//.test(text);
}
