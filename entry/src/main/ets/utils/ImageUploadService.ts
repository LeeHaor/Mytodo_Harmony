// entry/src/main/ets/utils/ImageUploadService.ts
import common from '@ohos.app.ability.common';
import picker from '@ohos.file.picker';
import http from '@ohos.net.http';
import { AppConfig } from '../config/config';

export class ImageUploadService {
  /**
   * 选择并上传头像
   * @param context 上下文
   * @param token 用户token
   * @returns 上传成功后的头像URL，失败返回null
   */
  static async selectAndUploadAvatar(context: common.Context, token: string): Promise<string | null> {
    try {
      console.info('开始选择并上传头像...');

      // 1. 选择图片
      const imageUri = await this.pickImageFromGallery(context);
      if (!imageUri) {
        console.info('用户取消选择图片');
        return null;
      }

      console.info('已选择图片，URI:', imageUri);

      // 2. 上传图片
      const ossUrl = await this.uploadAvatar(imageUri, token);

      return ossUrl;
    } catch (error) {
      console.error('头像上传失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 从相册选择图片
   */
  private static async pickImageFromGallery(context: common.Context): Promise<string | null> {
    try {
      const photoPicker = new picker.PhotoViewPicker();
      const photoSelectOptions = new picker.PhotoSelectOptions();

      // 设置选择选项
      photoSelectOptions.MIMEType = picker.PhotoViewMIMETypes.IMAGE_TYPE;
      photoSelectOptions.maxSelectNumber = 1;

      console.info('打开相册选择器...');
      const photoPickerResult = await photoPicker.select(photoSelectOptions);

      if (photoPickerResult && photoPickerResult.photoUris && photoPickerResult.photoUris.length > 0) {
        const selectedImageUri = photoPickerResult.photoUris[0];
        console.info('成功选择图片:', selectedImageUri);
        return selectedImageUri;
      }

      console.warn('未选择图片');
      return null;
    } catch (error) {
      console.error('打开相册失败:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 上传头像到服务器
   * @param imageUri 图片URI
   * @param token 用户token
   */
  private static async uploadAvatar(imageUri: string, token: string): Promise<string | null> {
    try {
      console.info('开始上传头像到服务器...');

      const httpRequest = http.createHttp();
      const baseURL = AppConfig.getBaseURL();
      const uploadUrl = `${baseURL}/api/accounts/avatar`;

      // 准备上传数据
      const requestBody = {
        data: imageUri, // 直接传递URI，系统会自动处理文件上传
        name: 'avatarFile', // 对应后端的参数名
        filename: 'avatar.jpg' // 文件名
      };

      const response = await httpRequest.request(
        uploadUrl,
        {
          method: http.RequestMethod.POST,
          header: {
            'Content-Type': 'multipart/form-data',
            'token': token
          },
          extraData: requestBody,
          connectTimeout: 30000,
          readTimeout: 30000
        }
      );

      httpRequest.destroy();

      console.info('上传响应状态码:', response.responseCode);
      console.info('上传响应数据:', response.result);

      if (response.responseCode === 200) {
        const result = JSON.parse(response.result.toString());
        if (result.code === '200') {
          console.info('头像上传成功');
          // 重新获取用户信息以获取新的头像URL
          return await this.getUpdatedAvatarUrl(token);
        } else {
          console.error('上传失败:', result.msg);
          return null;
        }
      } else {
        console.error('服务器响应异常:', response.responseCode);
        return null;
      }
    } catch (error) {
      console.error('上传过程异常:', JSON.stringify(error));
      return null;
    }
  }

  /**
   * 获取更新后的头像URL
   */
  private static async getUpdatedAvatarUrl(token: string): Promise<string | null> {
    try {
      // 这里可以调用获取用户信息的接口，但需要用户名
      // 简化处理：返回null，让前端自己重新加载用户信息
      return null;
    } catch (error) {
      console.error('获取更新后头像URL失败:', JSON.stringify(error));
      return null;
    }
  }
}