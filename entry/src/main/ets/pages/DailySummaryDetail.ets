// entry/src/main/ets/pages/DailySummaryDetail.ets
import router from '@ohos.router';
import { PromptAction, UIContext } from '@ohos.arkui.UIContext';

interface SummaryDetailParams {
  summaryId: number;
  summaryDate: string;
  summaryContent: string;
}

@Entry
@Component
struct DailySummaryDetail {
  @State summaryId: number = 0;
  @State summaryDate: string = '';
  @State summaryContent: string = '';
  @State formattedDate: string = '';
  @State timeOfDay: string = '';
  @State paragraphs: string[] = [];

  aboutToAppear() {
    const params = router.getParams() as SummaryDetailParams;
    if (params) {
      this.summaryId = params.summaryId;
      this.summaryDate = params.summaryDate;
      this.summaryContent = params.summaryContent;
      this.formattedDate = this.formatDate(params.summaryDate);
      this.timeOfDay = this.getTimeOfDay();
      this.paragraphs = this.splitIntoParagraphs(params.summaryContent);
    }
  }

  // 分割内容为段落
  private splitIntoParagraphs(content: string): string[] {
    let paragraphs = content.split(/\n+/);
    if (paragraphs.length === 1) {
      // 如果没有明显分段，按句号分割
      paragraphs = content.split(/[。！？.!?]/).filter(p => p.trim());
    }
    return paragraphs.filter(p => p.trim());
  }

  // 格式化日期
  private formatDate(dateString: string): string {
    try {
      const date = new Date(dateString);
      const weekdays = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];
      const weekday = weekdays[date.getDay()];
      return `${date.getFullYear()}年${(date.getMonth() + 1).toString().padStart(2, '0')}月${date.getDate().toString().padStart(2, '0')}日 ${weekday}`;
    } catch (e) {
      return dateString;
    }
  }

  // 获取时间段问候语
  private getTimeOfDay(): string {
    const hour = new Date().getHours();
    if (hour < 6) return '深夜好';
    if (hour < 12) return '上午好';
    if (hour < 14) return '中午好';
    if (hour < 18) return '下午好';
    return '晚上好';
  }

  // 分享功能（待实现）
  private shareSummary() {
    const uiContext: UIContext = this.getUIContext();
    const promptAction: PromptAction = uiContext.getPromptAction();
    promptAction.showToast({
      message: '分享功能开发中',
      duration: 2000
    });
  }

  // 保存到本地（待实现）
  private saveToLocal() {
    const uiContext: UIContext = this.getUIContext();
    const promptAction: PromptAction = uiContext.getPromptAction();
    promptAction.showToast({
      message: '已保存到本地',
      duration: 2000
    });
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

        Text('摘要详情')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)

        Blank()

        // 操作菜单
        Row({ space: 16 }) {
          Text('分享')
            .fontSize(14)
            .fontColor('#007DFF')
            .onClick(() => {
              this.shareSummary();
            })

          Text('保存')
            .fontSize(14)
            .fontColor('#007DFF')
            .onClick(() => {
              this.saveToLocal();
            })
        }
      }
      .width('100%')
      .height(60)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Color.White)

      Scroll() {
        Column() {
          // 日期卡片
          Column() {
            Text(this.formattedDate)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .margin({ bottom: 8 })

            Text(`${this.timeOfDay}，这是你${this.summaryDate === new Date().toISOString().split('T')[0] ? '今天' : '那天'}的任务总结`)
              .fontSize(14)
              .fontColor('#666')
          }
          .width('100%')
          .padding(24)
          .backgroundColor('#F8F9FA')
          .borderRadius(16)
          .margin({ top: 16, left: 16, right: 16 })

          // 摘要内容卡片
          Column() {
            // 装饰性图标
            Row() {
              Text('📊')
                .fontSize(24)
                .margin({ right: 12 })

              Column() {
                Text('任务总结')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#333')
                Text('基于你的任务完成情况生成')
                  .fontSize(12)
                  .fontColor('#999')
              }
            }
            .width('100%')
            .margin({ bottom: 20 })

            // 内容区域
            Column() {
              // 使用状态变量中的段落
              ForEach(this.paragraphs, (paragraph: string, index: number) => {
                Row({ space: 12 }) {
                  // 段落序号
                  Text((index + 1).toString())
                    .fontSize(14)
                    .fontColor('#007DFF')
                    .fontWeight(FontWeight.Bold)
                    .width(24)
                    .height(24)
                    .backgroundColor('#E6F2FF')
                    .borderRadius(12)
                    .textAlign(TextAlign.Center)

                  // 段落内容
                  Text(paragraph.trim() + (index < this.paragraphs.length - 1 ? '。' : ''))
                    .fontSize(15)
                    .fontColor('#444')
                    .lineHeight(24)
                    .layoutWeight(1)
                }
                .width('100%')
                .margin({ bottom: 16 })
              })
            }
            .width('100%')

            // 分析标签（使用Row代替Wrap）
            this.buildAnalysisTags()
          }
          .width('100%')
          .padding(24)
          .backgroundColor(Color.White)
          .borderRadius(16)
          .margin({ top: 16, left: 16, right: 16 })

          // 操作建议卡片
          Column() {
            Text('💡 后续建议')
              .fontSize(16)
              .fontWeight(FontWeight.Bold)
              .fontColor('#333')
              .margin({ bottom: 12 })

            Column({ space: 12 }) {
              this.buildSuggestionItem('查看任务列表', '点击下方按钮查看你的所有任务')
              this.buildSuggestionItem('制定明日计划', '为明天提前规划重要任务')
              this.buildSuggestionItem('调整任务优先级', '根据总结重新安排任务优先级')
            }
          }
          .width('100%')
          .padding(20)
          .backgroundColor('#FFF9E6')
          .borderRadius(16)
          .margin({ top: 16, left: 16, right: 16 })

          // AI标识
          Row() {
            Text('🤖')
              .fontSize(16)
              .margin({ right: 8 })

            Text('本摘要由AI生成，旨在帮助你更好地管理时间')
              .fontSize(12)
              .fontColor('#999')
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ top: 24, bottom: 40 })
        }
        .width('100%')
      }
      .scrollable(ScrollDirection.Vertical)
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)

      // 底部操作栏
      Row({ space: 12 }) {
        Button('返回列表')
          .layoutWeight(1)
          .height(45)
          .backgroundColor('#F5F7FA')
          .fontColor('#666')
          .borderRadius(22)
          .onClick(() => {
            router.back();
          })

        Button('查看任务')
          .layoutWeight(1)
          .height(45)
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .borderRadius(22)
          .onClick(() => {
            router.pushUrl({ url: 'pages/taskList' });
          })
      }
      .width('100%')
      .padding(16)
      .backgroundColor(Color.White)
      .shadow({ radius: 8, color: '#15000000', offsetY: -2 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }

  @Builder
  buildSuggestionItem(title: string, description: string) {
    Row({ space: 12 }) {
      // 图标
      Text('→')
        .fontSize(16)
        .fontColor('#007DFF')
        .width(24)
        .textAlign(TextAlign.Center)

      Column({ space: 2 }) {
        Text(title)
          .fontSize(14)
          .fontColor('#333')
        Text(description)
          .fontSize(12)
          .fontColor('#666')
      }
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 8, bottom: 8 })
  }

  // 在 DailySummaryDetail.ets 中，修改 buildAnalysisTags 方法：

  @Builder
  buildAnalysisTags() {
    // 使用 Row 来水平排列标签
    Row() {
      // 效率分析标签
      Text('📈 效率分析')
        .fontSize(12)
        .fontColor('#007DFF')
        .backgroundColor('#E6F2FF')
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .borderRadius(12)
        .margin({ right: 8 })

      // 智能建议标签
      Text('💡 智能建议')
        .fontSize(12)
        .fontColor('#34C759')
        .backgroundColor('#E6F7EE')
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .borderRadius(12)
        .margin({ right: 8 })

      // 鼓励话语标签
      Text('✨ 鼓励话语')
        .fontSize(12)
        .fontColor('#FF9500')
        .backgroundColor('#FFF4E6')
        .padding({ left: 10, right: 10, top: 6, bottom: 6 })
        .borderRadius(12)
    }
    .width('100%')
    .margin({ top: 24 })
  }
}