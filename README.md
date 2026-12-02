# LiquidGlassLite (iOS 17.3.1 Rootless / arm64e)

专为 **iPhone 15 Pro Max (A17 Pro / arm64e)** + **iOS 17.3.1 无根越狱 (Dopamine 3.0 / ElleKit)** 设计的轻量化、省电版液态玻璃（Liquid Glass）视觉插件源码。

## 省电原理
1. **零额外模糊 Pass**：直接复用系统原生的 `MTMaterialView` 与 `SBDockView` 材质层，不叠加第二层 `UIVisualEffectView` 或实时 Metal Shader。
2. **静态 GPU 高光描边**：使用 `CAGradientLayer` + `CAShapeLayer` 矢量遮罩绘制 45° 对角线液态玻璃高光边缘，无 `CADisplayLink`、无陀螺仪轮询，静止时 **0% 额外 CPU/GPU 占用**。
3. **仅注入 SpringBoard**：`LiquidGlassLite.plist` 仅针对 `com.apple.springboard`，不注入第三方 App。
4. **低电量自动降级**：监听 `NSProcessInfoPowerStateDidChangeNotification` 与「降低透明度」辅助功能，开启低电量模式后自动隐藏高光合成层。

## 编译生成 `.deb` 安装包

### 方式一：GitHub Actions 云端自动编译（无需本地 Mac）
1. 在 GitHub 新建一个仓库，把本文件夹所有文件（含 `.github/workflows/build.yml`）上传进去。
2. 打开仓库的 **Actions** 页面，点击 **Build Rootless Deb** -> **Run workflow**。
3. 编译完成后在 Artifact 中下载 `LiquidGlassLite-rootless-deb`，解压得到 `.deb` 文件，传到手机用 **Sileo** 或 **Zebra** 安装并注销（Respring）即可。

### 方式二：Mac / Linux 本地 Theos 编译
```bash
export THEOS=~/theos
make clean package FINALPACKAGE=1
```
生成的无根安装包位于 `packages/` 目录下。
