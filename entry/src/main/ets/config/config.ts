// entry/src/main/ets/config/config.ts
export class AppConfig {
  // 开发环境配置
  static readonly DEV = {
    baseURL: 'http://10.0.2.2:8080', // 模拟器访问开发机
    apiVersion: 'v1',
    timeout: 30000
  };

  // 预览器环境配置
  static readonly PREVIEW = {
    baseURL: 'http://localhost:8080', // 预览器直接访问本地
    apiVersion: 'v1',
    timeout: 30000
  };

  // 生产环境配置
  static readonly PROD = {
    baseURL: 'https://api.yourdomain.com', // 生产服务器
    apiVersion: 'v1',
    timeout: 30000
  };

  // 获取当前环境配置
  static getConfig() {
    // 这里可以根据编译类型或其他标志判断环境
    // 简单示例：根据是否在模拟器中运行判断
    return this.DEV; // 默认为开发环境
  }

  // 获取基础URL
  static getBaseURL(): string {
    return this.getConfig().baseURL;
  }
}