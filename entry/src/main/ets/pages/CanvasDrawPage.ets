import { router } from '@kit.ArkUI';

/** 保存每一笔的路径点 */
interface PathPoint {
  x: number;
  y: number;
}

/** 一条完整的笔画 */
interface StrokePath {
  points: PathPoint[];
  color: string;
  lineWidth: number;
}

@Entry
@Component
struct CanvasDrawPage {
  // Canvas 上下文
  private context: CanvasRenderingContext2D = new CanvasRenderingContext2D(new RenderingContextSettings(true));
  // 画布尺寸
  @State canvasWidth: number = 0;
  @State canvasHeight: number = 0;
  // 笔画颜色与粗细
  @State strokeColor: string = '#1A1A2E';
  @State lineWidth: number = 3;
  // 是否正在绘制
  @State isDrawing: boolean = false;
  // 已完成的笔画
  private strokes: StrokePath[] = [];
  // 当前正在绘制的笔画
  private currentStroke: StrokePath | null = null;
  // 是否已绘制花瓣
  @State petalDrawn: boolean = false;
  // 当前模式: 'draw' 自由绘制, 'petal' 绘制花瓣
  @State mode: string = 'petal';
  // 可选颜色列表
  private colors: string[] = [
    '#1A1A2E', '#E74C3C', '#3498DB', '#2ECC71',
    '#F39C12', '#9B59B6', '#1ABC9C', '#E91E63'
  ];
  // 可选线宽列表
  private lineWidths: number[] = [1, 2, 3, 5, 8];
  // 花瓣相关参数
  @State petalCount: number = 6;
  @State animProgress: number = 0;
  private animTimerId: number = -1;

  aboutToDisappear() {
    if (this.animTimerId !== -1) {
      clearInterval(this.animTimerId);
    }
  }

  /** 绘制花瓣图案 */
  private drawPetals() {
    const ctx = this.context;
    const cx = this.canvasWidth / 2;
    const cy = this.canvasHeight / 2.5;
    const petalLength = Math.min(this.canvasWidth, this.canvasHeight) * 0.22;
    const petalWidth = petalLength * 0.4;

    // 花瓣颜色
    const petalColors: string[] = [
      '#FF6B6B', '#FF8E8E', '#FFB4B4',
      '#FF5252', '#FF7979', '#FFA0A0',
      '#FF4081', '#FF80AB', '#FFB2D1'
    ];

    // 绘制每片花瓣
    for (let i = 0; i < this.petalCount; i++) {
      const angle = (i * 2 * Math.PI) / this.petalCount;
      const color = petalColors[i % petalColors.length];

      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(angle);

      // 使用贝塞尔曲线绘制花瓣形状
      let path = new Path2D();
      path.moveTo(0, 0);
      path.bezierCurveTo(
        petalWidth, -petalLength * 0.3,
        petalWidth, -petalLength * 0.7,
        0, -petalLength
      );
      path.bezierCurveTo(
        -petalWidth, -petalLength * 0.7,
        -petalWidth, -petalLength * 0.3,
        0, 0
      );

      // 填充花瓣（渐变效果）
      let gradient = ctx.createLinearGradient(0, 0, 0, -petalLength);
      gradient.addColorStop(0, color);
      gradient.addColorStop(0.6, this.adjustAlpha(color, 0.8));
      gradient.addColorStop(1, this.adjustAlpha(color, 0.4));
      ctx.fillStyle = gradient;
      ctx.fill(path);

      // 花瓣描边
      ctx.strokeStyle = this.adjustAlpha(color, 0.6);
      ctx.lineWidth = 1.5;
      ctx.stroke(path);

      // 花瓣中线（叶脉效果）
      ctx.beginPath();
      ctx.moveTo(0, -petalLength * 0.1);
      ctx.lineTo(0, -petalLength * 0.85);
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.35)';
      ctx.lineWidth = 1;
      ctx.stroke();

      ctx.restore();
    }

    // 绘制花心
    let centerGradient = ctx.createRadialGradient(cx, cy, 0, cx, cy, petalLength * 0.22);
    centerGradient.addColorStop(0, '#FFD700');
    centerGradient.addColorStop(0.5, '#FFA500');
    centerGradient.addColorStop(1, '#FF8C00');
    ctx.fillStyle = centerGradient;
    ctx.beginPath();
    ctx.arc(cx, cy, petalLength * 0.18, 0, Math.PI * 2);
    ctx.fill();

    // 花心描边
    ctx.strokeStyle = 'rgba(200, 120, 0, 0.5)';
    ctx.lineWidth = 1.5;
    ctx.stroke();

    // 花心点缀
    for (let i = 0; i < 8; i++) {
      const dotAngle = (i * 2 * Math.PI) / 8;
      const dotRadius = petalLength * 0.1;
      const dotX = cx + Math.cos(dotAngle) * dotRadius;
      const dotY = cy + Math.sin(dotAngle) * dotRadius;
      ctx.fillStyle = 'rgba(255, 255, 255, 0.6)';
      ctx.beginPath();
      ctx.arc(dotX, dotY, 2, 0, Math.PI * 2);
      ctx.fill();
    }

    // 绘制茎
    ctx.beginPath();
    ctx.moveTo(cx, cy + petalLength * 0.18);
    ctx.bezierCurveTo(
      cx - 15, cy + petalLength * 0.8,
      cx + 20, cy + petalLength * 1.2,
      cx - 5, cy + petalLength * 1.8
    );
    ctx.strokeStyle = '#2D8B46';
    ctx.lineWidth = 3;
    ctx.lineCap = 'round';
    ctx.stroke();

    // 绘制叶子
    this.drawLeaf(ctx, cx - 8, cy + petalLength * 0.9, -0.6, petalLength * 0.3);
    this.drawLeaf(ctx, cx + 12, cy + petalLength * 1.1, 0.5, petalLength * 0.25);
  }

  /** 绘制叶子 */
  private drawLeaf(ctx: CanvasRenderingContext2D, x: number, y: number, angle: number, size: number) {
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(angle);

    let leafPath = new Path2D();
    leafPath.moveTo(0, 0);
    leafPath.bezierCurveTo(
      size * 0.4, -size * 0.2,
      size * 0.8, -size * 0.1,
      size, 0
    );
    leafPath.bezierCurveTo(
      size * 0.8, size * 0.1,
      size * 0.4, size * 0.2,
      0, 0
    );

    let leafGradient = ctx.createLinearGradient(0, 0, size, 0);
    leafGradient.addColorStop(0, '#228B22');
    leafGradient.addColorStop(1, '#32CD32');
    ctx.fillStyle = leafGradient;
    ctx.fill(leafPath);

    // 叶脉
    ctx.beginPath();
    ctx.moveTo(0, 0);
    ctx.lineTo(size * 0.9, 0);
    ctx.strokeStyle = 'rgba(0, 100, 0, 0.4)';
    ctx.lineWidth = 0.8;
    ctx.stroke();

    ctx.restore();
  }

  /** 调整颜色透明度 */
  private adjustAlpha(color: string, alpha: number): string {
    // 简单的 hex 转 rgba
    if (color.startsWith('#') && color.length === 7) {
      const r = parseInt(color.slice(1, 3), 16);
      const g = parseInt(color.slice(3, 5), 16);
      const b = parseInt(color.slice(5, 7), 16);
      return `rgba(${r}, ${g}, ${b}, ${alpha})`;
    }
    return color;
  }

  /** 重绘所有内容 */
  private redrawAll() {
    const ctx = this.context;

    // 清除画布
    ctx.clearRect(0, 0, this.canvasWidth, this.canvasHeight);

    // 绘制背景网格
    this.drawGrid();

    // 如果已绘制花瓣则先绘制
    if (this.petalDrawn) {
      this.drawPetals();
    }

    // 重绘所有笔画
    for (const stroke of this.strokes) {
      this.drawStroke(stroke);
    }

    // 绘制当前笔画
    if (this.currentStroke !== null) {
      this.drawStroke(this.currentStroke);
    }
  }

  /** 绘制背景网格 */
  private drawGrid() {
    const ctx = this.context;
    const step = 30;
    ctx.strokeStyle = 'rgba(200, 200, 220, 0.3)';
    ctx.lineWidth = 0.5;

    for (let x = 0; x <= this.canvasWidth; x += step) {
      ctx.beginPath();
      ctx.moveTo(x, 0);
      ctx.lineTo(x, this.canvasHeight);
      ctx.stroke();
    }

    for (let y = 0; y <= this.canvasHeight; y += step) {
      ctx.beginPath();
      ctx.moveTo(0, y);
      ctx.lineTo(this.canvasWidth, y);
      ctx.stroke();
    }
  }

  /** 绘制一条笔画 */
  private drawStroke(stroke: StrokePath) {
    if (stroke.points.length < 2) {
      return;
    }
    const ctx = this.context;
    ctx.beginPath();
    ctx.moveTo(stroke.points[0].x, stroke.points[0].y);

    // 使用二次贝塞尔曲线平滑
    for (let i = 1; i < stroke.points.length - 1; i++) {
      const midX = (stroke.points[i].x + stroke.points[i + 1].x) / 2;
      const midY = (stroke.points[i].y + stroke.points[i + 1].y) / 2;
      ctx.quadraticCurveTo(stroke.points[i].x, stroke.points[i].y, midX, midY);
    }

    // 最后一个点
    const last = stroke.points[stroke.points.length - 1];
    ctx.lineTo(last.x, last.y);

    ctx.strokeStyle = stroke.color;
    ctx.lineWidth = stroke.lineWidth;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.stroke();
  }

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Text('←')
          .fontSize(24)
          .fontColor('#FFFFFF')
          .onClick(() => {
            router.back();
          })
          .padding({ left: 4, right: 16 })

        Text('Canvas 画布绘制')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)

        Text('🗑️')
          .fontSize(22)
          .onClick(() => {
            this.strokes = [];
            this.currentStroke = null;
            this.petalDrawn = false;
            this.redrawAll();
          })
          .padding({ left: 16, right: 4 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 50, bottom: 12 })
      .linearGradient({
        direction: GradientDirection.Right,
        colors: [['#6366F1', 0.0], ['#8B5CF6', 1.0]]
      })

      // 画布区域
      Canvas(this.context)
        .width('100%')
        .layoutWeight(1)
        .backgroundColor('#FAFBFE')
        .onReady(() => {
          // 画布准备好后获取尺寸并绘制
          this.canvasWidth = this.context.width;
          this.canvasHeight = this.context.height;
          this.drawGrid();
        })
        .onTouch((event: TouchEvent) => {
          if (this.mode !== 'draw') {
            return;
          }
          const touch = event.touches[0];
          if (event.type === TouchType.Down) {
            this.isDrawing = true;
            this.currentStroke = {
              points: [{ x: touch.x, y: touch.y }],
              color: this.strokeColor,
              lineWidth: this.lineWidth
            };
          } else if (event.type === TouchType.Move && this.isDrawing && this.currentStroke !== null) {
            this.currentStroke.points.push({ x: touch.x, y: touch.y });
            this.redrawAll();
          } else if (event.type === TouchType.Up) {
            if (this.currentStroke !== null && this.currentStroke.points.length > 1) {
              this.strokes.push(this.currentStroke);
            }
            this.currentStroke = null;
            this.isDrawing = false;
            this.redrawAll();
          }
        })

      // 底部工具栏
      Column({ space: 8 }) {
        // 模式切换
        Row({ space: 12 }) {
          Button(this.mode === 'petal' ? '🌸 花瓣模式' : '🌸', { type: ButtonType.Normal })
            .backgroundColor(this.mode === 'petal' ? '#6366F1' : '#E8E8F0')
            .fontColor(this.mode === 'petal' ? '#FFFFFF' : '#666680')
            .fontSize(14)
            .borderRadius(20)
            .height(36)
            .onClick(() => {
              this.mode = 'petal';
            })

          Button(this.mode === 'draw' ? '✏️ 画笔模式' : '✏️', { type: ButtonType.Normal })
            .backgroundColor(this.mode === 'draw' ? '#6366F1' : '#E8E8F0')
            .fontColor(this.mode === 'draw' ? '#FFFFFF' : '#666680')
            .fontSize(14)
            .borderRadius(20)
            .height(36)
            .onClick(() => {
              this.mode = 'draw';
            })

          Blank()

          // 花瓣数量调节（花瓣模式下显示）
          if (this.mode === 'petal') {
            Row({ space: 6 }) {
              Text('−')
                .fontSize(20)
                .fontColor('#6366F1')
                .width(28)
                .height(28)
                .textAlign(TextAlign.Center)
                .borderRadius(14)
                .backgroundColor('#EEF2FF')
                .onClick(() => {
                  if (this.petalCount > 3) {
                    this.petalCount--;
                  }
                })

              Text(`${this.petalCount} 瓣`)
                .fontSize(14)
                .fontColor('#4B5563')

              Text('+')
                .fontSize(20)
                .fontColor('#6366F1')
                .width(28)
                .height(28)
                .textAlign(TextAlign.Center)
                .borderRadius(14)
                .backgroundColor('#EEF2FF')
                .onClick(() => {
                  if (this.petalCount < 12) {
                    this.petalCount++;
                  }
                })
            }
          }
        }
        .width('100%')

        // 画笔模式工具
        if (this.mode === 'draw') {
          // 颜色选择
          Row({ space: 8 }) {
            Text('颜色')
              .fontSize(13)
              .fontColor('#9CA3AF')
              .margin({ right: 4 })

            ForEach(this.colors, (color: string) => {
              Column()
                .width(this.strokeColor === color ? 28 : 24)
                .height(this.strokeColor === color ? 28 : 24)
                .borderRadius(this.strokeColor === color ? 14 : 12)
                .backgroundColor(color)
                .border({
                  width: this.strokeColor === color ? 3 : 0,
                  color: '#FFFFFF'
                })
                .shadow(this.strokeColor === color ? {
                  radius: 6,
                  color: color,
                  offsetX: 0,
                  offsetY: 2
                } : undefined)
                .onClick(() => {
                  this.strokeColor = color;
                })
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)

          // 线宽选择
          Row({ space: 10 }) {
            Text('粗细')
              .fontSize(13)
              .fontColor('#9CA3AF')
              .margin({ right: 4 })

            ForEach(this.lineWidths, (w: number) => {
              Column() {
                Column()
                  .width(w * 3 + 8)
                  .height(w * 3 + 8)
                  .borderRadius((w * 3 + 8) / 2)
                  .backgroundColor(this.lineWidth === w ? this.strokeColor : '#D1D5DB')
              }
              .width(32)
              .height(32)
              .borderRadius(16)
              .backgroundColor(this.lineWidth === w ? '#F3F4F6' : 'transparent')
              .justifyContent(FlexAlign.Center)
              .onClick(() => {
                this.lineWidth = w;
              })
            })

            Blank()

            // 撤销按钮
            Button('↩ 撤销', { type: ButtonType.Normal })
              .backgroundColor('#F3F4F6')
              .fontColor('#6B7280')
              .fontSize(13)
              .borderRadius(16)
              .height(32)
              .onClick(() => {
                if (this.strokes.length > 0) {
                  this.strokes.pop();
                  this.redrawAll();
                }
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
        }

        // 花瓣模式按钮
        if (this.mode === 'petal') {
          Button('🌺 绘制花瓣', { type: ButtonType.Normal })
            .width('100%')
            .height(44)
            .fontSize(16)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .borderRadius(22)
            .linearGradient({
              direction: GradientDirection.Right,
              colors: [['#F093FB', 0.0], ['#F5576C', 1.0]]
            })
            .onClick(() => {
              this.petalDrawn = true;
              this.redrawAll();
            })
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 30 })
      .backgroundColor('#FFFFFF')
      .shadow({
        radius: 10,
        color: 'rgba(0, 0, 0, 0.08)',
        offsetX: 0,
        offsetY: -4
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F7FA')
  }
}
