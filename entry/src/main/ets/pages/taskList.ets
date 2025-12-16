import router from '@ohos.router';
import { fetchTasks, createTask, updateTask, deleteTask } from '../utils/taskService';
import promptAction from '@ohos.promptAction';
import { PromptAction } from '@kit.ArkUI';

// 确保接口定义与 TaskService.ets 中的 fetchTasks 返回的一致
interface TodoItem {
  taskId: number;
  taskTitle: string;
  taskDescription?: string;
  isDone: boolean;
  taskPriority: 'NORMAL' | 'FLAGGED'; // 核心字段
  taskDueDate?: string;
}


@CustomDialog
struct AddTaskDialog {
  controller: CustomDialogController = new CustomDialogController({
    builder: this,
    alignment: DialogAlignment.Center,
    customStyle: true
  });
  // 回调函数增加 priority 参数
  confirm: (taskTitle: string, taskDescription: string, taskDueDate: string, priority: 'NORMAL' | 'FLAGGED') => void = () => {};

  @State taskTitle: string = '';
  @State taskDescription: string = '';
  @State selectedDate: Date = new Date();
  @State priority: 'NORMAL' | 'FLAGGED' = 'NORMAL'; // 新增：优先级状态

  // 提交给后端的格式 (ISO 8601)
  private formatDateTimeForSubmit(date: Date): string {
    const y = date.getFullYear();
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${y}-${m}-${d}T${h}:${min}:00`;
  }

  // UI 显示的格式
  private getDisplayDate(date: Date): string {
    const m = (date.getMonth() + 1).toString().padStart(2, '0');
    const d = date.getDate().toString().padStart(2, '0');
    const h = date.getHours().toString().padStart(2, '0');
    const min = date.getMinutes().toString().padStart(2, '0');
    return `${m}月${d}日 ${h}:${min}`;
  }

  build() {
    Column() {
      Text('新建待办任务')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor('#1A1A1A')
        .margin({ bottom: 24 })
        .width('100%')
        .textAlign(TextAlign.Start)

      // 标题
      Text('标题').fontSize(14).fontColor('#666').margin({ bottom: 8 }).width('100%')
      TextInput({ placeholder: '要做什么？', text: this.taskTitle })
        .onChange((value:string) => { this.taskTitle = value; })
        .margin({ bottom: 16 })
        .height(48)
        .backgroundColor('#F5F7FA')
        .borderRadius(12)

      // 描述
      Text('描述').fontSize(14).fontColor('#666').margin({ bottom: 8 }).width('100%')
      TextInput({ placeholder: '添加详细说明...', text: this.taskDescription })
        .onChange((value) => { this.taskDescription = value; })
        .margin({ bottom: 16 })
        .height(48)
        .backgroundColor('#F5F7FA')
        .borderRadius(12)

      // 日期时间选择
      Text('截止时间').fontSize(14).fontColor('#666').margin({ bottom: 8 }).width('100%')
      Row() {
        Text(this.getDisplayDate(this.selectedDate))
          .fontSize(16)
          .fontColor('#333')
          .fontWeight(FontWeight.Medium)

        Text('修改 >')
          .fontSize(14)
          .fontColor('#007DFF')
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#F5F7FA')
      .borderRadius(12)
      .padding({ left: 16, right: 16 })
      .margin({ bottom: 16 }) // 调整间距
      .onClick(() => {
        DatePickerDialog.show({
          start: new Date(),
          end: new Date("2030-12-31"),
          selected: this.selectedDate,
          onAccept: (dateValue: DatePickerResult) => {
            this.selectedDate.setFullYear(dateValue.year, dateValue.month, dateValue.day);
            TimePickerDialog.show({
              selected: this.selectedDate,
              useMilitaryTime: true,
              onAccept: (timeValue: TimePickerResult) => {
                this.selectedDate.setHours(timeValue.hour, timeValue.minute);
                this.selectedDate = new Date(this.selectedDate);
              }
            })
          }
        })
      })

      // === 新增：优先级选择 ===
      Text('优先级').fontSize(14).fontColor('#666').margin({ bottom: 8 }).width('100%')
      Row() {
        Row() {
          // 图标
          Text(this.priority === 'FLAGGED' ? '🚩' : '🏳️')
            .fontSize(18)
            .margin({ right: 8 })

          // 文字
          Text(this.priority === 'FLAGGED' ? '高优先级' : '普通')
            .fontSize(16)
            .fontColor(this.priority === 'FLAGGED' ? '#FF4D4F' : '#333')
            .fontWeight(this.priority === 'FLAGGED' ? FontWeight.Bold : FontWeight.Normal)
        }

        // 切换开关 (模拟 Switch 或者直接点击整行切换)
        Toggle({ type: ToggleType.Switch, isOn: this.priority === 'FLAGGED' })
          .selectedColor('#FF4D4F')
          .switchPointColor('#FFFFFF')
          .onChange((isOn: boolean) => {
            this.priority = isOn ? 'FLAGGED' : 'NORMAL';
          })
      }
      .width('100%')
      .height(48)
      .justifyContent(FlexAlign.SpaceBetween)
      .alignItems(VerticalAlign.Center)
      .backgroundColor('#F5F7FA')
      .borderRadius(12)
      .padding({ left: 16, right: 16 })
      .margin({ bottom: 30 })

      // 按钮组
      Row({ space: 12 }) {
        Button('取消')
          .onClick(() => { this.controller.close(); })
          .backgroundColor('#F5F7FA')
          .fontColor('#666')
          .layoutWeight(1)
          .height(44)
          .borderRadius(22)

        Button('创建任务')
          .onClick(() => {
            if (!this.taskTitle.trim()) {
              const uiContext: UIContext = this.getUIContext();
              const promptAction: PromptAction = uiContext.getPromptAction();
              promptAction.showToast({ message: '请输入任务标题' });
              return;
            }

            const dateStr = this.formatDateTimeForSubmit(this.selectedDate);
            // 传递 priority
            this.confirm(this.taskTitle, this.taskDescription, dateStr, this.priority);

            this.controller.close();
            // 重置状态
            this.taskTitle = '';
            this.taskDescription = '';
            this.priority = 'NORMAL';
            this.selectedDate = new Date();
          })
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .layoutWeight(1)
          .height(44)
          .borderRadius(22)
          .shadow({ radius: 8, color: 'rgba(0,125,255,0.3)', offsetY: 4 })
      }
      .width('100%')
    }
    .width('90%')
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(24)
  }
}

@Entry
@Component
struct TaskList {
  @State todos: TodoItem[] = [];
  @State loading: boolean = false;

  dialogController: CustomDialogController = new CustomDialogController({
    builder: AddTaskDialog({
      confirm: (title: string, desc: string, date: string, priority: 'NORMAL' | 'FLAGGED') => {
        this.addTodo(title, desc, date, priority);
      }
    }),
    alignment: DialogAlignment.Center,
    customStyle: true,
    autoCancel: true
  });


  // onPageShow 在页面每次显示时都会触发（包括第一次进入和从详情页返回）
  onPageShow() {
    this.loadTasks();
  }
  // -----------------------------------------------------------------

  async loadTasks() {

    this.loading = true;
    try {
      const tasks = await fetchTasks();
      this.todos = tasks.sort((a, b) => {
        if (a.isDone !== b.isDone) return Number(a.isDone) - Number(b.isDone);
        if (a.taskPriority !== b.taskPriority) return a.taskPriority === 'FLAGGED' ? -1 : 1;
        return new Date(b.taskDueDate || 0).getTime() - new Date(a.taskDueDate || 0).getTime();
      });
    } catch (error) {
      console.error('加载任务失败:', JSON.stringify(error));
    } finally {
      this.loading = false;
    }
  }


  async addTodo(title: string, desc: string, date: string, priority: 'NORMAL' | 'FLAGGED'): Promise<void> {
    try {
      await createTask(title, desc, date, priority);
      await this.loadTasks();
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '任务添加成功' });
    } catch (error) {
      let msg = '添加失败';
      if (error instanceof Error) msg = error.message;
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: msg });
    }
  }

  async toggleIsDone(index: number): Promise<void> {
    const item = this.todos[index];
    try {
      await updateTask(item.taskId, {
        isDone: !item.isDone
      });
      await this.loadTasks();
    } catch (error) {
      console.error('更新失败:', JSON.stringify(error));
    }
  }

  async deleteTodo(index: number): Promise<void> {
    const taskId = this.todos[index].taskId;
    try {
      await deleteTask(taskId);
      await this.loadTasks();
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '任务已删除' });

    } catch (error) {
      console.error('删除失败:', JSON.stringify(error));
    }
  }

  formatDisplayDate(dateStr?: string): string {
    if (!dateStr) return '';
    try {
      const date = new Date(dateStr);
      const m = (date.getMonth() + 1).toString().padStart(2, '0');
      const d = date.getDate().toString().padStart(2, '0');
      const h = date.getHours().toString().padStart(2, '0');
      const min = date.getMinutes().toString().padStart(2, '0');
      return `${m}-${d} ${h}:${min}`;
    } catch (e) {
      return dateStr;
    }
  }

  getStatusColor(isDone: boolean): string {
    return isDone ? '#999999' : '#007DFF';
  }

  getStatusText(isDone: boolean): string {
    return isDone ? '已完成' : '进行中';
  }

  getStatusBgColor(isDone: boolean): string {
    return isDone ? '#F0F0F0' : '#E6F2FF';
  }

  build() {
    Stack() {

      Column() {
        // 顶部导航栏
        Row() {
          Text('<')
            .fontSize(24)
            .fontColor('#333')
            .onClick(() => {router.replaceUrl({ url: 'pages/welcome' });})
            .padding({ right: 16 })

          Column() {
            Text('我的待办')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .fontColor('#1A1A1A')
            Text(`${this.todos.filter(t => !t.isDone).length} 项进行中`)
              .fontSize(12)
              .fontColor('#999')
              .margin({ top: 2 })
          }
          .alignItems(HorizontalAlign.Start)

          Blank()


          // 添加AI按钮
          Row({ space: 12 }) {
            // AI智能创建按钮
            Text('🤖')
              .fontSize(20)
              .onClick(() => {
                router.pushUrl({ url: 'pages/AITaskInput' });
              })

            // 每日摘要按钮
            Text('📊')
              .fontSize(20)
              .onClick(() => {
                router.pushUrl({ url: 'pages/DailySummaryList' });
              })
          }






        }
        .width('100%')
        .height(60)
        .alignItems(VerticalAlign.Center)
        .padding({ left: 16, right: 16 })
        .backgroundColor(Color.White)

        // 任务列表区域
        if (this.loading) {
          Column() {
            LoadingProgress().width(40).height(40).color('#007DFF')
            Text('同步任务中...').fontSize(14).fontColor('#999').margin({ top: 10 })
          }.height('80%').justifyContent(FlexAlign.Center)
        } else if (this.todos.length === 0) {
          Column() {
            Image($r('app.media.startIcon'))
              .width(100).height(100).opacity(0.3).grayscale(1)
            Text('暂无待办事项')
              .fontSize(16)
              .fontColor('#999')
              .margin({ top: 16 })
          }.height('80%').justifyContent(FlexAlign.Center)
        } else {
          List({ space: 16 }) {
            ForEach(this.todos, (item: TodoItem, index) => {
              ListItem() {
                // === 卡片容器 ===
                Row() {
                  // 左侧：Checkbox
                  Checkbox()
                    .select(item.isDone)
                    .selectedColor('#007DFF')
                    .onChange(() => {
                      this.toggleIsDone(index);
                    })
                    .width(24)
                    .height(24)
                    .margin({ right: 12 })

                  // 中间：信息区域
                  Column() {
                    // 标题行 + 状态标签
                    Row() {
                      Row() {

                        if (item.taskPriority === 'FLAGGED' && !item.isDone) {
                          Text('🚩')
                            .fontSize(14)
                            .margin({ right: 4 })
                        }

                        Text(item.taskTitle)
                          .fontSize(18)
                          .fontWeight(FontWeight.Medium)
                          .fontColor(item.isDone ? '#AAA' : (item.taskPriority === 'FLAGGED' ? '#333' : '#333')) // 也可以让高优先级标题变红
                          .decoration({
                            type: item.isDone ? TextDecorationType.LineThrough : TextDecorationType.None
                          })
                          .maxLines(1)
                          .textOverflow({ overflow: TextOverflow.Ellipsis })
                      }
                      .layoutWeight(1)


                      Text(this.getStatusText(item.isDone))
                        .fontSize(10)
                        .fontColor(this.getStatusColor(item.isDone))
                        .backgroundColor(this.getStatusBgColor(item.isDone))
                        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                        .borderRadius(12)
                        .margin({ left: 8 })
                    }
                    .width('100%')
                    .justifyContent(FlexAlign.SpaceBetween)

                    // 描述
                    if (item.taskDescription) {
                      Text(item.taskDescription)
                        .fontSize(14)
                        .fontColor('#888')
                        .maxLines(2)
                        .textOverflow({ overflow: TextOverflow.Ellipsis })
                        .margin({ top: 6 })
                        .lineHeight(20)
                    }

                    // 底部行：日期 + 删除
                    Row() {
                      // 日期
                      if (item.taskDueDate) {
                        Row() {
                          Text('🕒')
                            .fontSize(12)
                            .margin({ right: 4 })

                          Text(this.formatDisplayDate(item.taskDueDate))
                            .fontSize(13)
                            // 如果高优先级且未完成，日期显示为红色以示紧迫
                            .fontColor(item.isDone ? '#BBB' : (item.taskPriority === 'FLAGGED' ? '#FF4D4F' : '#FF9800'))
                        }
                        .backgroundColor(item.taskPriority === 'FLAGGED' && !item.isDone ? '#FFF0F0' : '#FFF8F0') // 高优先级背景泛红
                        .padding({ left: 6, right: 8, top: 2, bottom: 2 })
                        .borderRadius(4)
                        .opacity(item.isDone ? 0.6 : 1)
                      }

                      Blank()

                      Button() {
                        Text('删除')
                          .fontSize(12)
                          .fontColor('#FF4D4F')
                      }
                      .backgroundColor('transparent')
                      .height(30)
                      .onClick(() => {
                        this.deleteTodo(index);
                      })
                    }
                    .width('100%')
                    .margin({ top: 12 })
                    .alignItems(VerticalAlign.Center)

                  }
                  .layoutWeight(1)
                  .alignItems(HorizontalAlign.Start)
                  .onClick(() => {

                    router.pushUrl({
                      url: 'pages/taskDetail',
                      params: {
                        taskId: item.taskId // 传递 ID
                      }
                    }, router.RouterMode.Standard, (err) => {
                      if (err) {
                        console.error(`Invoke pushUrl failed, code is ${err.code}, message is ${err.message}`);
                      }
                    });
                  })
                }
                .width('100%')
                .padding(16)
                .borderRadius(16)
                .backgroundColor(Color.White)
                .shadow({
                  radius: 6,
                  // 高优先级任务阴影带一点点红色，强调感
                  color: (item.taskPriority === 'FLAGGED' && !item.isDone) ? 'rgba(255, 77, 79, 0.15)' : '#0D000000',
                  offsetY: 2
                })
              }
            }, (item: TodoItem) => item.taskId.toString())
          }
          .width('100%')
          .height('100%')
          .padding({ left: 16, right: 16, bottom: 80 })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F5F7FA')

      // FAB
      Button('+')
        .fontSize(32)
        .fontColor('#FFFFFF')
        .backgroundColor('#007DFF')
        .width(60)
        .height(60)
        .borderRadius(30)
        .shadow({ radius: 10, color: 'rgba(0,125,255,0.4)', offsetY: 5 })
        .position({ x: '78%', y: '85%' })
        .onClick(() => {
          this.dialogController.open();
        })
    }
  }
}