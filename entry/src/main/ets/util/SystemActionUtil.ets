import { common } from '@kit.AbilityKit';
import { uniformTypeDescriptor } from '@kit.ArkData';
import { pasteboard } from '@kit.BasicServicesKit';
import { systemShare } from '@kit.ShareKit';

// 系统剪贴板操作集中在此处，页面只负责成功或失败反馈。
export async function copyText(text: string): Promise<void> {
  let pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, text);
  const systemPasteboard: pasteboard.SystemPasteboard = pasteboard.getSystemPasteboard();
  await systemPasteboard.setData(pasteData);
}

// asLink 决定分享记录的 UTD，便于接收方按超链接或普通文本提供对应能力。
export async function shareText(uiContext: UIContext, text: string, asLink: boolean): Promise<void> {
  let shareData: systemShare.SharedData = new systemShare.SharedData({
    utd: asLink ? uniformTypeDescriptor.UniformDataType.HYPERLINK : uniformTypeDescriptor.UniformDataType.TEXT,
    content: text
  });
  let controller: systemShare.ShareController = new systemShare.ShareController(shareData);
  let context: common.UIAbilityContext = uiContext.getHostContext() as common.UIAbilityContext;
  await controller.show(context, {
    selectionMode: systemShare.SelectionMode.SINGLE,
    previewMode: systemShare.SharePreviewMode.DETAIL
  });
}
