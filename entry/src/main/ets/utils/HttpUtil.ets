// entry/src/main/ets/utils/HttpUtil.ets
import http from '@ohos.net.http';
import { AppConfig } from '../config/config';

// 定义明确的响应类型
export interface HttpResponse {
  code: string;
  msg: string;
  data: string | object | null;
}

export class HttpUtil {
  // 使用类名而不是this访问静态属性
  //private static readonly baseURL: string = 'http://localhost:8080';
  private static readonly baseURL: string = AppConfig.getBaseURL(); //每次运行时要更改为本机ip地址

  // 定义明确的返回类型，不使用any
  static async post(url: string, data: object,token?: string): Promise<HttpResponse> {
    const httpRequest = http.createHttp();
    const fullUrl: string = `${HttpUtil.baseURL}${url}`;

    const headers: Record<string, string> = {
      'Content-Type': 'application/json'
    };
    if (token) {
      headers['token'] = token;
    }
    try {
      const response = await httpRequest.request(
        fullUrl,
        {
          method: http.RequestMethod.POST,
          header:headers,
          extraData: JSON.stringify(data)
        }
      );

      // 添加类型检查
      if (response && response.result) {
        const resultStr: string = response.result.toString();
        const result: HttpResponse = JSON.parse(resultStr) as HttpResponse;
        httpRequest.destroy();
        return result;
      } else {
        throw new Error('Invalid response: response or result is null');
      }
    } catch (error) {
      console.error(`HTTP POST Error: ${JSON.stringify(error)}`);
      httpRequest.destroy();
      // 只能抛出Error对象，不能抛出任意类型
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error(`HTTP POST Error: ${JSON.stringify(error)}`);
      }
    }
  }

  // 定义明确的返回类型
  static async get(url: string, token?: string): Promise<HttpResponse> {
    const httpRequest = http.createHttp();
    const fullUrl: string = `${HttpUtil.baseURL}${url}`;
    const headers: Record<string, string> = {};

    if (token) {
      headers['token'] = token;
    }

    try {
      const response = await httpRequest.request(
        fullUrl,
        {
          method: http.RequestMethod.GET,
          header: {
            'Content-Type': 'application/json',
            'token': token
          },
        }
      );

      // 添加类型检查
      if (response && response.result) {
        const resultStr: string = response.result.toString();
        const result: HttpResponse = JSON.parse(resultStr) as HttpResponse;
        httpRequest.destroy();
        return result;
      } else {
        throw new Error('Invalid response: response or result is null');
      }
    } catch (error) {
      console.error(`HTTP GET Error: ${JSON.stringify(error)}`);
      httpRequest.destroy();
      // 只能抛出Error对象
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error(`HTTP GET Error: ${JSON.stringify(error)}`);
      }
    }
  }

  // 定义明确的返回类型
  static async put(url: string, data: object, token: string): Promise<HttpResponse> {
    const httpRequest = http.createHttp();
    const fullUrl: string = `${HttpUtil.baseURL}${url}`;

    try {
      const response = await httpRequest.request(
        fullUrl,
        {
          method: http.RequestMethod.PUT,
          header: {
            'Content-Type': 'application/json',
            'token': token
          },
          extraData: JSON.stringify(data)
        }
      );

      // 添加类型检查
      if (response && response.result) {
        const resultStr: string = response.result.toString();
        const result: HttpResponse = JSON.parse(resultStr) as HttpResponse;
        httpRequest.destroy();
        return result;
      } else {
        throw new Error('Invalid response: response or result is null');
      }
    } catch (error) {
      console.error(`HTTP PUT Error: ${JSON.stringify(error)}`);
      httpRequest.destroy();
      // 只能抛出Error对象
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error(`HTTP PUT Error: ${JSON.stringify(error)}`);
      }
    }
  }

  static async delete(url: string, token?: string): Promise<HttpResponse> {
    const httpRequest = http.createHttp();
    const fullUrl: string = `${HttpUtil.baseURL}${url}`;
    const headers: Record<string, string> = {};

    if (token) {
      headers['token'] = token;
    }

    try {
      const response = await httpRequest.request(
        fullUrl,
        {
          method: http.RequestMethod.DELETE,
          header: headers
        }
      );

      // 添加类型检查
      if (response && response.result) {
        const resultStr: string = response.result.toString();
        const result: HttpResponse = JSON.parse(resultStr) as HttpResponse;
        httpRequest.destroy();
        return result;
      } else {
        throw new Error('Invalid response: response or result is null');
      }
    } catch (error) {
      console.error(`HTTP DELETE Error: ${JSON.stringify(error)}`);
      httpRequest.destroy();
      // 只能抛出 Error 对象
      if (error instanceof Error) {
        throw error;
      } else {
        throw new Error(`HTTP DELETE Error: ${JSON.stringify(error)}`);
      }
    }
  }
}