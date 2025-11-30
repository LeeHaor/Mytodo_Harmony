// entry/src/main/ets/utils/UserService.ets
import { HttpUtil, HttpResponse } from './HttpUtil';

// 数据类型定义 - 使用明确的类型
export interface ApiResponse<T> {
  code: string;
  msg: string;
  data: T | null;
}

export interface LoginResponse {
  token: string;
}

// 添加LoginRequest接口
export interface LoginRequest {
  login: string;
  password: string;
}

export interface RegisterRequest {
  username: string;
  password: string;
  avatarUrl?: string;
  telephone?: string;
  email?: string;
}

export interface UserResponse {
  userId: number;
  username: string;
  avatarUrl?: string;
  telephone?: string;
  email?: string;
  createdTime: string;
  updatedTime: string;
}

export interface UpdateUserRequest {
  avatarUrl?: string;
  telephone?: string;
  email?: string;
}

// 定义JWT payload的类型
interface JwtPayload {
  sub?: string;
  userId?: number;
  exp?: number;
  iat?: number;
}

export class UserService {
  // 用户登录 - 明确的返回类型
  static async login(login: string, password: string): Promise<ApiResponse<LoginResponse>> {
    const loginData: LoginRequest = {
      login: login,
      password: password
    };

    const httpResponse: HttpResponse = await HttpUtil.post('/api/accounts/login', loginData);

    return {
      code: httpResponse.code,
      msg: httpResponse.msg,
      data: httpResponse.data as LoginResponse | null
    };
  }

  // 用户注册 - 明确的返回类型
  static async register(userData: RegisterRequest): Promise<ApiResponse<string>> {
    const httpResponse: HttpResponse = await HttpUtil.post('/api/accounts', userData);

    return {
      code: httpResponse.code,
      msg: httpResponse.msg,
      data: httpResponse.data as string | null
    };
  }

  // 获取用户信息 - 明确的返回类型
  static async getUserInfo(username: string, token: string): Promise<ApiResponse<UserResponse>> {
    const httpResponse: HttpResponse = await HttpUtil.get(`/api/accounts/${username}`, token);

    return {
      code: httpResponse.code,
      msg: httpResponse.msg,
      data: httpResponse.data as UserResponse | null
    };
  }

  // 更新用户信息 - 明确的返回类型
  static async updateUserInfo(userData: UpdateUserRequest, token: string): Promise<ApiResponse<string>> {
    const httpResponse: HttpResponse = await HttpUtil.put('/api/accounts', userData, token);

    return {
      code: httpResponse.code,
      msg: httpResponse.msg,
      data: httpResponse.data as string | null
    };
  }

  // 新增：从token中解析用户名的方法
  static getUsernameFromToken(token: string): string | null {
    try {
      // JWT token的格式：header.payload.signature
      const parts = token.split('.');
      if (parts.length !== 3) {
        return null;
      }

      // 解码payload部分（base64）
      const payload = parts[1];
      // 添加必要的padding
      let base64 = payload.replace(/-/g, '+').replace(/_/g, '/');
      while (base64.length % 4) {
        base64 += '=';
      }

      // 使用静态方法解码
      const decodedString = UserService.base64Decode(base64);
      const payloadObj: JwtPayload = JSON.parse(decodedString);

      // 根据您的JWT结构，用户名在subject字段中
      return payloadObj.sub || null;
    } catch (error) {
      console.error('解析token失败:', JSON.stringify(error));
      return null;
    }
  }

  // 简单的base64解码方法 - 改为静态方法
  private static base64Decode(base64: string): string {
    // 创建一个简单的base64解码器
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/=';
    let output = '';

    base64 = base64.replace(/[^A-Za-z0-9+/=]/g, '');

    let i = 0;
    while (i < base64.length) {
      const enc1 = chars.indexOf(base64.charAt(i++));
      const enc2 = chars.indexOf(base64.charAt(i++));
      const enc3 = chars.indexOf(base64.charAt(i++));
      const enc4 = chars.indexOf(base64.charAt(i++));

      const chr1 = (enc1 << 2) | (enc2 >> 4);
      const chr2 = ((enc2 & 15) << 4) | (enc3 >> 2);
      const chr3 = ((enc3 & 3) << 6) | enc4;

      output += String.fromCharCode(chr1);

      if (enc3 !== 64) {
        output += String.fromCharCode(chr2);
      }
      if (enc4 !== 64) {
        output += String.fromCharCode(chr3);
      }
    }

    return output;
  }
}