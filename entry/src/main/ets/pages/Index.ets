import { router } from '@kit.ArkUI';

@Entry
@Component
struct Index {
  build() {
    Column() {
      // 顶部标题区域
      Column() {
        Text('🎨 自定义绘制演示')
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .margin({ top: 60, bottom: 8 })

        Text('选择绘制方式，体验花瓣绘制与自由书写')
          .fontSize(14)
          .fontColor('rgba(255, 255, 255, 0.75)')
          .margin({ bottom: 40 })
      }
      .width('100%')
      .alignItems(HorizontalAlign.Center)

      // 卡片区域
      Column({ space: 20 }) {
        // Canvas 方式卡片
        Column() {
          Row() {
            Text('🖌')
              .fontSize(36)
              .margin({ right: 16 })

            Column() {
              Text('Canvas 画布绘制')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1A1A2E')

              Text('使用 CanvasRenderingContext2D')
                .fontSize(13)
                .fontColor('#6C6C80')
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text('→')
              .fontSize(24)
              .fontColor('#6366F1')
          }
          .width('100%')
          .padding(20)

          Divider()
            .color('#F0F0F5')
            .margin({ left: 20, right: 20 })

          Text('通过 Canvas 组件和 Path2D，使用贝塞尔曲线绘制花瓣图案，支持手指触摸自由画线写字。')
            .fontSize(13)
            .fontColor('#8888A0')
            .lineHeight(20)
            .padding({ left: 20, right: 20, top: 12, bottom: 16 })
        }
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(16)
        .shadow({
          radius: 20,
          color: 'rgba(99, 102, 241, 0.12)',
          offsetX: 0,
          offsetY: 8
        })
        .onClick(() => {
          router.pushUrl({ url: 'pages/CanvasDrawPage' });
        })

        // Drawing API 方式卡片
        Column() {
          Row() {
            Text('✏️')
              .fontSize(36)
              .margin({ right: 16 })

            Column() {
              Text('Drawing API 绘制')
                .fontSize(20)
                .fontWeight(FontWeight.Bold)
                .fontColor('#1A1A2E')

              Text('使用 RenderNode + drawing 模块')
                .fontSize(13)
                .fontColor('#6C6C80')
                .margin({ top: 4 })
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Text('→')
              .fontSize(24)
              .fontColor('#EC4899')
          }
          .width('100%')
          .padding(20)

          Divider()
            .color('#F0F0F5')
            .margin({ left: 20, right: 20 })

          Text('基于 NDK 方式的 ArkTS 封装，使用 NodeController、RenderNode 和 drawing 模块绘制花瓣图案，支持自由书写。')
            .fontSize(13)
            .fontColor('#8888A0')
            .lineHeight(20)
            .padding({ left: 20, right: 20, top: 12, bottom: 16 })
        }
        .width('100%')
        .backgroundColor('#FFFFFF')
        .borderRadius(16)
        .shadow({
          radius: 20,
          color: 'rgba(236, 72, 153, 0.12)',
          offsetX: 0,
          offsetY: 8
        })
        .onClick(() => {
          router.pushUrl({ url: 'pages/DrawingApiPage' });
        })
      }
      .padding({ left: 20, right: 20 })
      .layoutWeight(1)

      // 底部说明
      Text('HarmonyOS ArkTS 自定义绘制示例')
        .fontSize(12)
        .fontColor('rgba(255, 255, 255, 0.5)')
        .margin({ bottom: 30 })
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.RightBottom,
      colors: [['#667eea', 0.0], ['#764ba2', 0.5], ['#f093fb', 1.0]]
    })
  }
}