// entry/src/main/ets/pages/DailySummaryList.ets
import router from '@ohos.router';
import { AIService, DailySummaryResponse, DailySummaryListResponse, DailySummaryStatusResponse } from '../service/AIService';
import { PromptAction, UIContext } from '@ohos.arkui.UIContext';

@Entry
@Component
struct DailySummaryList {
  @State summaries: DailySummaryResponse[] = [];
  @State isLoading: boolean = true;
  @State isRefreshing: boolean = false;
  @State page: number = 1;
  @State total: number = 0;
  @State pageSize: number = 10;
  @State hasMore: boolean = true;
  @State statusInfo: DailySummaryStatusResponse | null = null;

  // 日期范围选择状态
  @State showDatePicker: boolean = false;
  @State startDate: string = '';
  @State endDate: string = '';
  @State selectedDate: Date = new Date();

  aboutToAppear() {
    this.loadData();
    this.loadStatus();
  }

  // 加载摘要状态
  async loadStatus() {
    try {
      this.statusInfo = await AIService.getDailySummaryStatus();
    } catch (error) {
      console.error('加载摘要状态失败:', JSON.stringify(error));
    }
  }

  // 加载数据
  async loadData(isLoadMore: boolean = false) {
    if (isLoadMore && !this.hasMore) return;

    if (!isLoadMore) {
      this.page = 1;
      this.isLoading = true;
    } else {
      this.isRefreshing = true;
    }

    try {
      const response = await AIService.getDailySummaryList(
        this.page,
        this.pageSize,
        this.startDate,
        this.endDate
      );

      if (isLoadMore) {
        this.summaries = [...this.summaries, ...response.list];
      } else {
        this.summaries = response.list;
      }

      this.total = response.total;
      this.page = response.page + 1; // 下一页
      this.hasMore = response.list.length === this.pageSize;

    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('加载摘要列表失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '加载失败，请检查网络',
        duration: 3000
      });
    } finally {
      this.isLoading = false;
      this.isRefreshing = false;
    }
  }

  // 生成今日摘要
  async generateTodaySummary() {
    try {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: '正在生成今日摘要...',
        duration: 2000
      });

      await AIService.generateDailySummary(AIService.getTodayDate(), true);

      promptAction.showToast({
        message: '摘要生成成功！',
        duration: 2000
      });

      // 重新加载数据
      this.loadData();
      this.loadStatus();

    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('生成摘要失败:', JSON.stringify(error));
      promptAction.showToast({
        message: '生成摘要失败',
        duration: 3000
      });
    }
  }

  // 格式化日期显示
  private formatDate(dateString: string): string {
    return AIService.formatDateForDisplay(dateString);
  }

  // 格式化时间显示
  private formatTime(timeString: string): string {
    try {
      const date = new Date(timeString);
      return `${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
    } catch (e) {
      return timeString;
    }
  }

  // 获取摘要预览（前100个字符）
  private getSummaryPreview(content: string): string {
    if (content.length <= 100) return content;
    return content.substring(0, 100) + '...';
  }

  // 显示日期选择器
  private showDateRangePicker() {
    // 实现日期范围选择器
    this.showDatePicker = true;
  }

  // 清除日期筛选
  private clearDateFilter() {
    this.startDate = '';
    this.endDate = '';
    this.loadData();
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

        Column() {
          Text('每日摘要')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor('#1A1A1A')

          if (this.statusInfo && this.statusInfo.has_new_summary) {
            Text(`${this.statusInfo.unread_count}条新摘要`)
              .fontSize(12)
              .fontColor('#FF3B30')
              .margin({ top: 2 })
          }
        }

        Blank()

        // 生成今日摘要按钮
        Text('生成今日')
          .fontSize(14)
          .fontColor('#007DFF')
          .onClick(() => {
            this.generateTodaySummary();
          })
      }
      .width('100%')
      .height(60)
      .padding({ left: 16, right: 16 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(Color.White)

      // 筛选工具栏
      Row() {
        // 日期范围筛选
        Button('📅 日期筛选')
          .height(36)
          .fontSize(14)
          .backgroundColor(this.startDate || this.endDate ? '#E6F2FF' : '#F5F7FA')
          .fontColor(this.startDate || this.endDate ? '#007DFF' : '#666')
          .borderRadius(18)
          .onClick(() => {
            this.showDateRangePicker();
          })

        if (this.startDate || this.endDate) {
          Text('×')
            .fontSize(16)
            .fontColor('#FF3B30')
            .margin({ left: 8 })
            .onClick(() => {
              this.clearDateFilter();
            })
        }

        Blank()

        // 统计信息
        Text(`${this.total}条摘要`)
          .fontSize(12)
          .fontColor('#999')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(Color.White)

      // 内容区域
      if (this.isLoading && this.page === 1) {
        Column() {
          LoadingProgress()
            .color('#007DFF')
            .width(40)
            .height(40)
          Text('加载摘要中...')
            .fontSize(14)
            .fontColor('#999')
            .margin({ top: 12 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else if (this.summaries.length === 0) {
        Column() {
          Image($r('app.media.ic_empty_summary'))
            .width(120)
            .height(120)
            .margin({ bottom: 20 })
            .opacity(0.5)

          Text('暂无每日摘要')
            .fontSize(16)
            .fontColor('#999')
            .margin({ bottom: 8 })

          Text('让AI为你分析每日任务完成情况')
            .fontSize(14)
            .fontColor('#BBB')
            .margin({ bottom: 24 })

          Button('生成今日摘要')
            .width(140)
            .height(40)
            .backgroundColor('#007DFF')
            .fontColor(Color.White)
            .borderRadius(20)
            .onClick(() => {
              this.generateTodaySummary();
            })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        List({ space: 12 }) {
          Repeat<DailySummaryResponse>(this.summaries)
            .each((item: RepeatItem<DailySummaryResponse>) => {
              ListItem() {
                this.buildSummaryCard(item)
              }
            })
            .key((summary: DailySummaryResponse) => summary.summary_id.toString())
            .virtualScroll()

          // 加载更多
          if (this.hasMore) {
            ListItem() {
              Row() {
                if (this.isRefreshing) {
                  LoadingProgress()
                    .color('#007DFF')
                    .width(20)
                    .height(20)
                  Text('加载更多...')
                    .fontSize(14)
                    .fontColor('#666')
                    .margin({ left: 8 })
                } else {
                  Text('上拉加载更多')
                    .fontSize(14)
                    .fontColor('#999')
                }
              }
              .width('100%')
              .height(60)
              .justifyContent(FlexAlign.Center)
              .onClick(() => {
                if (!this.isRefreshing) {
                  this.loadData(true);
                }
              })
            }
          }
        }
        .width('100%')
        .height('100%')
        .padding({ left: 16, right: 16, bottom: 16 })
        .onScrollIndex((start: number, end: number) => {
          // 滚动到底部自动加载
          if (end >= this.summaries.length - 2 && this.hasMore && !this.isRefreshing) {
            this.loadData(true);
          }
        })
      }

      // 底部操作栏
      Row() {
        Button('AI创建任务')
          .layoutWeight(1)
          .height(45)
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .borderRadius(22)
          .onClick(() => {
            router.pushUrl({ url: 'pages/AITaskInput' });
          })
          .margin({ right: 8 })

        Button('返回任务')
          .layoutWeight(1)
          .height(45)
          .backgroundColor('#F5F7FA')
          .fontColor('#666')
          .borderRadius(22)
          .onClick(() => {
            router.pushUrl({ url: 'pages/taskList' });
          })
          .margin({ left: 8 })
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
  buildSummaryCard(entry: RepeatItem<DailySummaryResponse>) {
    Column() {
      // 日期标题
      Row() {
        Text(this.formatDate(entry.item.summary_date))
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333')

        Blank()

        Text(this.formatTime(entry.item.generated_time))
          .fontSize(12)
          .fontColor('#999')
      }
      .width('100%')
      .margin({ bottom: 12 })

      // 摘要内容
      Text(entry.item.summary_content)
        .fontSize(14)
        .fontColor('#666')
        .lineHeight(22)
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .margin({ bottom: 16 })

      // 操作按钮
      Row() {
        Button('查看详情')
          .height(32)
          .fontSize(12)
          .backgroundColor('#F5F7FA')
          .fontColor('#666')
          .borderRadius(16)
          .onClick(() => {
            router.pushUrl({
              url: 'pages/DailySummaryDetail',
              params: {
                summaryId: entry.item.summary_id,
                summaryDate: entry.item.summary_date,
                summaryContent: entry.item.summary_content
              }
            });
          })

        Blank()

        // 分享按钮（待实现）
        Text('分享')
          .fontSize(12)
          .fontColor('#007DFF')
          .onClick(() => {
            // 分享功能
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(20)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .shadow({ radius: 6, color: '#0D000000', offsetY: 2 })
  }
}