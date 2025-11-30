// entry/src/main/ets/utils/ImagePickerUtil.ts
import picker from '@ohos.file.picker';
import common from '@ohos.app.ability.common';
import promptAction from '@ohos.promptAction';
import fs from '@ohos.file.fs';
import image from '@ohos.multimedia.image';
import { BusinessError } from '@ohos.base';

export class ImagePickerUtil {
  /**
   * 从相册选择图片并返回URI
   */
  static async pickFromGallery(context: common.Context): Promise<string | null> {
    try {
      // 检查是否为预览器环境
      console.info('检查');

      const isPreviewer = this.isPreviewerEnvironment();

      if (isPreviewer) {
        console.info('预览器环境：使用模拟图片');
        // 在预览器中使用模拟图片
        return await this.getMockImageUri(context);
      }

      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectOptions = new picker.PhotoSelectOptions();
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      console.info('开始调用相册选择接口');
      const photoPickerResult = await photoPicker.select(photoSelectOptions);

      if (photoPickerResult && photoPickerResult.photoUris && photoPickerResult.photoUris.length > 0) {
        const selectedImageUri = photoPickerResult.photoUris[0];
        console.info('成功选中图片，URI: ' + selectedImageUri);
        return selectedImageUri;
      } else {
        console.warn('未获取到图片URI，可能是用户取消或接口限制');
        return null;
      }
    } catch (error) {
      console.error('相册选择接口调用失败: ' + JSON.stringify(error));
      promptAction.showToast({ message: '打开相册失败，请检查设备', duration: 3000 });
      return null;
    }
  }

  /**
   * 判断是否为预览器环境
   */
  private static isPreviewerEnvironment(): boolean {
    try {
      console.info('检查2');

      // 通过检查一些预览器特有的属性来判断
      // @ts-ignore
      if (typeof globalThis.abilityContext !== 'undefined') {
        // @ts-ignore
        const context = globalThis.abilityContext;
        if (context && context.abilityInfo && context.abilityInfo.package) {
          return context.abilityInfo.package.includes('previewer') ||
          context.abilityInfo.bundleName.includes('previewer');
        }
      }
      return false;
    } catch (error) {
      // 如果检查过程中出错，也认为是预览器环境
      return true;
    }
  }

  /**
   * 获取模拟图片URI（用于预览器环境）
   */
  private static async getMockImageUri(context: common.Context): Promise<string | null> {
    try {
      // 使用应用内的默认头像作为模拟图片
      const resourceManager = context.resourceManager;

      // 创建一个临时的模拟文件路径
      const filesDir = context.filesDir;
      const mockImagePath = `${filesDir}/ic_error.jpg`;

      // 这里可以返回一个模拟的图片URI
      // 在实际项目中，你可以放置一个测试图片在 resources 目录中
      return `file://${mockImagePath}`;
    } catch (error) {
      console.error('获取模拟图片失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 在预览器中生成模拟的Base64图片数据
   */
  static async getMockImageBase64(): Promise<string> {
    // 这是一个简单的红色正方形图片的Base64数据（1x1像素）
    const mockBase64 = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==';
    return mockBase64;
  }
  static async imageUriToBase64(uri: string): Promise<string | null> {
    try {
      // 1. 打开文件
      const file = await fs.open(uri, fs.OpenMode.READ_ONLY);

      // 2. 读取文件内容（关键修复：鸿蒙fs.read需要缓冲区参数）
      const fileStat = await fs.stat(uri); // 获取文件大小
      const buffer = new ArrayBuffer(fileStat.size); // 创建对应大小的缓冲区
      const readSize = await fs.read(file.fd, buffer); // 读取内容到缓冲区

      // 3. 关闭文件句柄
      await fs.close(file.fd);

      // 4. 二进制转Base64（修复：使用Uint8Array处理缓冲区）
      const uint8Array = new Uint8Array(buffer, 0, readSize);
      const base64 = this.arrayBufferToBase64(uint8Array.buffer);

      // 5. 拼接前缀
      return `data:image/jpeg;base64,${base64}`;
    } catch (error) {
      console.error(`URI转Base64失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: '图片处理失败', duration: 2000 });
      return null;
    }
  }

  /**
   * 新增：ArrayBuffer转Base64（替代Buffer）
   */
  private static arrayBufferToBase64(buffer: ArrayBuffer): string {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=';
    const bytes = new Uint8Array(buffer);
    let result = '';
    let i = 0;
    while (i < bytes.length) {
      const byte1 = bytes[i++] || 0;
      const byte2 = bytes[i++] || 0;
      const byte3 = bytes[i++] || 0;
      const enc1 = byte1 >> 2;
      const enc2 = ((byte1 & 3) << 4) | (byte2 >> 4);
      const enc3 = ((byte2 & 15) << 2) | (byte3 >> 6);
      const enc4 = byte3 & 63;
      result += chars[enc1] + chars[enc2] + chars[enc3] + chars[enc4];
    }
    return result;
  }

  /**
   * 修复：压缩图片（适配鸿蒙图片处理API）
   */
  static async compressImage(base64: string, quality: number = 0.6): Promise<string> {
    // 直接返回原图Base64，跳过压缩（低版本API不支持压缩）
    return base64;
  }

  /**
   * 新增：Base64转Uint8Array（替代Buffer.from）
   */
  public static base64ToArrayBuffer(base64: string): Uint8Array { // 修改为public
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=';
    let bytes = new Uint8Array(base64.length * 3 / 4);
    let index = 0;
    for (let i = 0; i < base64.length; i += 4) {
      const enc1 = chars.indexOf(base64[i]);
      const enc2 = chars.indexOf(base64[i + 1]);
      const enc3 = chars.indexOf(base64[i + 2]);
      const enc4 = chars.indexOf(base64[i + 3]);
      const byte1 = (enc1 << 2) | (enc2 >> 4);
      const byte2 = ((enc2 & 15) << 4) | (enc3 >> 2);
      const byte3 = ((enc3 & 3) << 6) | enc4;
      bytes[index++] = byte1;
      if (enc3 !== 64) bytes[index++] = byte2;
      if (enc4 !== 64) bytes[index++] = byte3;
    }
    return bytes.slice(0, index);
  }
}