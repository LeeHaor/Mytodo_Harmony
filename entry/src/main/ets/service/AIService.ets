// entry/src/main/ets/service/AIService.ets
import { HttpUtil } from '../utils/HttpUtil';
import { PreferencesUtil } from '../utils/PreferencesUtil';

// 1. AI任务解析相关接口
export interface AITaskParseRequest {
  naturalLanguage: string;
  autoConfirm?: boolean;
}

export interface AITaskParseResponse {
  title: string;
  description: string;
  status: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED';
  priority: 'NORMAL' | 'FLAGGED';
  dueDate: string;
  tags?: string[];
  confidence: number;
  aiInterpretation: string;
}

export interface AITaskCreateRequest {
  naturalLanguage: string;
  autoConfirm: boolean;
}

export interface AITaskCreateResponse {
  taskId: number;
  title: string;
  description: string;
  status: string;
  priority: string;
  dueDate: string;
  aiInterpretation: string;
}

// 2. 每日摘要相关接口
export interface DailySummaryGenerateRequest {
  date?: string; // yyyy-MM-dd格式
  autoSave?: boolean;
}

export interface DailySummaryResponse {
  summary_id: number;
  summary_date: string;
  summary_content: string;
  generated_time: string;
}

export interface DailySummaryListRequest {
  page?: number;
  size?: number;
  startDate?: string;
  endDate?: string;
}

export interface DailySummaryListResponse {
  list: DailySummaryResponse[];
  total: number;
  page: number;
  size: number;
}

export interface DailySummaryStatusResponse {
  has_new_summary: boolean;
  latest_summary_date?: string;
  unread_count: number;
}

export class AIService {
  // 获取有效token
  private static async getValidToken(): Promise<string> {
    const token = await PreferencesUtil.getToken();
    if (!token) {
      throw new Error('用户未登录');
    }
    return token;
  }

  // 1. 自然语言解析任务（预览）
  static async parseTask(naturalLanguage: string): Promise<AITaskParseResponse> {
    const token = await AIService.getValidToken();
    const request: AITaskParseRequest = {
      naturalLanguage: naturalLanguage,
      autoConfirm: false
    };

    const response = await HttpUtil.post('/api/ai/tasks/parse', request, token);

    if (response.code !== '200') {
      throw new Error(response.msg || 'AI解析失败');
    }

    return response.data as AITaskParseResponse;
  }

  // 2. 自然语言创建任务
  static async createTask(
    naturalLanguage: string,
    autoConfirm: boolean = false
  ): Promise<AITaskCreateResponse> {
    const token = await AIService.getValidToken();
    const request: AITaskCreateRequest = {
      naturalLanguage: naturalLanguage,
      autoConfirm: autoConfirm
    };

    const response = await HttpUtil.post('/api/ai/tasks/create', request, token);

    if (response.code !== '200') {
      throw new Error(response.msg || 'AI创建任务失败');
    }

    return response.data as AITaskCreateResponse;
  }

  // 3. 生成每日任务摘要
  static async generateDailySummary(
    date?: string,
    autoSave: boolean = true
  ): Promise<DailySummaryResponse> {
    const token = await AIService.getValidToken();
    const request: DailySummaryGenerateRequest = {
      date: date,
      autoSave: autoSave
    };

    const response = await HttpUtil.post('/api/ai/daily-summaries/generate', request, token);

    if (response.code !== '200') {
      throw new Error(response.msg || '生成摘要失败');
    }

    return response.data as DailySummaryResponse;
  }

  // 4. 获取摘要列表
  static async getDailySummaryList(
    page: number = 1,
    size: number = 10,
    startDate?: string,
    endDate?: string
  ): Promise<DailySummaryListResponse> {
    const token = await AIService.getValidToken();
    const params: DailySummaryListRequest = {
      page: page,
      size: size,
      startDate: startDate,
      endDate: endDate
    };

    // 构建查询字符串
    let url = '/api/ai/daily-summaries';
    const queryParams: string[] = [];

    if (page) queryParams.push(`page=${page}`);
    if (size) queryParams.push(`size=${size}`);
    if (startDate) queryParams.push(`start_date=${startDate}`);
    if (endDate) queryParams.push(`end_date=${endDate}`);

    if (queryParams.length > 0) {
      url += `?${queryParams.join('&')}`;
    }

    const response = await HttpUtil.get(url, token);

    if (response.code !== '200') {
      throw new Error(response.msg || '获取摘要列表失败');
    }

    return response.data as DailySummaryListResponse;
  }

  // 5. 获取最新摘要状态
  static async getDailySummaryStatus(): Promise<DailySummaryStatusResponse> {
    const token = await AIService.getValidToken();
    const response = await HttpUtil.get('/api/ai/daily-summaries/status', token);

    if (response.code !== '200') {
      throw new Error(response.msg || '获取摘要状态失败');
    }

    return response.data as DailySummaryStatusResponse;
  }

  // 辅助方法：格式化日期
  static formatDateForDisplay(dateString: string): string {
    try {
      const date = new Date(dateString);
      return `${date.getFullYear()}年${(date.getMonth() + 1).toString().padStart(2, '0')}月${date.getDate().toString().padStart(2, '0')}日`;
    } catch (e) {
      return dateString;
    }
  }

  // 辅助方法：获取昨天日期（yyyy-MM-dd格式）
  static getYesterdayDate(): string {
    const yesterday = new Date();
    yesterday.setDate(yesterday.getDate() - 1);
    return yesterday.toISOString().split('T')[0];
  }

  // 辅助方法：获取今天日期（yyyy-MM-dd格式）
  static getTodayDate(): string {
    return new Date().toISOString().split('T')[0];
  }
}