// pages/TaskDetail.ets
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { getTaskDetail, updateTask, createTask, TodoItem } from '../utils/taskService'; // 确保导入 updateTask

interface AIParsedData {
  title: string;
  description: string;
  priority: string;
  dueDate: string;
  status?: string;
  // 其他字段...
}

interface TaskRouterParams {
  taskId?: number;         // 变为可选
  aiParsedTask?: string;   // 新增参数：AI解析后的JSON字符串
}

@Entry
@Component
struct TaskDetailPage {
  @State taskId: number = -1;
  @State task: TodoItem | null = null;
  @State loading: boolean = true;

  // === 编辑模式状态 ===
  @State isEditing: boolean = false;

  // 新增状态：是否为新建模式
  @State isCreating: boolean = false;

  @State editTitle: string = '';
  @State editDescription: string = '';
  @State editDate: Date = new Date();
  @State editPriority: 'NORMAL' | 'FLAGGED' = 'NORMAL';
  @State editIsDone: boolean = false;

  aboutToAppear() {
    const params = router.getParams() as TaskRouterParams;
    if (params && params.taskId) {
      this.taskId = params.taskId;
      this.isCreating = false;
      this.loadDetail();
    }else if (params && params.aiParsedTask) {
      // --- 场景B：从 AI 解析页面跳转过来，准备新建 ---
      this.isCreating = true;
      this.loading = false; // 不需要网络加载
      this.initFromAI(params.aiParsedTask);
    }
    else {
      promptAction.showToast({ message: '参数错误' });
      router.back();
    }
  }

  // 5. 解析 AI 数据并填充表单
  initFromAI(jsonStr: string) {
    try {
      console.info('TaskDetail: 初始化AI数据', jsonStr);
      const aiData: AIParsedData = JSON.parse(jsonStr);

      // --- 填充编辑变量 ---
      this.editTitle = aiData.title || '';
      this.editDescription = aiData.description || '';

      // 转换优先级
      if (aiData.priority === 'FLAGGED') {
        this.editPriority = 'FLAGGED';
      } else {
        this.editPriority = 'NORMAL';
      }

      // 转换日期
      if (aiData.dueDate) {
        this.editDate = new Date(aiData.dueDate);
      } else {
        // 如果 AI 没解析出时间，默认设为明天或今天
        this.editDate = new Date();
      }

      // --- 核心状态设置 ---
      // 自动进入编辑模式
      this.isEditing = true;

      // 构建一个临时的 task 对象用于 UI 显示（防止 build 中读取 null 报错）
      // 注意：taskId 设为 -1 代表暂未存入数据库
      this.task = {
        taskId: -1,
        taskTitle: this.editTitle,
        taskDescription: this.editDescription,
        taskPriority: this.editPriority,
        isDone: false,
        taskDueDate: this.formatDateTimeForSubmit(this.editDate),
      } as TodoItem;

    } catch (e) {
      console.error('TaskDetail: 解析AI数据失败', e);
      promptAction.showToast({ message: 'AI数据解析错误，请手动输入' });
      // 即使解析失败，也允许用户手动创建，不退出
      this.isEditing = true;
      this.isCreating = true;
      this.task = { taskId: -1, taskTitle: '', isDone: false, taskPriority: 'NORMAL', taskDueDate: '' } as TodoItem;
    }
  }

  async loadDetail() {
    this.loading = true;
    try {
      const data = await getTaskDetail(this.taskId);
      this.task = data;
    } catch (error) {
      promptAction.showToast({ message: '获取详情失败' });
    } finally {
      this.loading = false;
    }
  }

  // === 编辑逻辑 ===

  // 1. 开启编辑模式，初始化临时变量
  startEditing() {
    if (!this.task) return;
    this.editTitle = this.task.taskTitle;
    this.editDescription = this.task.taskDescription || '';
    this.editPriority = this.task.taskPriority;
    this.editIsDone = this.task.isDone;

    // 处理日期
    if (this.task.taskDueDate) {
      this.editDate = new Date(this.task.taskDueDate);
    } else {
      this.editDate = new Date();
    }

    this.isEditing = true;
  }

  // 2. 取消编辑
  cancelEditing() {
    if (this.isCreating) {
      // 如果是新建模式下点击取消/返回，直接退回上一页
      router.back();
    } else {
      // 如果是编辑模式，只是退出编辑状态
      this.isEditing = false;
    }
  }


  // 6. 核心保存逻辑
  async saveTask() {
    console.info('TaskDetail: 开始保存任务...');

    if (!this.editTitle.trim()) {
      try { promptAction.showToast({ message: '标题不能为空' }); } catch (e) {}
      return;
    }

    try {
      // 格式化日期字符串
      const dateStr = this.formatDateTimeForSubmit(this.editDate);

      if (this.isCreating) {
        // ===========================
        // 分支 1: 调用创建接口
        // ===========================
        console.info('TaskDetail: 调用 createTask 接口');

        // 注意： Service 中 createTask 不需要 ID，参数顺序为 title, desc, date, priority
         await createTask(
          this.editTitle,
          this.editDescription,
          dateStr,
          this.editPriority
        );
        // 2. 手动构建用于 UI 显示的 task 对象
        // 注意：由于后端没给 ID，这里 taskId 依然是 -1
        this.task = {
          taskId: 0,
          taskTitle: this.editTitle,
          taskDescription: this.editDescription,
          taskPriority: this.editPriority,
          isDone: false, // 新建默认未完成
          taskDueDate: dateStr
        } as TodoItem;

        this.isCreating = false;
        this.isEditing = false;
      } else {
        // ===========================
        // 分支 2: 调用更新接口
        // ===========================
        console.info('TaskDetail: 调用 updateTask 接口');

        await updateTask(this.taskId, {
          taskTitle: this.editTitle,
          taskDescription: this.editDescription,
          taskPriority: this.editPriority,
          isDone: this.editIsDone,
          taskDueDate: dateStr
        });

        // 更新本地视图数据
        this.isEditing = false;
        if (this.task) {
          this.task.taskTitle = this.editTitle;
          this.task.taskDescription = this.editDescription;
          this.task.taskPriority = this.editPriority;
          this.task.isDone = this.editIsDone;
          this.task.taskDueDate = dateStr;
        }
      }

    } catch (error) {
      console.error('TaskDetail: API操作失败', JSON.stringify(error));
      let msg = '操作失败';
      if (error instanceof Error) msg = error.message;
      try { promptAction.showToast({ message: msg }); } catch (e) {}
    }
  }

  // 提交给后端的格式
  private formatDateTimeForSubmit(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d}T${h}:${min}:00`;
  }

  // UI 显示的格式
  formatDate(dateStr?: string): string {
    if (!dateStr) return '无截止日期';
    try {
      const date = new Date(dateStr);
      return `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate()} ${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
    } catch (e) {
      return dateStr;
    }
  }

  // 编辑模式下显示的日期格式
  formatEditDate(date: Date): string {
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${m}月${d}日 ${h}:${min}`;
  }

  // 日期选择器逻辑
  showDatePicker() {
    DatePickerDialog.show({
      start: new Date(),
      end: new Date("2030-12-31"),
      selected: this.editDate,
      onAccept: (dateValue: DatePickerResult) => {
        this.editDate.setFullYear(dateValue.year, dateValue.month, dateValue.day);
        TimePickerDialog.show({
          selected: this.editDate,
          useMilitaryTime: true,
          onAccept: (timeValue: TimePickerResult) => {
            this.editDate.setHours(timeValue.hour, timeValue.minute);
            // 触发 UI 刷新
            this.editDate = new Date(this.editDate);
          }
        })
      }
    })
  }

  build() {
    Column() {
      // === 顶部导航 ===
      Row() {
        // 返回按钮
        Text('‹ 返回')
          .fontSize(18)
          .fontColor('#007DFF')
          .fontWeight(FontWeight.Medium)
          .padding({ left: 4, right: 20 })
          .onClick(() => {
            if (this.isEditing) {
              this.cancelEditing();
            } else {
              router.replaceUrl({ url: 'pages/taskList' });
            }
          })

        // 7. 标题动态显示
        Text(this.isCreating ? '新建任务' : (this.isEditing ? '编辑任务' : '任务详情'))
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        // 操作按钮
        if (this.loading) {
          Blank().width(40)
        } else if (this.isEditing) {
          Text('保存')
            .fontSize(18)
            .fontWeight(FontWeight.Medium)
            .fontColor('#007DFF')
            .padding({ left: 20, right: 4 })
            .onClick(() => this.saveTask())
        } else {
          Text('编辑')
            .fontSize(18)
            .fontColor('#007DFF')
            .fontWeight(FontWeight.Medium)
            .padding({ left: 20, right: 4 })
            .onClick(() => this.startEditing())
        }
      }
      .width('100%')
      .height(58)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#15000000', offsetY: 2 })


      // === 内容区域 ===
      if (this.loading) {
        Column() {
          LoadingProgress().width(50).height(50).color('#007DFF')
        }
        .height('100%')
        .justifyContent(FlexAlign.Center)
      } else if (this.task) {
        Scroll() {
          Column() {
            Column() {
              if (this.isEditing) {
                // --- 编辑模式：标题输入 ---
                Text('任务标题').fontSize(12).fontColor('#999').margin({bottom: 8})
                TextInput({ text: this.editTitle, placeholder: '请输入标题' })
                  .onChange((val) => this.editTitle = val)
                  .margin({ bottom: 16 })
                  .backgroundColor('#F5F7FA')

                // --- 编辑模式：优先级切换 ---
                Row() {
                  Text('优先级').fontSize(14).fontColor('#333')
                  Row() {
                    Text(this.editPriority === 'FLAGGED' ? '高 (🚩)' : '普通')
                      .fontColor(this.editPriority === 'FLAGGED' ? '#FF4D4F' : '#666')
                      .margin({ right: 10 })
                    Toggle({ type: ToggleType.Switch, isOn: this.editPriority === 'FLAGGED' })
                      .onChange((isOn) => {
                        this.editPriority = isOn ? 'FLAGGED' : 'NORMAL';
                      })
                      .selectedColor('#FF4D4F')
                  }
                }
                .width('100%')
                .justifyContent(FlexAlign.SpaceBetween)
                .margin({ bottom: 16 })

                // --- 编辑模式：状态切换 ---
                if (!this.isCreating) {
                  Row() {
                    Text('当前状态').fontSize(14).fontColor('#333')
                    Row() {
                      Text(this.editIsDone ? '已完成' : '进行中')
                        .fontColor(this.editIsDone ? '#999' : '#007DFF')
                        .margin({ right: 10 })
                      Toggle({ type: ToggleType.Switch, isOn: this.editIsDone })
                        .onChange((isOn) => {
                          this.editIsDone = isOn;
                        })
                        .selectedColor('#999')
                    }
                  }
                  .width('100%')
                  .justifyContent(FlexAlign.SpaceBetween)
                }

              } else {
                // --- 浏览模式：标题展示 ---
                Row() {
                  if (this.task.taskPriority === 'FLAGGED') {
                    Text('🚩').fontSize(24).margin({ right: 8 })
                  }
                  Text(this.task.taskTitle)
                    .fontSize(24)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                    .layoutWeight(1)
                }
                .width('100%')
                .margin({ bottom: 16 })

                // --- 浏览模式：状态标签 ---
                Row() {
                  Text(this.task.isDone ? '已完成' : '进行中')
                    .fontSize(14)
                    .fontColor(Color.White)
                    .backgroundColor(this.task.isDone ? '#CCCCCC' : '#007DFF')
                    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
                    .borderRadius(16)

                  Blank()
                  Text(`ID: ${this.task.taskId}`).fontSize(12).fontColor('#999')
                }
                .width('100%')
              }
            }
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .margin({ top: 16, bottom: 16 })

            // === 2. 详细信息区域 (时间、描述) ===
            Column() {
              // --- 截止时间 ---
              if (this.isEditing) {
                Row() {
                  Text('截止时间').fontSize(14).fontColor('#666').width(80)
                  Row() {
                    Text(this.formatEditDate(this.editDate))
                      .fontSize(16)
                      .fontColor('#007DFF')
                    Text(' 修改 >').fontSize(14).fontColor('#007DFF')
                  }
                  .onClick(() => this.showDatePicker())
                }
                .width('100%')
                .padding({ top: 12, bottom: 12 })
                .border({ width: { bottom: 1 }, color: '#F0F0F0' })
              } else {
                Row() {
                  Text('截止时间').fontSize(14).fontColor('#666').width(80)
                  Text(this.formatDate(this.task.taskDueDate))
                    .fontSize(14)
                    .fontColor('#333')
                }
                .width('100%')
                .padding({ top: 12, bottom: 12 })
                .border({ width: { bottom: 1 }, color: '#F0F0F0' })
              }

              // --- 任务描述 ---
              Text('任务描述').fontSize(14).fontColor('#666').width('100%').margin({ top: 12, bottom: 8 })

              if (this.isEditing) {
                TextArea({ text: this.editDescription, placeholder: '添加详细说明...' })
                  .onChange((val) => this.editDescription = val)
                  .height(100)
                  .backgroundColor('#F5F7FA')
                  .borderRadius(8)
              } else {
                Text(this.task.taskDescription || '暂无描述')
                  .fontSize(16)
                  .fontColor('#333')
                  .lineHeight(24)
              }
            }
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(16)

            // 底部留白，防止内容被遮挡
            Blank().height(50)
          }
          .padding(16)
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }
}