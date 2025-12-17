// entry/src/main/ets/pages/profile.ets
import router from '@ohos.router';
import promptAction from '@ohos.promptAction';
import { PreferencesUtil } from '../utils/PreferencesUtil';
import { UserService, UserResponse, UpdateUserRequest } from '../utils/UserService';
import { PromptAction, UIContext } from '@ohos.arkui.UIContext';
import { ImageUploadService } from '../utils/ImageUploadService';
import { common } from '@kit.AbilityKit';

@Entry
@Component
struct Profile {
  @State userInfo: UserResponse | null = null;
  @State isLoading: boolean = true;
  @State isEditing: boolean = false;
  @State token: string = '';

  // 编辑状态下的表单数据
  @State editUsername: string = '';
  @State editTelephone: string = '';
  @State editEmail: string = '';

  // 表单验证状态
  @State usernameError: string = '';
  @State telephoneError: string = '';
  @State emailError: string = '';

  // 新增：格式化后的时间字符串
  @State createTimeFormatted: string = '';
  @State updateTimeFormatted: string = '';

  aboutToAppear() {
    this.loadUserInfo();
  }

  async loadUserInfo() {
    try {
      this.token = await PreferencesUtil.getToken();
      if (!this.token) {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: '请先登录', duration: 3000 });
        router.replaceUrl({ url: 'pages/login' });
        return;
      }

      // 从token中获取用户名
      const username = UserService.getUsernameFromToken(this.token);
      if (!username) {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: '用户信息异常', duration: 3000 });
        router.back();
        return;
      }

      const result = await UserService.getUserInfo(username, this.token);
      if (result.code === '200' && result.data) {
        this.userInfo = result.data;
        // 初始化编辑表单数据
        this.editUsername = this.userInfo.username || '';
        this.editTelephone = this.userInfo.telephone || '';
        this.editEmail = this.userInfo.email || '';

        // 格式化时间
        if (this.userInfo.createdTime) {
          this.createTimeFormatted = this.formatDate(this.userInfo.createdTime);
        }
        if (this.userInfo.updatedTime) {
          this.updateTimeFormatted = this.formatDate(this.userInfo.updatedTime);
        }
      } else {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: result.msg || '获取用户信息失败', duration: 3000 });
      }
    } catch (error) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      console.error('Load user info error:', JSON.stringify(error));
      promptAction.showToast({ message: '获取用户信息失败', duration: 3000 });
    } finally {
      this.isLoading = false;
    }
  }

  build() {
    Column() {
      // 头部导航栏
      this.buildHeader()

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
        // 内容区域
        Scroll() {
          Column() {
            // 用户头像区域
            this.buildAvatarSection()

            // 用户信息卡片
            this.buildInfoCard()

            // 编辑表单或操作按钮
            if (this.isEditing) {
              this.buildEditForm()
            } else {
              this.buildActionButtons()
            }
          }
          .width('100%')
          .padding({ bottom: 30 })
        }
        .scrollable(ScrollDirection.Vertical)
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }

  @Builder
  buildHeader() {
    Row() {
      // 使用文本代替图标
      Text('<')
        .fontSize(24)
        .fontColor('#007DFF')
        .onClick(() => {
          router.back();
        })

      Text('个人中心')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ left: 16 })

      Blank()

      if (!this.isEditing) {
        Text('编辑')
          .fontSize(16)
          .fontColor('#007DFF')
          .onClick(() => {
            this.isEditing = true;
          })
      } else {
        Text('取消')
          .fontSize(16)
          .fontColor('#666')
          .onClick(() => {
            this.cancelEdit();
          })
      }
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(Color.White)
  }

  @Builder
  buildAvatarSection() {
    Column() {
      if (this.userInfo?.avatarUrl) {
        Image(this.userInfo.avatarUrl)
          .width(120)
          .height(120)
          .borderRadius(60)
          .objectFit(ImageFit.Cover)
          .border({ width: 3, color: '#007DFF' })
      } else {
        // 默认头像
        Image($r('app.media.default_avatar'))
          .width(120)
          .height(120)
          .borderRadius(60)
          .objectFit(ImageFit.Cover)
          .border({ width: 3, color: '#007DFF' })
      }

      if (this.isEditing) {
        Button('更换头像')
          .width(120)
          .height(35)
          .fontSize(14)
          .backgroundColor('#007DFF')
          .fontColor(Color.White)
          .borderRadius(17)
          .margin({ top: 12 })
          .onClick(() => {
            this.handleChangeAvatar();
          })
      }
    }
    .width('100%')
    .padding({ top: 40, bottom: 20 })
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(Color.White)
  }

  @Builder
  buildInfoCard() {
    Column() {
      // 用户名
      this.buildInfoItem('用户名', this.userInfo?.username || '')

      // 手机号
      this.buildInfoItem('手机号', this.userInfo?.telephone || '未设置')

      // 邮箱
      this.buildInfoItem('邮箱', this.userInfo?.email || '未设置')

      // 注册时间 - 使用状态变量
      if (this.createTimeFormatted) {
        this.buildInfoItem('注册时间', this.createTimeFormatted)
      }

      // 最后更新 - 使用状态变量
      if (this.updateTimeFormatted) {
        this.buildInfoItem('最后更新', this.updateTimeFormatted)
      }
    }
    .width('100%')
    .margin({ top: 10 })
    .backgroundColor(Color.White)
  }

  @Builder
  buildInfoItem(label: string, value: string) {
    Column() {
      Row() {
        Text(label)
          .fontSize(16)
          .fontColor('#333')
          .layoutWeight(1)

        Text(value)
          .fontSize(16)
          .fontColor('#666')
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 16, bottom: 16 })

      // 使用Divider代替border
      Divider()
        .strokeWidth(1)
        .color('#F0F0F0')
        .margin({ left: 16, right: 16 })
    }
    .width('100%')
  }

  @Builder
  buildEditForm() {
    Column() {
      // 用户名编辑
      Column() {
        Text('用户名')
          .fontSize(16)
          .fontColor('#333')
          .width('90%')
          .textAlign(TextAlign.Start)
          .margin({ bottom: 8 })

        TextInput({ placeholder: '请输入用户名', text: this.editUsername })
          .width('90%')
          .height(50)
          .backgroundColor('#F8F9FA')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .enabled(false) // 用户名暂时不可编辑，因为后端不支持修改用户名
          .onChange((value: string) => {
            this.editUsername = value;
            this.validateUsername();
          })

        if (this.usernameError) {
          Text(this.usernameError)
            .fontSize(12)
            .fontColor('#FF0000')
            .width('90%')
            .textAlign(TextAlign.Start)
            .margin({ top: 4 })
        }

        // 提示信息：用户名暂时不可修改
        Text('用户名不可修改')
          .fontSize(12)
          .fontColor('#999')
          .width('90%')
          .textAlign(TextAlign.Start)
          .margin({ top: 4 })
      }
      .width('100%')
      .margin({ top: 20 })

      // 手机号编辑
      Column() {
        Text('手机号')
          .fontSize(16)
          .fontColor('#333')
          .width('90%')
          .textAlign(TextAlign.Start)
          .margin({ bottom: 8 })

        TextInput({ placeholder: '请输入手机号', text: this.editTelephone })
          .width('90%')
          .height(50)
          .backgroundColor('#F8F9FA')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.editTelephone = value;
            this.validateTelephone();
          })

        if (this.telephoneError) {
          Text(this.telephoneError)
            .fontSize(12)
            .fontColor('#FF0000')
            .width('90%')
            .textAlign(TextAlign.Start)
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .margin({ top: 16 })

      // 邮箱编辑
      Column() {
        Text('邮箱')
          .fontSize(16)
          .fontColor('#333')
          .width('90%')
          .textAlign(TextAlign.Start)
          .margin({ bottom: 8 })

        TextInput({ placeholder: '请输入邮箱', text: this.editEmail })
          .width('90%')
          .height(50)
          .backgroundColor('#F8F9FA')
          .borderRadius(8)
          .padding({ left: 12, right: 12 })
          .onChange((value: string) => {
            this.editEmail = value;
            this.validateEmail();
          })

        if (this.emailError) {
          Text(this.emailError)
            .fontSize(12)
            .fontColor('#FF0000')
            .width('90%')
            .textAlign(TextAlign.Start)
            .margin({ top: 4 })
        }
      }
      .width('100%')
      .margin({ top: 16 })

      // 保存按钮
      Button('保存修改')
        .width('90%')
        .height(45)
        .backgroundColor(this.canSave() ? '#007DFF' : '#CCCCCC')
        .fontColor(Color.White)
        .margin({ top: 40 })
        .enabled(this.canSave())
        .onClick(() => {
          this.handleSave();
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: 20 })
  }

  @Builder
  buildActionButtons() {
    Column() {
      Button('退出登录')
        .width('90%')
        .height(45)
        .backgroundColor('#FF3B30')
        .fontColor(Color.White)
        .margin({ top: 40 })
        .onClick(() => {
          this.handleLogout();
        })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ top: 20 })
  }

  // 表单验证方法
  private validateUsername(): void {
    if (!this.editUsername) {
      this.usernameError = '用户名不能为空';
    } else if (this.editUsername.length < 3) {
      this.usernameError = '用户名至少3个字符';
    } else if (this.editUsername.length > 50) {
      this.usernameError = '用户名不能超过50个字符';
    } else {
      this.usernameError = '';
    }
  }

  private validateTelephone(): void {
    if (this.editTelephone && !/^1[3-9]\d{9}$/.test(this.editTelephone)) {
      this.telephoneError = '请输入正确的手机号格式';
    } else {
      this.telephoneError = '';
    }
  }

  private validateEmail(): void {
    if (this.editEmail && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(this.editEmail)) {
      this.emailError = '请输入正确的邮箱格式';
    } else {
      this.emailError = '';
    }
  }

  // 检查是否可以保存
  private canSave(): boolean {
    return !this.telephoneError && !this.emailError;
  }

  // 取消编辑
  private cancelEdit() {
    // 恢复原始数据
    this.editUsername = this.userInfo?.username || '';
    this.editTelephone = this.userInfo?.telephone || '';
    this.editEmail = this.userInfo?.email || '';
    this.usernameError = '';
    this.telephoneError = '';
    this.emailError = '';
    this.isEditing = false;
  }

  // 保存修改
  // 在 profile.ets 的 handleSave 方法中修改

  private async handleSave() {
    if (!this.canSave()) {
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '请完善表单信息', duration: 3000 });
      return;
    }

    try {
      const updateData: UpdateUserRequest = {};

      // 只提交有变化的字段
      if (this.editTelephone !== this.userInfo?.telephone) {
        updateData.telephone = this.editTelephone || undefined;
      }
      if (this.editEmail !== this.userInfo?.email) {
        updateData.email = this.editEmail || undefined;
      }

      // 检查是否有实际修改
      if (Object.keys(updateData).length === 0) {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: '未检测到修改', duration: 3000 });
        this.isEditing = false;
        return;
      }

      console.info('准备更新用户信息，数据:', JSON.stringify(updateData));
      console.info('Token:', this.token?.substring(0, 20) + '...');

      const result = await UserService.updateUserInfo(updateData, this.token);

      console.info('更新结果:', JSON.stringify(result));

      if (result.code === '200') {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: '修改成功', duration: 2000 });

        // 关键修改：保存成功后，重新从服务器加载用户信息
        await this.reloadUserInfo();

        this.isEditing = false;
      } else {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({ message: result.msg || '修改失败', duration: 3000 });
      }
    } catch (error) {
      console.error('Update user info error:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '修改失败', duration: 3000 });
    }
  }

  // 新增：重新加载用户信息的方法
  private async reloadUserInfo() {
    try {
      // 设置加载状态
      this.isLoading = true;

      // 从token中获取用户名
      const username = UserService.getUsernameFromToken(this.token) ||
        await PreferencesUtil.getUsername();

      if (!username) {
        console.error('无法获取用户名');
        return;
      }

      // 重新从服务器获取用户信息
      const result = await UserService.getUserInfo(username, this.token);

      if (result.code === '200' && result.data) {
        // 更新本地用户信息
        this.userInfo = result.data;

        // 重新初始化表单数据
        this.editUsername = this.userInfo.username || '';
        this.editTelephone = this.userInfo.telephone || '';
        this.editEmail = this.userInfo.email || '';

        // 重新格式化时间
        if (this.userInfo.createdTime) {
          this.createTimeFormatted = this.formatDate(this.userInfo.createdTime);
        }
        if (this.userInfo.updatedTime) {
          this.updateTimeFormatted = this.formatDate(this.userInfo.updatedTime);
        }

        console.info('用户信息重新加载成功');
      } else {
        console.error('重新加载用户信息失败:', result.msg);
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({
          message: '用户信息刷新失败，请返回重试',
          duration: 3000
        });
      }
    } catch (error) {
      console.error('重新加载用户信息异常:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: '网络连接异常，信息可能未同步',
        duration: 3000
      });
    } finally {
      // 恢复加载状态
      this.isLoading = false;
    }
  }



  // 更换头像（待实现）
  // 在 profile.ets 中修改 handleChangeAvatar 方法
  private async handleChangeAvatar() {
    try {
      // 检查token
      if (!this.token) {
        const uiContext: UIContext = this.getUIContext();
        const promptAction: PromptAction = uiContext.getPromptAction();
        promptAction.showToast({
          message: '用户未登录，请重新登录',
          duration: 3000
        });
        router.replaceUrl({ url: 'pages/login' });
        return;
      }

      const context = getContext(this) as common.Context;
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();

      // 显示加载提示
      promptAction.showToast({
        message: '正在选择图片...',
        duration: 2000
      });

      // 使用新的ImageUploadService
      const ossUrl = await ImageUploadService.selectAndUploadAvatar(context, this.token);

      if (ossUrl) {
        // 上传成功，更新本地头像显示
        promptAction.showToast({
          message: '头像上传成功',
          duration: 2000
        });

        // 重新加载用户信息
        await this.loadUserInfo();
      } else {
        // 上传失败或用户取消
        promptAction.showToast({
          message: '头像上传失败或已取消',
          duration: 2000
        });
      }
    } catch (error) {
      console.error('更换头像失败:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({
        message: '更换头像失败，请检查权限',
        duration: 3000
      });
    }
  }

  // 退出登录
  private async handleLogout() {
    try {
      await PreferencesUtil.clearUserData();
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '已退出登录', duration: 2000 });
      router.replaceUrl({ url: 'pages/login' });
    } catch (error) {
      console.error('Logout error:', JSON.stringify(error));
      const uiContext: UIContext = this.getUIContext();
      const promptAction: PromptAction = uiContext.getPromptAction();
      promptAction.showToast({ message: '退出登录失败', duration: 3000 });
    }
  }

  // 格式化日期
  private formatDate(dateString: string): string {
    try {
      const date = new Date(dateString);
      return `${date.getFullYear()}-${(date.getMonth() + 1).toString().padStart(2, '0')}-${date.getDate().toString().padStart(2, '0')} ${date.getHours().toString().padStart(2, '0')}:${date.getMinutes().toString().padStart(2, '0')}`;
    } catch (error) {
      return dateString;
    }
  }
}