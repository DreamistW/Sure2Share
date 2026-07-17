import { Context } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';

const SETTINGS_STORE_NAME = 'sure2share_settings';
const KEY_LONG_PRESS_COPY_ONLY_LINK = 'long_press_copy_only_link';

// 管理跨页面共享的用户偏好；缺失键默认保持“长按复制完整内容”的既有行为。
export class UserSettingsUtil {
  static async getLongPressCopyOnlyLink(context: Context): Promise<boolean> {
    const store = await preferences.getPreferences(context, SETTINGS_STORE_NAME);
    const value = await store.get(KEY_LONG_PRESS_COPY_ONLY_LINK, false);
    return value as boolean;
  }

  static async setLongPressCopyOnlyLink(context: Context, enabled: boolean): Promise<void> {
    const store = await preferences.getPreferences(context, SETTINGS_STORE_NAME);
    await store.put(KEY_LONG_PRESS_COPY_ONLY_LINK, enabled);
    // 写入后立即 flush，确保历史页重新读取时可见最新选择。
    await store.flush();
  }
}
