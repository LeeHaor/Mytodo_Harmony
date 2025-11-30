// entry/src/main/ets/utils/PreferencesUtil.ets
import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';

export class PreferencesUtil {
  private static prefs: preferences.Preferences | null = null;

  static async initPreferences(context: common.Context): Promise<void> {
    try {
      PreferencesUtil.prefs = await preferences.getPreferences(context, 'mytodo_prefs');
      console.info('Preferences initialized successfully');
    } catch (error) {
      console.error('Preferences init failed:', JSON.stringify(error));
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error(`Preferences init failed: ${JSON.stringify(error)}`);
      }
    }
  }

  // 保存Token
  static async setToken(token: string): Promise<void> {
    if (PreferencesUtil.prefs) {
      await PreferencesUtil.prefs.put('token', token);
      await PreferencesUtil.prefs.flush();
      console.info('Token saved successfully');
    } else {
      throw new Error('Preferences not initialized');
    }
  }

  // 获取Token - 明确的返回类型
  static async getToken(): Promise<string> {
    if (PreferencesUtil.prefs) {
      const token = await PreferencesUtil.prefs.get('token', '');
      return token.toString();
    } else {
      throw new Error('Preferences not initialized');
    }
  }

  // 保存用户名
  static async setUsername(username: string): Promise<void> {
    if (PreferencesUtil.prefs) {
      await PreferencesUtil.prefs.put('username', username);
      await PreferencesUtil.prefs.flush();
      console.info('Username saved successfully');
    } else {
      throw new Error('Preferences not initialized');
    }
  }

  // 获取用户名
  static async getUsername(): Promise<string> {
    if (PreferencesUtil.prefs) {
      const username = await PreferencesUtil.prefs.get('username', '');
      return username.toString();
    } else {
      throw new Error('Preferences not initialized');
    }
  }

  // 清除Token和用户名（退出登录）
  static async clearUserData(): Promise<void> {
    if (PreferencesUtil.prefs) {
      await PreferencesUtil.prefs.delete('token');
      await PreferencesUtil.prefs.delete('username');
      await PreferencesUtil.prefs.flush();
      console.info('User data cleared successfully');
    } else {
      throw new Error('Preferences not initialized');
    }
  }
}