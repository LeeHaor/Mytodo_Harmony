// entry/src/main/ets/utils/FilePickerUtil.ts
import picker from '@ohos.file.picker';
import common from '@ohos.app.ability.common';
import { BusinessError } from '@ohos.base';

export class FilePickerUtil {
  /**
   * 使用DocumentViewPicker选择图片文件
   * @param context UIAbility上下文
   * @returns 选择的图片文件URI，失败返回null
   */
  static async pickImageFile(context: common.UIAbilityContext): Promise<string | null> {
    try {
      console.info('开始使用DocumentViewPicker选择图片...');

      // 创建DocumentViewPicker实例
      const documentPicker = new picker.DocumentViewPicker(context);

      // 设置选择选项
      const documentSelectOptions = new picker.DocumentSelectOptions();

      // 设置文件类型过滤器，只显示图片文件
      documentSelectOptions.fileSuffixFilters = ['.jpg', '.jpeg', '.png', '.gif', '.bmp', '.webp'];
      documentSelectOptions.maxSelectNumber = 1;

      console.info('打开文件选择器...');
      const documentPickerResult = await documentPicker.select(documentSelectOptions);

      if (documentPickerResult && documentPickerResult.length > 0) {
        const selectedFileUri = documentPickerResult[0];
        console.info('成功选择文件:', selectedFileUri);
        return selectedFileUri;
      }

      console.warn('未选择文件');
      return null;
    } catch (error) {
      console.error('文件选择失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 获取UIAbility上下文
   * 从ArkUI的UIContext中获取UIAbilityContext
   */
  static getUIAbilityContext(uiContext: common.UIContext): common.UIAbilityContext | null {
    try {
      // 在API12中，可以通过getHostContext方法获取UIAbilityContext
      const hostContext = uiContext.getHostContext();
      if (hostContext && 'abilityInfo' in hostContext) {
        return hostContext as common.UIAbilityContext;
      }
      return null;
    } catch (error) {
      console.error('获取UIAbilityContext失败:', JSON.stringify(error));
      return null;
    }
  }
}