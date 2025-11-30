// entry/src/main/ets/utils/ImageUploadService.ts
import http from '@ohos.net.http';
import { ImagePickerUtil } from './ImagePickerUtil';
import common from '@ohos.app.ability.common';
import promptAction from '@ohos.promptAction';

class SimpleTextEncoder {
  encode(str: string): Uint8Array {
    const bytes = new Uint8Array(str.length);
    for (let i = 0; i < str.length; i++) {
      bytes[i] = str.charCodeAt(i);
    }
    return bytes;
  }
}

class SimpleTextDecoder {
  decode(buffer: ArrayBuffer): string {
    return String.fromCharCode(...new Uint8Array(buffer));
  }
}

export class ImageUploadService {
  // 修复：使用统一的baseURL
  private static baseUrl: string = 'http://localhost:8080'; // 与HttpUtil保持一致

  /**
   * 选择图片并上传到OSS（完整流程：选择→转换→压缩→上传）
   * @param context 页面上下文
   */
  static async selectAndUploadAvatar(context: common.Context): Promise<string | null> {
    try {
      // 1. 从相册选择图片
      const imageUri = await ImagePickerUtil.pickFromGallery(context);
      if (!imageUri) {
        console.info('用户取消选择图片');
        return null;
      }

      // 2. URI转Base64
      const base64 = await ImagePickerUtil.imageUriToBase64(imageUri);
      if (!base64) {
        return null;
      }

      // 3. 压缩图片（减少上传体积）
      const compressedBase64 = await ImagePickerUtil.compressImage(base64, 0.5);

      // 4. 上传到后端（转换为multipart/form-data）
      const ossUrl = await this.uploadToOss(compressedBase64);
      return ossUrl;
    } catch (error) {
      console.error(`图片上传全流程失败: ${JSON.stringify(error)}`);
      return null;
    }
  }

  private static async uploadToOss(base64: string): Promise<string | null> {
    try {
      // 1. 去掉Base64前缀，获取二进制数据
      const base64WithoutPrefix = base64.replace(/^data:image\/\w+;base64,/, '');
      const imageBuffer = ImagePickerUtil.base64ToArrayBuffer(base64WithoutPrefix);

      // 2. 构造multipart/form-data请求体
      const boundary = '----OhosAvatarBoundary' + Math.random().toString(36).slice(2, 15);
      const encoder = new SimpleTextEncoder();

      const formParts: Uint8Array[] = [
        encoder.encode(`--${boundary}\r\n`),
        encoder.encode('Content-Disposition: form-data; name="avatarFile"; filename="avatar.jpg"\r\n'),
        encoder.encode('Content-Type: image/jpeg\r\n\r\n'),
        imageBuffer,
        encoder.encode(`\r\n--${boundary}--\r\n`)
      ];

      // 合并所有部分为一个Uint8Array
      const totalLength = formParts.reduce((len, part) => len + part.length, 0);
      const formData = new Uint8Array(totalLength);
      let offset = 0;
      formParts.forEach(part => {
        formData.set(part, offset);
        offset += part.length;
      });

      // 3. 发送HTTP请求
      const httpRequest = http.createHttp();
      const response = await httpRequest.request(
        `${this.baseUrl}/api/accounts/avatar`,
        {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': `multipart/form-data; boundary=${boundary}`,
            'Connection': 'keep-alive'
          },
          extraData: formData.buffer,
          readTimeout: 30000,
          connectTimeout: 10000
        }
      );

      // 4. 处理响应
      if (response.responseCode === 200) {
        const decoder = new SimpleTextDecoder();
        const result = JSON.parse(decoder.decode(response.result as ArrayBuffer));
        if (result.code === '200' && result.data) {
          return result.data;
        } else {
          promptAction.showToast({ message: `上传失败: ${result.msg}`, duration: 2000 });
          return null;
        }
      } else {
        promptAction.showToast({ message: `上传失败，状态码: ${response.responseCode}`, duration: 2000 });
        return null;
      }
    } catch (error) {
      console.error(`OSS上传失败: ${JSON.stringify(error)}`);
      promptAction.showToast({ message: '图片上传失败，请检查网络', duration: 2000 });
      return null;
    }
  }
}