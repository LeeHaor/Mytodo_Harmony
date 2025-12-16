// entry/src/main/ets/pages/welcome.ets
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { UserService, UserResponse } from '../utils/UserService';
import { PromptAction } from '@kit.ArkUI';

@Entry
@Component
struct Welcome {
  @State username: string = '';
  @State userInfo: UserResponse | null = null;
  @State isLoading: boolean = true;
  @State token: string = '';

  aboutToAppear() {
    this.loadUserInfo();
  }

  async loadUserInfo() {
    try {
      // 从本地存储获取token和用户名
      this.token = await PreferencesUtil.getToken();
      this.username = await PreferencesUtil.getUsername();

      if (!this.token) {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: '未登录，请重新登录', duration: 3000 });
        router.replaceUrl({ url: 'pages/login' });
        return;
      }

      // 调用API获取详细的用户信息
      const result = await UserService.getUserInfo(this.username, this.token);

      if (result.code === '200' && result.data) {
        this.userInfo = result.data;
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({
          message: `欢迎回来，${this.userInfo.username}!`,
          duration: 2000,
          bottom: 50
        });
      } else {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: result.msg || '获取用户信息失败', duration: 3000 });
        // 使用本地存储的用户名作为备选
        this.userInfo = {
          userId: 0,
          username: this.username,
          avatarUrl: '',
          telephone: '',
          email: '',
          createdTime: '',
          updatedTime: ''
        };
      }
    } catch (error) {
      console.error('Load user info error:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '获取用户信息失败', duration: 3000 });
      // 使用本地存储的用户名作为备选
      this.userInfo = {
        userId: 0,
        username: this.username,
        avatarUrl: '',
        telephone: '',
        email: '',
        createdTime: '',
        updatedTime: ''
      };
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      if (this.isLoading) {
        // 加载状态
        Column() {
          LoadingProgress()
            .color('#007DFF')
            .width(50)
            .height(50)
          Text('加载中...')
            .fontSize(16)
            .fontColor('#666')
            .margin({ top: 20 })
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
      } else {
        // 正常显示内容
        Column() {
          // 用户头像
          if (this.userInfo?.avatarUrl) {
            Image(this.userInfo.avatarUrl)
              .width(100)
              .height(100)
              .borderRadius(50)
              .objectFit(ImageFit.Cover)
              .border({ width: 2, color: '#007DFF' })
              .margin({ bottom: 20 })
          } else {
            // 默认头像
            Image($r('app.media.default_avatar'))
              .width(100)
              .height(100)
              .borderRadius(50)
              .objectFit(ImageFit.Cover)
              .border({ width: 2, color: '#F5F5F5' })
              .margin({ bottom: 20 })
          }

          // 头部
          Text('欢迎使用 MyTodo')
            .fontSize(28)
            .fontWeight(FontWeight.Bold)
            .margin({ bottom: 30 })

          // 用户信息卡片
          Column() {
            // Text('登录成功！')
            //   .fontSize(20)
            //   .fontWeight(FontWeight.Bold)
            //   .fontColor('#007DFF')
            //   .margin({ bottom: 20 })

            Text(`${this.userInfo?.username || '用户'}`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor('#007DFF')
              .margin({ bottom: 10 })
          }
          .width('90%')
          .padding(20)
          .backgroundColor('#F8F9FA')
          .borderRadius(12)

          // 功能按钮区域
          Column() {
            Button('查看任务列表')
              .width('100%')
              .height(45)
              .backgroundColor('#007DFF')
              .fontColor(Color.White)
              .margin({ bottom: 15 })
              .onClick(() => {
                const uiContext: UIContext = this.getUIContext();
                const promptAction: PromptAction = uiContext.getPromptAction();
                //promptAction.showToast({ message: '跳转到任务列表（待开发）', duration: 2000 });
                router.pushUrl({
                  url: 'pages/taskList'
                });
              })

            Button('AI智能创建')
              .width('100%')
              .height(45)
              .backgroundColor('#9C27B0')
              .fontColor(Color.White)
              .margin({ bottom: 15 })
              .onClick(() => {
                router.pushUrl({ url: 'pages/AITaskInput' });
              })

            Button('每日摘要')
              .width('100%')
              .height(45)
              .backgroundColor('#FF9800')
              .fontColor(Color.White)
              .margin({ bottom: 15 })
              .onClick(() => {
                router.pushUrl({ url: 'pages/DailySummaryList' });
              })

            Button('个人中心')
              .width('100%')
              .height(45)
              .backgroundColor('#34C759')
              .fontColor(Color.White)
              .margin({ bottom: 15 })
              .onClick(() => {
                // 跳转到个人中心页面
                router.pushUrl({
                  url: 'pages/profile'
                });
              })

            Button('退出登录')
              .width('100%')
              .height(45)
              .backgroundColor('#FF3B30')
              .fontColor(Color.White)
              .onClick(() => {
                this.handleLogout();
              })
          }
          .width('90%')
          .margin({ top: 50 })

          // 底部信息
          Text('MyTodo v1.0.0')
            .fontSize(12)
            .fontColor('#999')
            .margin({ top: 80 })
        }
        .width('100%')
        .height('100%')
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(Color.White)
      }
    }
    .width('100%')
    .height('100%')
  }

  private async handleLogout() {
    try {
      await PreferencesUtil.clearUserData();
      const uiContext: UIContext = this.getUIContext();
      // 2. 通过UIContext拿到PromptAction对象
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '已退出登录', duration: 1000 });
      // 跳转回登录页面
      setTimeout(() => {
        router.replaceUrl({ url: 'pages/login' });
      }, 1000);
    } catch (error) {
      console.error('Logout error:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '退出登录失败', duration: 3000 });
    }
  }
}