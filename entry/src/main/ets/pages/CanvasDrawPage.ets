import { router } from '@kit.ArkUI';
import { PointPredictor } from '@kit.Penkit';

/** 保存每一笔的路径点 */
interface PathPoint {
  x: number;
  y: number;
}

/** 一条完整的笔画 */
interface StrokePath {
  points: PathPoint[];
  predictedPoints: PathPoint[]; // 报点预测点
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
  // 当前正在绘制的笔画（仅用于撤销时回放）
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
  // 花瓣数量
  @State petalCount: number = 6;
  // ★ 报点预测器
  private pointPredictor: PointPredictor = new PointPredictor();
  // 是否有活跃的预测线段
  private hasPrediction: boolean = false;
  // ★ 报点预测开关
  @State predictionEnabled: boolean = true;
  // ★ 调试点显示开关
  @State showDebugPoints: boolean = false;
  // ★ 调试点颜色
  @State actualPointColor: string = '#2ECC71';    // 原始点默认绿色
  @State predictedPointColor: string = '#E74C3C'; // 预测点默认红色
  // 调试点大小
  private debugDotRadius: number = 3;
  // ★ 调试点过滤模式: 'all' | 'actual' | 'predicted'
  @State debugPointMode: string = 'all';
  // ★ 笔画平滑开关
  @State smoothEnabled: boolean = true;
  // ★ 帧率统计
  private touchTimestamps: number[] = [];
  @State strokeFpsInfo: string = '';
  // ★ 渲染模式：'actual' 用原始点重绘，'predicted' 用预测点重绘
  @State renderMode: string = 'actual';

  /** 绘制花瓣图案 */
  private drawPetals() {
    const ctx = this.context;
    const cx = this.canvasWidth / 2;
    const cy = this.canvasHeight / 2.5;
    const petalLength = Math.min(this.canvasWidth, this.canvasHeight) * 0.22;
    const petalWidth = petalLength * 0.4;

    const petalColors: string[] = [
      '#FF6B6B', '#FF8E8E', '#FFB4B4',
      '#FF5252', '#FF7979', '#FFA0A0',
      '#FF4081', '#FF80AB', '#FFB2D1'
    ];

    for (let i = 0; i < this.petalCount; i++) {
      const angle = (i * 2 * Math.PI) / this.petalCount;
      const color = petalColors[i % petalColors.length];

      ctx.save();
      ctx.translate(cx, cy);
      ctx.rotate(angle);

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

      let gradient = ctx.createLinearGradient(0, 0, 0, -petalLength);
      gradient.addColorStop(0, color);
      gradient.addColorStop(0.6, this.adjustAlpha(color, 0.8));
      gradient.addColorStop(1, this.adjustAlpha(color, 0.4));
      ctx.fillStyle = gradient;
      ctx.fill(path);

      ctx.strokeStyle = this.adjustAlpha(color, 0.6);
      ctx.lineWidth = 1.5;
      ctx.stroke(path);

      // 叶脉
      ctx.beginPath();
      ctx.moveTo(0, -petalLength * 0.1);
      ctx.lineTo(0, -petalLength * 0.85);
      ctx.strokeStyle = 'rgba(255, 255, 255, 0.35)';
      ctx.lineWidth = 1;
      ctx.stroke();

      ctx.restore();
    }

    // 花心
    let centerGradient = ctx.createRadialGradient(cx, cy, 0, cx, cy, petalLength * 0.22);
    centerGradient.addColorStop(0, '#FFD700');
    centerGradient.addColorStop(0.5, '#FFA500');
    centerGradient.addColorStop(1, '#FF8C00');
    ctx.fillStyle = centerGradient;
    ctx.beginPath();
    ctx.arc(cx, cy, petalLength * 0.18, 0, Math.PI * 2);
    ctx.fill();
    ctx.strokeStyle = 'rgba(200, 120, 0, 0.5)';
    ctx.lineWidth = 1.5;
    ctx.stroke();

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

    // 茎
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

    this.drawLeaf(ctx, cx - 8, cy + petalLength * 0.9, -0.6, petalLength * 0.3);
    this.drawLeaf(ctx, cx + 12, cy + petalLength * 1.1, 0.5, petalLength * 0.25);
  }

  private drawLeaf(ctx: CanvasRenderingContext2D, x: number, y: number, angle: number, size: number) {
    ctx.save();
    ctx.translate(x, y);
    ctx.rotate(angle);

    let leafPath = new Path2D();
    leafPath.moveTo(0, 0);
    leafPath.bezierCurveTo(size * 0.4, -size * 0.2, size * 0.8, -size * 0.1, size, 0);
    leafPath.bezierCurveTo(size * 0.8, size * 0.1, size * 0.4, size * 0.2, 0, 0);

    let leafGradient = ctx.createLinearGradient(0, 0, size, 0);
    leafGradient.addColorStop(0, '#228B22');
    leafGradient.addColorStop(1, '#32CD32');
    ctx.fillStyle = leafGradient;
    ctx.fill(leafPath);

    ctx.beginPath();
    ctx.moveTo(0, 0);
    ctx.lineTo(size * 0.9, 0);
    ctx.strokeStyle = 'rgba(0, 100, 0, 0.4)';
    ctx.lineWidth = 0.8;
    ctx.stroke();

    ctx.restore();
  }

  private adjustAlpha(color: string, alpha: number): string {
    if (color.startsWith('#') && color.length === 7) {
      const r = parseInt(color.slice(1, 3), 16);
      const g = parseInt(color.slice(3, 5), 16);
      const b = parseInt(color.slice(5, 7), 16);
      return `rgba(${r}, ${g}, ${b}, ${alpha})`;
    }
    return color;
  }

  /** 全量重绘（仅在撤销/清除/花瓣操作时调用） */
  private fullRedraw() {
    const ctx = this.context;
    ctx.clearRect(0, 0, this.canvasWidth, this.canvasHeight);
    this.drawGrid();

    if (this.petalDrawn) {
      this.drawPetals();
    }

    // 重绘所有已保存的笔画
    for (const stroke of this.strokes) {
      this.drawStrokeFull(stroke);
    }

    // ★ 重绘所有调试点
    if (this.showDebugPoints) {
      for (const stroke of this.strokes) {
        this.drawDebugDotsForStroke(stroke);
      }
    }
  }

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

  /** 完整绘制一条笔画（用于全量重绘） */
  private drawStrokeFull(stroke: StrokePath) {
    // ★ 根据渲染模式选择用哪组点
    const usePoints = (this.renderMode === 'predicted' && stroke.predictedPoints.length > 1)
      ? stroke.predictedPoints : stroke.points;

    if (usePoints.length < 2) {
      return;
    }
    const ctx = this.context;
    ctx.beginPath();
    ctx.moveTo(usePoints[0].x, usePoints[0].y);

    if (this.smoothEnabled && usePoints.length > 2) {
      for (let i = 1; i < usePoints.length - 1; i++) {
        const midX = (usePoints[i].x + usePoints[i + 1].x) / 2;
        const midY = (usePoints[i].y + usePoints[i + 1].y) / 2;
        ctx.quadraticCurveTo(usePoints[i].x, usePoints[i].y, midX, midY);
      }
    } else {
      for (let i = 1; i < usePoints.length; i++) {
        ctx.lineTo(usePoints[i].x, usePoints[i].y);
      }
    }

    const last = usePoints[usePoints.length - 1];
    ctx.lineTo(last.x, last.y);

    ctx.strokeStyle = stroke.color;
    ctx.lineWidth = stroke.lineWidth;
    ctx.lineCap = 'round';
    ctx.lineJoin = 'round';
    ctx.stroke();
  }

  /** 增量绘制：只画最新的一小段线，不清除画布 */
  private drawIncrementalSegment(x: number, y: number) {
    const ctx = this.context;
    ctx.lineTo(x, y);
    ctx.stroke();
    ctx.beginPath();
    ctx.moveTo(x, y);
  }

  /** 绘制单个调试点 */
  private drawDebugDot(x: number, y: number, color: string) {
    const ctx = this.context;
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.arc(x, y, this.debugDotRadius, 0, Math.PI * 2);
    ctx.fill();
  }

  /** 绘制一条笔画的调试点（根据过滤模式） */
  private drawDebugDotsForStroke(stroke: StrokePath) {
    if (this.debugPointMode === 'all' || this.debugPointMode === 'actual') {
      for (const pt of stroke.points) {
        this.drawDebugDot(pt.x, pt.y, this.actualPointColor);
      }
    }
    if (this.debugPointMode === 'all' || this.debugPointMode === 'predicted') {
      for (const pt of stroke.predictedPoints) {
        this.drawDebugDot(pt.x, pt.y, this.predictedPointColor);
      }
    }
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
            this.fullRedraw();
          })
          .padding({ left: 16, right: 4 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 50, bottom: 12 })
      .linearGradient({
        direction: GradientDirection.Right,
        colors: [['#6366F1', 0.0], ['#8B5CF6', 1.0]]
      })

      // ★ 帧率信息栏
      if (this.strokeFpsInfo.length > 0) {
        Row() {
          Text(this.strokeFpsInfo)
            .fontSize(12)
            .fontColor('#FFFFFF')
            .fontWeight(FontWeight.Medium)
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
        .backgroundColor('#374151')
      }

      // 画布区域
      Canvas(this.context)
        .width('100%')
        .layoutWeight(1)
        .backgroundColor('#FAFBFE')
        .monopolizeEvents(true)
        .onReady(() => {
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
            this.touchTimestamps = [Date.now()];
            this.currentStroke = {
              points: [{ x: touch.x, y: touch.y }],
              predictedPoints: [],
              color: this.strokeColor,
              lineWidth: this.lineWidth
            };
            // 设置画笔属性并开始新路径
            const ctx = this.context;
            ctx.strokeStyle = this.strokeColor;
            ctx.lineWidth = this.lineWidth;
            ctx.lineCap = 'round';
            ctx.lineJoin = 'round';
            ctx.beginPath();
            ctx.moveTo(touch.x, touch.y);

          } else if (event.type === TouchType.Move && this.isDrawing && this.currentStroke !== null) {
            this.touchTimestamps.push(Date.now());
            this.currentStroke.points.push({ x: touch.x, y: touch.y });
            // ★ 增量绘制实际触摸点
            this.drawIncrementalSegment(touch.x, touch.y);
            // ★ 增量绘制调试点（原始点）
            if (this.showDebugPoints) {
              this.drawDebugDot(touch.x, touch.y, this.actualPointColor);
            }

            // ★ 报点预测
            if (this.predictionEnabled) {
              try {
                const predictedPoint = this.pointPredictor?.getPredictionPoint(event);
                if (predictedPoint && predictedPoint.x !== undefined && predictedPoint.y !== undefined) {
                  const px = predictedPoint.x as number;
                  const py = predictedPoint.y as number;
                  this.drawIncrementalSegment(px, py);
                  this.hasPrediction = true;
                  // 保存预测点
                  this.currentStroke.predictedPoints.push({ x: px, y: py });
                  // ★ 增量绘制调试点（预测点）
                  if (this.showDebugPoints) {
                    this.drawDebugDot(px, py, this.predictedPointColor);
                  }
                }
              } catch (e) {
                // 预测器不可用时静默忽略
              }
            }

          } else if (event.type === TouchType.Up || event.type === TouchType.Cancel) {
            // ★ 计算帧率
            if (this.touchTimestamps.length > 1) {
              const totalMs = this.touchTimestamps[this.touchTimestamps.length - 1] - this.touchTimestamps[0];
              const pointCount = this.touchTimestamps.length;
              const fps = totalMs > 0 ? ((pointCount - 1) / (totalMs / 1000)).toFixed(1) : '0';
              const durationSec = (totalMs / 1000).toFixed(2);
              this.strokeFpsInfo = `✅ 点数: ${pointCount} | 时长: ${durationSec}s | 帧率: ${fps} Hz`;
            }
            this.touchTimestamps = [];

            if (this.currentStroke !== null && this.currentStroke.points.length > 1) {
              this.strokes.push(this.currentStroke);
            }
            this.currentStroke = null;
            this.isDrawing = false;
            // 抬笔后全量重绘，清理预测线段残留
            if (this.hasPrediction) {
              this.hasPrediction = false;
              this.fullRedraw();
            }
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

        // 报点预测开关
        Row() {
          Text('🔮 报点预测')
            .fontSize(13)
            .fontColor(this.predictionEnabled ? '#6366F1' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.predictionEnabled })
            .selectedColor('#6366F1')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.predictionEnabled = isOn;
            })
            .width(44)
            .height(24)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({ top: 4, bottom: 4 })

        // ★ 渲染模式切换（抬笔后用原始点还是预测点重绘）
        Row({ space: 8 }) {
          Text('🎨 重绘数据源')
            .fontSize(13)
            .fontColor('#6366F1')

          Button(this.renderMode === 'actual' ? '✅ 原始点' : '原始点', { type: ButtonType.Normal })
            .backgroundColor(this.renderMode === 'actual' ? '#2ECC71' : '#F3F4F6')
            .fontColor(this.renderMode === 'actual' ? '#FFF' : '#666')
            .fontSize(12).borderRadius(14).height(28)
            .onClick(() => { this.renderMode = 'actual'; this.fullRedraw(); })

          Button(this.renderMode === 'predicted' ? '✅ 预测点' : '预测点', { type: ButtonType.Normal })
            .backgroundColor(this.renderMode === 'predicted' ? '#E74C3C' : '#F3F4F6')
            .fontColor(this.renderMode === 'predicted' ? '#FFF' : '#666')
            .fontSize(12).borderRadius(14).height(28)
            .onClick(() => { this.renderMode = 'predicted'; this.fullRedraw(); })
        }
        .width('100%')
        .justifyContent(FlexAlign.Start)
        .padding({ top: 0, bottom: 4 })

        // ★ 调试点显示开关
        Row() {
          Text('📍 显示触摸点')
            .fontSize(13)
            .fontColor(this.showDebugPoints ? '#6366F1' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.showDebugPoints })
            .selectedColor('#6366F1')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.showDebugPoints = isOn;
              this.fullRedraw();
            })
            .width(44)
            .height(24)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({ top: 0, bottom: 4 })

        // ★ 调试点过滤模式
        if (this.showDebugPoints) {
          Row({ space: 8 }) {
            Button(this.debugPointMode === 'all' ? '✅ 全部' : '全部', { type: ButtonType.Normal })
              .backgroundColor(this.debugPointMode === 'all' ? '#6366F1' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'all' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => { this.debugPointMode = 'all'; this.fullRedraw(); })

            Button(this.debugPointMode === 'actual' ? '✅ 原始点' : '原始点', { type: ButtonType.Normal })
              .backgroundColor(this.debugPointMode === 'actual' ? '#2ECC71' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'actual' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => { this.debugPointMode = 'actual'; this.fullRedraw(); })

            Button(this.debugPointMode === 'predicted' ? '✅ 预测点' : '预测点', { type: ButtonType.Normal })
              .backgroundColor(this.debugPointMode === 'predicted' ? '#E74C3C' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'predicted' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => { this.debugPointMode = 'predicted'; this.fullRedraw(); })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .padding({ bottom: 4 })
        }

        // ★ 平滑算法开关
        Row() {
          Text('➰ 笔画平滑')
            .fontSize(13)
            .fontColor(this.smoothEnabled ? '#6366F1' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.smoothEnabled })
            .selectedColor('#6366F1')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.smoothEnabled = isOn;
              this.fullRedraw();
            })
            .width(44)
            .height(24)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({ top: 0, bottom: 4 })

        // ★ 调试点颜色选择器
        if (this.showDebugPoints) {
          Row({ space: 10 }) {
            Text('原始点')
              .fontSize(12)
              .fontColor('#9CA3AF')

            ForEach(['#2ECC71', '#27AE60', '#00BCD4', '#3F51B5', '#FFEB3B'] as string[], (c: string) => {
              Column()
                .width(this.actualPointColor === c ? 22 : 18)
                .height(this.actualPointColor === c ? 22 : 18)
                .borderRadius(11)
                .backgroundColor(c)
                .border({ width: this.actualPointColor === c ? 2 : 0, color: '#333' })
                .onClick(() => { this.actualPointColor = c; this.fullRedraw(); })
            })

            Text('|').fontSize(14).fontColor('#E0E0E0').margin({ left: 4, right: 4 })

            Text('预测点')
              .fontSize(12)
              .fontColor('#9CA3AF')

            ForEach(['#E74C3C', '#FF5722', '#FF9800', '#E91E63', '#9C27B0'] as string[], (c: string) => {
              Column()
                .width(this.predictedPointColor === c ? 22 : 18)
                .height(this.predictedPointColor === c ? 22 : 18)
                .borderRadius(11)
                .backgroundColor(c)
                .border({ width: this.predictedPointColor === c ? 2 : 0, color: '#333' })
                .onClick(() => { this.predictedPointColor = c; this.fullRedraw(); })
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .padding({ bottom: 4 })
        }

        // 画笔模式工具
        if (this.mode === 'draw') {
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

            Button('↩ 撤销', { type: ButtonType.Normal })
              .backgroundColor('#F3F4F6')
              .fontColor('#6B7280')
              .fontSize(13)
              .borderRadius(16)
              .height(32)
              .onClick(() => {
                if (this.strokes.length > 0) {
                  this.strokes.pop();
                  // 撤销时需要全量重绘
                  this.fullRedraw();
                }
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
        }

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
              this.fullRedraw();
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
