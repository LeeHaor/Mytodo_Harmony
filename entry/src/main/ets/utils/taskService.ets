// entry/src/main/ets/service/TaskService.ets
import { HttpUtil } from '../utils/HttpUtil';
import { PreferencesUtil } from '../utils/PreferencesUtil';

//后端返回
export interface Task {
  taskId: number;
  taskTitle: string;
  taskDescription?: string;
  taskStatus: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED';
  taskPriority:'NORMAL'|'FLAGGED'
  taskDueDate: string;
}

export interface TodoItem {
  taskId: number;
  taskTitle: string;
  isDone: boolean;
  taskDescription?: string;
  taskPriority:'NORMAL' | 'FLAGGED';
  taskDueDate: string;
}

interface UpdateTaskRequest {
  title?: string;
  description?: string;
  status?: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED';
  priority?: 'NORMAL' | 'FLAGGED';
  dueDate?: string | null;
}


export interface UpdateTaskParams {
  taskTitle?: string;
  taskDescription?: string;
  isDone?: boolean; // UI通常用 boolean，Service 层负责转成 status 字符串
  taskPriority?: 'NORMAL' | 'FLAGGED';
  taskDueDate?: string;
}
// 创建任务的请求体
interface CreateTaskRequest {
  title: string;       // 不要用 taskTitle
  description: string; // 不要用 taskDescription
  status: 'PENDING' | 'IN_PROGRESS' | 'COMPLETED' | 'CANCELLED';
  priority: 'NORMAL' | 'FLAGGED';
  dueDate?: string | null; // 建议用 dueDate (驼峰)
}


async function getValidToken(): Promise<string> {
  const token = await PreferencesUtil.getToken();
  if (!token) {
    throw new Error('用户未登录');
  }
  return token;
}

// 获取任务列表
export async function fetchTasks(): Promise<TodoItem[]> {
  const token = await getValidToken();
  const response = await HttpUtil.get('/api/tasks', token);

  if (response.code !== '200') {
    throw new Error(response.msg || '获取任务失败');
  }

  console.info('【DEBUG】后端返回的任务数据:', JSON.stringify(response.data, null, 2));


  const tasks = (response.data as Task[]) || [];

  return tasks.map((task):TodoItem => ({
    taskId: task.taskId,
    taskTitle: task.taskTitle,
    taskDescription: task.taskDescription,
    isDone: task.taskStatus === 'COMPLETED',
    taskPriority: task.taskPriority,
    taskDueDate: task.taskDueDate
  }));
}
// 创建任务
export async function createTask(taskTitle: string, taskDescription: string,due_date:string,priority: 'NORMAL' | 'FLAGGED' = 'NORMAL'): Promise<void> {
  console.log('【DEBUG】准备创建任务:', JSON.stringify({ taskTitle, taskDescription, due_date }));
  const token =await getValidToken();
  const body: CreateTaskRequest = {
    title: taskTitle,             // 映射: taskTitle -> title
    description: taskDescription, // 映射: taskDescription -> description
    status: 'PENDING',
    priority: priority,
    dueDate: due_date,       // 映射: due_date -> dueDate
  };
  console.log('【DEBUG】实际发送给后端的JSON:', JSON.stringify(body));

  const response = await HttpUtil.post('/api/tasks', body, token);
  if (response.code !== '200') {
    console.error('【DEBUG】创建任务失败响应:', JSON.stringify(response, null, 2));
    throw new Error(response.msg || '创建任务失败');
  }
}

// 删除任务
export async function deleteTask(taskId: number): Promise<void> {
  const token =await getValidToken();
  const response = await HttpUtil.delete(`/api/tasks/${taskId}`, token);
  if (response.code !== '200') {
    throw new Error(response.msg || '删除任务失败');
  }
}

//获取任务详情
export async function getTaskDetail(taskId: number): Promise<TodoItem> {
  const token = await getValidToken();
  const response = await HttpUtil.get(`/api/tasks/${taskId}`, token);

  if (response.code !== '200') {
    console.error('【DEBUG】获取详情失败:', JSON.stringify(response));
    throw new Error(response.msg || '获取任务详情失败');
  }

  console.info('【DEBUG】后端返回的任务详情:', JSON.stringify(response.data, null, 2));

  const task = response.data as Task;

  // 将后端 Task 结构转换为前端 TodoItem 结构
  return {
    taskId: task.taskId,
    taskTitle: task.taskTitle,
    taskDescription: task.taskDescription, // 确保后端返回了这个字段
    isDone: task.taskStatus === 'COMPLETED',
    taskPriority: task.taskPriority,
    taskDueDate: task.taskDueDate
  };
}

//更新任务详情
export async function updateTask(taskId: number, changes: UpdateTaskParams): Promise<void> {
  const token = await getValidToken();

  // 构造请求体，只包含传入的字段
  const body: UpdateTaskRequest = {};

  // 映射: taskTitle -> title
  if (changes.taskTitle !== undefined) {
    body.title = changes.taskTitle;
  }

  // 映射: taskDescription -> description
  if (changes.taskDescription !== undefined) {
    body.description = changes.taskDescription;
  }

  // 映射: taskPriority -> priority
  if (changes.taskPriority !== undefined) {
    body.priority = changes.taskPriority;
  }

  // 映射: taskDueDate -> dueDate
  if (changes.taskDueDate !== undefined) {
    body.dueDate = changes.taskDueDate;
  }

  // 映射: isDone -> status
  if (changes.isDone !== undefined) {
    body.status = changes.isDone ? 'COMPLETED' : 'PENDING';
  }

  console.info('【DEBUG】更新任务, Body:', JSON.stringify(body));

  // 发送 PUT 请求
  const response = await HttpUtil.put(`/api/tasks/${taskId}`, body, token);
  console.info('【DEBUG】updateTask response:', JSON.stringify(response));
  if (response.code !== '200') {
    throw new Error(response.msg || '更新任务失败');
  }
}