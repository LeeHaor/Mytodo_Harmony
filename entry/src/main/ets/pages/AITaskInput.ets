// entry/src/main/ets/pages/AITaskInput.ets
import router from '@ohos.router';
import { AIService, AITaskParseResponse, AITaskCreateResponse } from '../service/AIService';
import { createTask } from '../utils/taskService'; // 修正导入路径
import { PromptAction, UIContext } from '@ohos.arkui.UIContext';


@Entry
@Component
struct AITaskInput {
  @State naturalLanguage: string = '';
  @State isLoading: boolean = false;
  @State isParsing: boolean = false;
  @State parsedTask: AITaskParseResponse | null = null;
  @State showPreview: boolean = false;
  @State confidence: number = 0;
  @State autoConfirm: boolean = false;

  // 清空输入
  private clearInput(): void {
    this.naturalLanguage = '';
    this.parsedTask = null;
    this.showPreview = false;
    this.confidence = 0;
  }

  // 解析自然语言
  private async parseNaturalLanguage(): Promise<void> {
    if (!this.naturalLanguage.trim()) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '请输入任务描述', duration: 2000 });
      return;
    }

    this.isParsing = true;
    try {
      const result = await AIService.parseTask(this.naturalLanguage);
      this.parsedTask = result;
      this.confidence = result.confidence;
      this.showPreview = true;

      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: `AI解析完成，置信度：${(result.confidence * 100).toFixed(0)}%`,
        duration: 2000
      });
    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('AI解析失败:', JSON.stringify(error));
      promptAction.showToast({
        message: 'AI解析失败，请重试或手动创建任务',
        duration: 3000
      });
    } finally {
      this.isParsing = false;
    }
  }

  // 创建任务
  private async createTask(): Promise<void> {
    if (!this.naturalLanguage.trim()) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '请输入任务描述', duration: 2000 });
      return;
    }

    this.isLoading = true;
    try {
      const result = await AIService.createTask(this.naturalLanguage, this.autoConfirm);

      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: '任务创建成功！',
        duration: 2000
      });

      // 延迟返回任务列表
      setTimeout(() => {
        router.replaceUrl({ url: 'pages/taskList' });
      }, 1500);

    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('AI创建任务失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '创建任务失败，请手动创建',
        duration: 3000
      });
    } finally {
      this.isLoading = false;
    }
  }

  // 手动创建任务（使用AI解析的结果）
  private async createTaskFromPreview(): Promise<void> {
    if (!this.parsedTask) return;

    this.isLoading = true;
    try {
      // 使用taskService的createTask方法创建任务
      await createTask(
        this.parsedTask.title,
        this.parsedTask.description,
        this.parsedTask.dueDate,
        this.parsedTask.priority
      );

      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: '任务创建成功！',
        duration: 2000
      });

      // 延迟返回任务列表
      setTimeout(() => {
        router.replaceUrl({ url: 'pages/taskList' });
      }, 1500);

    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('创建任务失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '创建任务失败',
        duration: 3000
      });
    } finally {
      this.isLoading = false;
    }
  }

  // 获取状态颜色
  private getStatusColor(status: string): string {
    switch(status) {
      case 'PENDING': return '#FF9800';
      case 'IN_PROGRESS': return '#2196F3';
      case 'COMPLETED': return '#4CAF50';
      default: return '#9E9E9E';
    }
  }

  // 获取优先级颜色
  private getPriorityColor(priority: string): string {
    return priority === 'FLAGGED' ? '#FF3B30' : '#34C759';
  }

  // 格式化日期显示
  private formatDate(dateString: string): string {
    try {
      const date = new Date(dateString);
      return `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate().toString().padStart(2, '0')} ${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
    } catch (e) {
      return dateString;
    }
  }

  build() {
    Column() {
      // 头部导航栏
      Row() {
        Text('<')
          .fontSize(24)
          .fontColor('#007DFF')
          .onClick(() => {
            router.back();
          })
          .padding({ right: 16 })

        Text('AI智能创建')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)

        Blank()
      }
      .width('100%')
      .height(60)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column() {
          // 输入区域
          Column() {
            Text('用自然语言描述你的任务')
              .fontSize(16)
              .fontColor('#333')
              .margin({ bottom: 12 })
              .width('100%')
              .textAlign(TextAlign.Start)

            // 关键修改：TextArea需要正确绑定value
            TextArea({
              placeholder: '例如：明天下午3点前完成项目报告，这个很重要需要标记',
              text: this.naturalLanguage // 绑定到状态变量
            })
              .width('100%')
              .height(120)
              .backgroundColor('#F5F7FA')
              .borderRadius(12)
              .padding(12)
              .onChange((value: string) => {
                this.naturalLanguage = value; // 更新状态变量
              })

            // 输入提示
            Column() {
              Text('💡 输入提示：')
                .fontSize(14)
                .fontColor('#666')
                .margin({ bottom: 8 })
                .width('100%')
                .textAlign(TextAlign.Start)

              Text('• 包含时间：明天下午3点前')
                .fontSize(13)
                .fontColor('#999')
                .margin({ bottom: 4 })
              Text('• 包含优先级：这个很重要需要标记')
                .fontSize(13)
                .fontColor('#999')
                .margin({ bottom: 4 })
              Text('• 包含状态：今天开始做XXX')
                .fontSize(13)
                .fontColor('#999')
            }
            .width('100%')
            .padding({ top: 16 })

            // 操作按钮
            Row({ space: 12 }) {
              Button('解析任务')
                .layoutWeight(1)
                .height(45)
                .backgroundColor(this.naturalLanguage.trim() && !this.isParsing ? '#007DFF' : '#CCCCCC')
                .fontColor(Color.White)
                .enabled(!!this.naturalLanguage.trim() && !this.isParsing)
                .onClick(() => {
                  this.parseNaturalLanguage();
                })

              Button('直接创建')
                .layoutWeight(1)
                .height(45)
                .backgroundColor(this.naturalLanguage.trim() && !this.isLoading ? '#34C759' : '#CCCCCC')
                .fontColor(Color.White)
                .enabled(!!this.naturalLanguage.trim() && !this.isLoading)
                .onClick(() => {
                  this.createTask();
                })
            }
            .width('100%')
            .margin({ top: 20 })

            // 自动确认开关
            if (this.showPreview) {
              Row() {
                Text('自动确认高置信度任务')
                  .fontSize(14)
                  .fontColor('#666')
                Toggle({ type: ToggleType.Switch, isOn: this.autoConfirm })
                  .selectedColor('#007DFF')
                  .onChange((value: boolean) => {
                    this.autoConfirm = value;
                  })
              }
              .width('100%')
              .justifyContent(FlexAlign.SpaceBetween)
              .margin({ top: 16 })
            }

            // 加载指示器
            if (this.isParsing || this.isLoading) {
              Row() {
                LoadingProgress()
                  .color('#007DFF')
                  .width(20)
                  .height(20)
                Text(this.isParsing ? 'AI正在解析...' : '正在创建任务...')
                  .fontSize(14)
                  .fontColor('#666')
                  .margin({ left: 8 })
              }
              .width('100%')
              .justifyContent(FlexAlign.Center)
              .margin({ top: 20 })
            }
          }
          .width('100%')
          .padding(20)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 16, left: 16, right: 16 })

          // AI解析结果预览
          if (this.showPreview && this.parsedTask) {
            Column() {
              // 标题和置信度
              Row() {
                Text('AI解析结果')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333')

                Blank()

                // 置信度指示器
                Row() {
                  Text('置信度')
                    .fontSize(12)
                    .fontColor('#666')
                    .margin({ right: 8 })

                  // 进度条
                  Stack() {
                    // 背景
                    Row()
                      .width(60)
                      .height(8)
                      .backgroundColor('#EEEEEE')
                      .borderRadius(4)

                    // 填充
                    Row()
                      .width(`${this.confidence * 60}vp`)
                      .height(8)
                      .backgroundColor(this.confidence > 0.7 ? '#4CAF50' :
                        this.confidence > 0.4 ? '#FF9800' : '#FF3B30')
                      .borderRadius(4)
                  }
                  .margin({ right: 8 })

                  Text(`${(this.confidence * 100).toFixed(0)}%`)
                    .fontSize(12)
                    .fontColor(this.confidence > 0.7 ? '#4CAF50' :
                      this.confidence > 0.4 ? '#FF9800' : '#FF3B30')
                }
                .alignItems(VerticalAlign.Center)
              }
              .width('100%')
              .margin({ bottom: 20 })

              // AI解释
              if (this.parsedTask.aiInterpretation) {
                Text(this.parsedTask.aiInterpretation)
                  .fontSize(14)
                  .fontColor('#666')
                  .backgroundColor('#F8F9FA')
                  .padding(12)
                  .borderRadius(8)
                  .margin({ bottom: 16 })
              }

              // 任务详情卡片
              Column() {
                // 任务标题
                Row() {
                  Text(this.parsedTask.title)
                    .fontSize(16)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#333')
                    .layoutWeight(1)
                    .margin({ right: 8 })

                  // 优先级标签
                  Text(this.parsedTask.priority === 'FLAGGED' ? '高优先级' : '普通')
                    .fontSize(12)
                    .fontColor(Color.White)
                    .backgroundColor(this.getPriorityColor(this.parsedTask.priority))
                    .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                    .borderRadius(10)
                }
                .width('100%')
                .margin({ bottom: 12 })

                // 任务描述
                if (this.parsedTask.description) {
                  Text(this.parsedTask.description)
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ bottom: 16 })
                }

                // 详细信息
                Column() {
                  // 状态
                  Row() {
                    Text('状态')
                      .fontSize(14)
                      .fontColor('#999')
                      .width(60)
                    Text(this.parsedTask.status === 'PENDING' ? '待处理' :
                      this.parsedTask.status === 'IN_PROGRESS' ? '进行中' : '已完成')
                      .fontSize(14)
                      .fontColor(this.getStatusColor(this.parsedTask.status))
                  }
                  .width('100%')
                  .margin({ bottom: 8 })

                  // 截止时间
                  Row() {
                    Text('截止时间')
                      .fontSize(14)
                      .fontColor('#999')
                      .width(60)
                    Text(this.formatDate(this.parsedTask.dueDate))
                      .fontSize(14)
                      .fontColor('#333')
                  }
                  .width('100%')
                  .margin({ bottom: 8 })

                  // 标签（使用Row代替Wrap）
                  if (this.parsedTask.tags && this.parsedTask.tags.length > 0) {
                    Column() {
                      Text('标签')
                        .fontSize(14)
                        .fontColor('#999')
                        .width('100%')
                        .margin({ bottom: 8 })

                      // 使用Row水平排列标签
                      Row() {
                        ForEach(this.parsedTask.tags.slice(0, 3), (tag: string, index: number) => {
                          Text(tag)
                            .fontSize(12)
                            .fontColor('#666')
                            .backgroundColor('#F0F0F0')
                            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                            .borderRadius(4)
                            .margin({ right: 8 })
                        })

                        // 如果有更多标签，显示数量
                        if (this.parsedTask.tags.length > 3) {
                          Text(`+${this.parsedTask.tags.length - 3}`)
                            .fontSize(12)
                            .fontColor('#999')
                        }
                      }
                      .width('100%')
                      .justifyContent(FlexAlign.Start)
                    }
                    .width('100%')
                    .margin({ top: 8 })
                  }
                }
                .width('100%')
                .padding({ top: 12, bottom: 12 })
                .border({ width: { top: 1 }, color: '#F0F0F0' })
              }
              .width('100%')
              .padding(16)
              .backgroundColor('#F8F9FA')
              .borderRadius(12)

              // 预览操作按钮
              Row({ space: 12 }) {
                Button('手动调整')
                  .layoutWeight(1)
                  .height(45)
                  .backgroundColor('#F5F7FA')
                  .fontColor('#666')
                  .onClick(() => {
                    // 跳转到任务创建页面，携带解析结果
                    console.log('【AI解析结果 - 准备跳转】:', JSON.stringify(this.parsedTask, null, 2));
                    router.pushUrl({
                      url: 'pages/taskDetail',
                      params: {
                        aiParsedTask: JSON.stringify(this.parsedTask)
                      }
                    });
                  })

                Button('确认创建')
                  .layoutWeight(1)
                  .height(45)
                  .backgroundColor('#007DFF')
                  .fontColor(Color.White)
                  .onClick(() => {
                    this.createTaskFromPreview();
                  })
              }
              .width('100%')
              .margin({ top: 20 })
            }
            .width('100%')
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .margin({ top: 16, left: 16, right: 16, bottom: 30 })
          }

          // 使用示例
          if (!this.showPreview) {
            Column() {
              Text('💡 使用示例')
                .fontSize(16)
                .fontColor('#333')
                .margin({ bottom: 12 })
                .width('100%')
                .textAlign(TextAlign.Start)

              // 示例列表
              Column() {
                this.buildExampleItem('今天下午完成周报', '🚩 高优先级任务，今天截止')
                this.buildExampleItem('明天10点开会讨论项目', '🗓️ 明天上午的会议')
                this.buildExampleItem('下周完成项目文档编写', '📝 下周的重要任务')
                this.buildExampleItem('月底前提交报销单', '💰 财务相关任务')
              }
            }
            .width('100%')
            .padding(20)
            .backgroundColor(Color.White)
            .borderRadius(16)
            .margin({ top: 16, left: 16, right: 16, bottom: 30 })
          }

          // 底部留白
          Blank().height(50)
        }
        .width('100%')
      }
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }

  @Builder
  buildExampleItem(exampleText: string, description: string) {
    Row() {
      Column({ space: 4 }) {
        Text(exampleText)
          .fontSize(14)
          .fontColor('#333')
        Text(description)
          .fontSize(12)
          .fontColor('#999')
      }
      .layoutWeight(1)

      // 复制按钮 - 关键修改：确保点击后更新TextArea
      Image($r('app.media.ic_copy'))
        .width(20)
        .height(20)
        .objectFit(ImageFit.Contain)
        .onClick(() => {
          // 更新自然语言输入
          this.naturalLanguage = exampleText;

          // 为了确保UI更新，可以添加以下代码
          const uiContext: UIContext = this.getUIContext();
          const promptAction: PromptAction = uiContext.getPromptAction();
          promptAction.showToast({
            message: '示例已复制到输入框',
            duration: 1000
          });

          // 如果有预览，清除预览状态
          if (this.showPreview) {
            this.showPreview = false;
            this.parsedTask = null;
          }
        })
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 })
    .border({ width: { bottom: 1 }, color: '#F0F0F0' })
  }
}