// pages/TaskDetail.ets
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { getTaskDetail, updateTask, TodoItem } from '../utils/taskService'; // 确保导入 updateTask

interface TaskRouterParams {
  taskId: number;
}

@Entry
@Component
struct TaskDetailPage {
  @State taskId: number = -1;
  @State task: TodoItem | null = null;
  @State loading: boolean = true;

  // === 编辑模式状态 ===
  @State isEditing: boolean = false;
  @State editTitle: string = '';
  @State editDescription: string = '';
  @State editDate: Date = new Date();
  @State editPriority: 'NORMAL' | 'FLAGGED' = 'NORMAL';
  @State editIsDone: boolean = false;

  aboutToAppear() {
    const params = router.getParams() as TaskRouterParams;
    if (params && params.taskId) {
      this.taskId = params.taskId;
      this.loadDetail();
    } else {
      promptAction.showToast({ message: '参数错误' });
      router.back();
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
    this.isEditing = false;
  }

  // 3. 提交保存
  async saveTask() {
    if (!this.editTitle.trim()) {
      promptAction.showToast({ message: '标题不能为空' });
      return;
    }
    try {
      // 格式化日期为 ISO 字符串 (与 AddTaskDialog 逻辑一致)
      const dateStr = this.formatDateTimeForSubmit(this.editDate);

      await updateTask(this.taskId, {
        taskTitle: this.editTitle,
        taskDescription: this.editDescription,
        taskPriority: this.editPriority,
        isDone: this.editIsDone,
        taskDueDate: dateStr
      });

      promptAction.showToast({ message: '更新成功' });
      this.isEditing = false;
      router.back();
    } catch (error) {
      let msg = '更新失败';
      if (error instanceof Error) msg = error.message;
      promptAction.showToast({ message: msg });
    }
  }

  // === 辅助函数 ===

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
        Text('< 返回')
          .fontSize(16)
          .fontColor('#007DFF')
          .onClick(() => {
            if (this.isEditing) {
              this.cancelEditing();
            } else {
              router.back();
            }
          })

        Text(this.isEditing ? '编辑任务' : '任务详情')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        // 右侧操作按钮
        if (this.loading) {
          Blank().width(40)
        } else if (this.isEditing) {
          Text('保存')
            .fontSize(16)
            .fontColor('#007DFF')
            .fontWeight(FontWeight.Medium)
            .onClick(() => this.saveTask()
            )
        } else {
          Text('编辑')
            .fontSize(16)
            .fontColor('#007DFF')
            .onClick(() => this.startEditing())
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Color.White)
      .shadow({ radius: 4, color: '#05000000', offsetY: 1 })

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
            // === 1. 核心信息区域 (标题、优先级、状态) ===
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
                      .selectedColor('#999') // 完成色
                  }
                }
                .width('100%')
                .justifyContent(FlexAlign.SpaceBetween)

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