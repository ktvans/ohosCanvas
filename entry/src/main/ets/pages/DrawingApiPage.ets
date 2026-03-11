import { router, FrameNode, NodeController, RenderNode, DrawContext } from '@kit.ArkUI';
import { drawing, common2D } from '@kit.ArkGraphics2D';
import { PointPredictor } from '@kit.Penkit';

/** 路径点 */
interface DrawPoint {
  x: number;
  y: number;
}

/** 笔画数据 */
interface DrawStroke {
  points: DrawPoint[];
  predictedPoints: DrawPoint[]; // 报点预测点
  colorR: number;
  colorG: number;
  colorB: number;
  width: number;
}

/** 花瓣绘制 RenderNode */
class PetalRenderNode extends RenderNode {
  petalCount: number = 6;
  showPetals: boolean = false;

  draw(context: DrawContext): void {
    const canvas = context.canvas;
    const size = context.size;
    const w = size.width;
    const h = size.height;

    this.drawGrid(canvas, w, h);

    if (this.showPetals) {
      this.drawFlower(canvas, w, h);
    }
  }

  private drawGrid(canvas: drawing.Canvas, w: number, h: number): void {
    const gridPen = new drawing.Pen();
    const gridColor: common2D.Color = { alpha: 30, red: 180, green: 180, blue: 200 };
    gridPen.setColor(gridColor);
    gridPen.setStrokeWidth(1);
    canvas.attachPen(gridPen);

    const step = vp2px(30);
    for (let x = 0; x <= w; x += step) {
      canvas.drawLine(x, 0, x, h);
    }
    for (let y = 0; y <= h; y += step) {
      canvas.drawLine(0, y, w, y);
    }
    canvas.detachPen();
  }

  private drawFlower(canvas: drawing.Canvas, w: number, h: number): void {
    const cx = w / 2;
    const cy = h / 2.5;
    const petalLen = Math.min(w, h) * 0.22;
    const petalW = petalLen * 0.4;

    const petalColors: number[][] = [
      [255, 107, 107], [255, 142, 142], [255, 180, 180],
      [255, 82, 82], [255, 121, 121], [255, 160, 160],
      [255, 64, 129], [255, 128, 171], [255, 178, 209]
    ];

    for (let i = 0; i < this.petalCount; i++) {
      const angle = (i * 2 * Math.PI) / this.petalCount;
      const colorArr = petalColors[i % petalColors.length];

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(angle * 180 / Math.PI, 0, 0);

      const path = new drawing.Path();
      path.moveTo(0, 0);
      path.cubicTo(petalW, -petalLen * 0.3, petalW, -petalLen * 0.7, 0, -petalLen);
      path.cubicTo(-petalW, -petalLen * 0.7, -petalW, -petalLen * 0.3, 0, 0);
      path.close();

      const brush = new drawing.Brush();
      const brushColor: common2D.Color = {
        alpha: 220, red: colorArr[0], green: colorArr[1], blue: colorArr[2]
      };
      brush.setColor(brushColor);
      canvas.attachBrush(brush);
      canvas.drawPath(path);
      canvas.detachBrush();

      const pen = new drawing.Pen();
      const penColor: common2D.Color = {
        alpha: 150, red: colorArr[0], green: colorArr[1], blue: colorArr[2]
      };
      pen.setColor(penColor);
      pen.setStrokeWidth(vp2px(1.5));
      canvas.attachPen(pen);
      canvas.drawPath(path);
      canvas.detachPen();

      // 叶脉
      const veinPen = new drawing.Pen();
      const veinColor: common2D.Color = { alpha: 90, red: 255, green: 255, blue: 255 };
      veinPen.setColor(veinColor);
      veinPen.setStrokeWidth(vp2px(1));
      canvas.attachPen(veinPen);
      canvas.drawLine(0, -petalLen * 0.1, 0, -petalLen * 0.85);
      canvas.detachPen();

      canvas.restore();
    }

    // 花心
    const centerBrush = new drawing.Brush();
    const centerColor: common2D.Color = { alpha: 255, red: 255, green: 200, blue: 0 };
    centerBrush.setColor(centerColor);
    canvas.attachBrush(centerBrush);
    canvas.drawCircle(cx, cy, petalLen * 0.18);
    canvas.detachBrush();

    const centerPen = new drawing.Pen();
    const centerPenColor: common2D.Color = { alpha: 130, red: 200, green: 120, blue: 0 };
    centerPen.setColor(centerPenColor);
    centerPen.setStrokeWidth(vp2px(1.5));
    canvas.attachPen(centerPen);
    canvas.drawCircle(cx, cy, petalLen * 0.18);
    canvas.detachPen();

    // 花心点缀
    const dotBrush = new drawing.Brush();
    const dotColor: common2D.Color = { alpha: 160, red: 255, green: 255, blue: 255 };
    dotBrush.setColor(dotColor);
    canvas.attachBrush(dotBrush);
    for (let i = 0; i < 8; i++) {
      const dotAngle = (i * 2 * Math.PI) / 8;
      const dotR = petalLen * 0.1;
      const dotX = cx + Math.cos(dotAngle) * dotR;
      const dotY = cy + Math.sin(dotAngle) * dotR;
      canvas.drawCircle(dotX, dotY, vp2px(2));
    }
    canvas.detachBrush();

    // 茎
    const stemPath = new drawing.Path();
    stemPath.moveTo(cx, cy + petalLen * 0.18);
    stemPath.cubicTo(
      cx - vp2px(15), cy + petalLen * 0.8,
      cx + vp2px(20), cy + petalLen * 1.2,
      cx - vp2px(5), cy + petalLen * 1.8
    );
    const stemPen = new drawing.Pen();
    const stemColor: common2D.Color = { alpha: 255, red: 45, green: 139, blue: 70 };
    stemPen.setColor(stemColor);
    stemPen.setStrokeWidth(vp2px(3));
    stemPen.setCapStyle(drawing.CapStyle.ROUND_CAP);
    canvas.attachPen(stemPen);
    canvas.drawPath(stemPath);
    canvas.detachPen();

    this.drawLeaf(canvas, cx - vp2px(8), cy + petalLen * 0.9, -35, petalLen * 0.3);
    this.drawLeaf(canvas, cx + vp2px(12), cy + petalLen * 1.1, 30, petalLen * 0.25);
  }

  private drawLeaf(canvas: drawing.Canvas, x: number, y: number, angleDeg: number, size: number): void {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angleDeg, 0, 0);

    const leafPath = new drawing.Path();
    leafPath.moveTo(0, 0);
    leafPath.cubicTo(size * 0.4, -size * 0.2, size * 0.8, -size * 0.1, size, 0);
    leafPath.cubicTo(size * 0.8, size * 0.1, size * 0.4, size * 0.2, 0, 0);
    leafPath.close();

    const leafBrush = new drawing.Brush();
    const leafColor: common2D.Color = { alpha: 220, red: 34, green: 139, blue: 34 };
    leafBrush.setColor(leafColor);
    canvas.attachBrush(leafBrush);
    canvas.drawPath(leafPath);
    canvas.detachBrush();

    const leafVeinPen = new drawing.Pen();
    const leafVeinColor: common2D.Color = { alpha: 100, red: 0, green: 100, blue: 0 };
    leafVeinPen.setColor(leafVeinColor);
    leafVeinPen.setStrokeWidth(vp2px(0.8));
    canvas.attachPen(leafVeinPen);
    canvas.drawLine(0, 0, size * 0.9, 0);
    canvas.detachPen();

    canvas.restore();
  }
}

/** 手写绘制 RenderNode */
class HandwritingRenderNode extends RenderNode {
  strokes: DrawStroke[] = [];
  currentStroke: DrawStroke | null = null;
  // 报点预测临时点
  predictedPoint: DrawPoint | null = null;
  // ★ 调试点配置
  showDebugPoints: boolean = false;
  debugPointMode: string = 'all'; // 'all' | 'actual' | 'predicted'
  actualPointColorR: number = 46;
  actualPointColorG: number = 204;
  actualPointColorB: number = 113;
  predictedPointColorR: number = 231;
  predictedPointColorG: number = 76;
  predictedPointColorB: number = 60;
  debugDotRadius: number = 3;
  // ★ 平滑开关
  smoothEnabled: boolean = true;

  draw(context: DrawContext): void {
    const canvas = context.canvas;

    for (const stroke of this.strokes) {
      this.drawSingleStroke(canvas, stroke);
    }

    if (this.currentStroke !== null) {
      this.drawSingleStroke(canvas, this.currentStroke);

      // 绘制预测延伸线
      if (this.predictedPoint !== null && this.currentStroke.points.length > 0) {
        const lastPt = this.currentStroke.points[this.currentStroke.points.length - 1];
        const predPen = new drawing.Pen();
        const predColor: common2D.Color = {
          alpha: 180, red: this.currentStroke.colorR,
          green: this.currentStroke.colorG, blue: this.currentStroke.colorB
        };
        predPen.setColor(predColor);
        predPen.setStrokeWidth(this.currentStroke.width);
        predPen.setCapStyle(drawing.CapStyle.ROUND_CAP);
        predPen.setAntiAlias(true);
        canvas.attachPen(predPen);
        canvas.drawLine(lastPt.x, lastPt.y, this.predictedPoint.x, this.predictedPoint.y);
        canvas.detachPen();
      }
    }

    // ★ 绘制调试点
    if (this.showDebugPoints) {
      for (const stroke of this.strokes) {
        this.drawDebugDotsForStroke(canvas, stroke);
      }
      if (this.currentStroke !== null) {
        this.drawDebugDotsForStroke(canvas, this.currentStroke);
      }
      // 当前预测点
      if (this.predictedPoint !== null) {
        this.drawDot(canvas, this.predictedPoint.x, this.predictedPoint.y,
          this.predictedPointColorR, this.predictedPointColorG, this.predictedPointColorB);
      }
    }
  }

  private drawSingleStroke(canvas: drawing.Canvas, stroke: DrawStroke): void {
    if (stroke.points.length < 2) {
      return;
    }

    const path = new drawing.Path();
    path.moveTo(stroke.points[0].x, stroke.points[0].y);

    if (this.smoothEnabled && stroke.points.length > 2) {
      // ★ 平滑模式：二次贝塞尔曲线 + 中点插值
      for (let i = 1; i < stroke.points.length - 1; i++) {
        const midX = (stroke.points[i].x + stroke.points[i + 1].x) / 2;
        const midY = (stroke.points[i].y + stroke.points[i + 1].y) / 2;
        path.quadTo(stroke.points[i].x, stroke.points[i].y, midX, midY);
      }
    } else {
      // ★ 非平滑模式：直线连接
      for (let i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].x, stroke.points[i].y);
      }
    }

    const last = stroke.points[stroke.points.length - 1];
    path.lineTo(last.x, last.y);

    const pen = new drawing.Pen();
    const color: common2D.Color = {
      alpha: 255, red: stroke.colorR, green: stroke.colorG, blue: stroke.colorB
    };
    pen.setColor(color);
    pen.setStrokeWidth(stroke.width);
    pen.setCapStyle(drawing.CapStyle.ROUND_CAP);
    pen.setJoinStyle(drawing.JoinStyle.ROUND_JOIN);
    pen.setAntiAlias(true);

    canvas.attachPen(pen);
    canvas.drawPath(path);
    canvas.detachPen();
  }

  /** 绘制单个调试点 */
  private drawDot(canvas: drawing.Canvas, x: number, y: number, r: number, g: number, b: number): void {
    const brush = new drawing.Brush();
    const dotColor: common2D.Color = { alpha: 220, red: r, green: g, blue: b };
    brush.setColor(dotColor);
    canvas.attachBrush(brush);
    canvas.drawCircle(x, y, vp2px(this.debugDotRadius));
    canvas.detachBrush();
  }

  /** 绘制一条笔画的调试点（根据过滤模式） */
  private drawDebugDotsForStroke(canvas: drawing.Canvas, stroke: DrawStroke): void {
    if (this.debugPointMode === 'all' || this.debugPointMode === 'actual') {
      for (const pt of stroke.points) {
        this.drawDot(canvas, pt.x, pt.y,
          this.actualPointColorR, this.actualPointColorG, this.actualPointColorB);
      }
    }
    if (this.debugPointMode === 'all' || this.debugPointMode === 'predicted') {
      for (const pt of stroke.predictedPoints) {
        this.drawDot(canvas, pt.x, pt.y,
          this.predictedPointColorR, this.predictedPointColorG, this.predictedPointColorB);
      }
    }
  }
}

/** NodeController 管理 RenderNode */
class DrawingNodeController extends NodeController {
  private rootNode: FrameNode | null = null;
  petalNode: PetalRenderNode = new PetalRenderNode();
  handwritingNode: HandwritingRenderNode = new HandwritingRenderNode();
  // 缓存像素密度比
  pixelRatio: number = 1;

  makeNode(uiContext: UIContext): FrameNode | null {
    this.rootNode = new FrameNode(uiContext);
    // 计算像素密度比
    this.pixelRatio = vp2px(1);

    this.rootNode.getRenderNode()?.appendChild(this.petalNode);
    this.rootNode.getRenderNode()?.appendChild(this.handwritingNode);

    return this.rootNode;
  }

  updateSize(width: number, height: number): void {
    // RenderNode.frame 使用 vp 单位
    this.petalNode.frame = { x: 0, y: 0, width: width, height: height };
    this.handwritingNode.frame = { x: 0, y: 0, width: width, height: height };
  }

  /** 将 vp 触摸坐标转换为 canvas 绘制坐标 (px) */
  touchToCanvas(vpX: number, vpY: number): DrawPoint {
    return {
      x: vpX * this.pixelRatio,
      y: vpY * this.pixelRatio
    };
  }

  invalidateAll(): void {
    this.petalNode.invalidate();
    this.handwritingNode.invalidate();
  }

  invalidateHandwriting(): void {
    this.handwritingNode.invalidate();
  }

  invalidatePetals(): void {
    this.petalNode.invalidate();
  }
}

@Entry
@Component
struct DrawingApiPage {
  private controller: DrawingNodeController = new DrawingNodeController();

  @State strokeR: number = 26;
  @State strokeG: number = 26;
  @State strokeB: number = 46;
  @State selectedColorIndex: number = 0;
  @State lineWidth: number = 3;
  @State mode: string = 'petal';
  @State petalCount: number = 6;
  @State petalDrawn: boolean = false;
  private areaWidth: number = 0;
  private areaHeight: number = 0;
  // ★ 报点预测器
  private pointPredictor: PointPredictor = new PointPredictor();
  // ★ 报点预测开关
  @State predictionEnabled: boolean = true;
  // ★ 调试点显示开关
  @State showDebugPoints: boolean = false;
  // ★ 调试点颜色
  @State actualPointColor: string = '#2ECC71';
  @State predictedPointColor: string = '#E74C3C';
  // ★ 调试点过滤模式
  @State debugPointMode: string = 'all';
  // ★ 平滑算法开关
  @State smoothEnabled: boolean = true;
  // ★ 帧率统计
  private touchTimestamps: number[] = [];
  @State strokeFpsInfo: string = '';

  private colorList: number[][] = [
    [26, 26, 46], [231, 76, 60], [52, 152, 219], [46, 204, 113],
    [243, 156, 18], [155, 89, 182], [26, 188, 156], [233, 30, 99]
  ];
  private colorHexList: string[] = [
    '#1A1A2E', '#E74C3C', '#3498DB', '#2ECC71',
    '#F39C12', '#9B59B6', '#1ABC9C', '#E91E63'
  ];
  private lineWidths: number[] = [1, 2, 3, 5, 8];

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

        Text('Drawing API 绘制')
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)

        Text('🗑️')
          .fontSize(22)
          .onClick(() => {
            this.controller.handwritingNode.strokes = [];
            this.controller.handwritingNode.currentStroke = null;
            this.petalDrawn = false;
            this.controller.petalNode.showPetals = false;
            this.controller.invalidateAll();
          })
          .padding({ left: 16, right: 4 })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 50, bottom: 12 })
      .linearGradient({
        direction: GradientDirection.Right,
        colors: [['#EC4899', 0.0], ['#F97316', 1.0]]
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

      // 绘制区域
      Column() {
        NodeContainer(this.controller)
          .width('100%')
          .height('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor('#FAFBFE')
      .monopolizeEvents(true)
      .onAreaChange((_oldVal: Area, newVal: Area) => {
        this.areaWidth = newVal.width as number;
        this.areaHeight = newVal.height as number;
        this.controller.updateSize(this.areaWidth, this.areaHeight);
        this.controller.invalidateAll();
      })
      .onTouch((event: TouchEvent) => {
        if (this.mode !== 'draw') {
          return;
        }
        const touch = event.touches[0];
        // ★ vp 坐标转换为 canvas px 坐标
        const canvasPoint = this.controller.touchToCanvas(touch.x, touch.y);

        if (event.type === TouchType.Down) {
          this.touchTimestamps = [Date.now()];
          this.controller.handwritingNode.currentStroke = {
            points: [canvasPoint],
            predictedPoints: [],
            colorR: this.strokeR,
            colorG: this.strokeG,
            colorB: this.strokeB,
            width: vp2px(this.lineWidth)
          };
          this.controller.invalidateHandwriting();

        } else if (event.type === TouchType.Move) {
          this.touchTimestamps.push(Date.now());
          const cs = this.controller.handwritingNode.currentStroke;
          if (cs !== null) {
            cs.points.push(canvasPoint);

            // ★ 报点预测：获取预测点并设置临时绘制
            if (this.predictionEnabled) {
              try {
                const t = event.touches[0];
                console.info(`[PredDebug] touch: x=${t.x.toFixed(2)} y=${t.y.toFixed(2)} timestamp=${event.timestamp} type=${event.type}`);
                const predictedPoint = this.pointPredictor?.getPredictionPoint(event);
                if (predictedPoint && predictedPoint.x !== undefined && predictedPoint.y !== undefined) {
                  const px = predictedPoint.x as number;
                  const py = predictedPoint.y as number;
                  const dx = px - t.x;
                  const dy = py - t.y;
                  console.info(`[PredDebug] pred: x=${px.toFixed(2)} y=${py.toFixed(2)} dx=${dx.toFixed(3)} dy=${dy.toFixed(3)} dist=${Math.sqrt(dx*dx+dy*dy).toFixed(3)}`);
                  const predCanvas = this.controller.touchToCanvas(px, py);
                  this.controller.handwritingNode.predictedPoint = predCanvas;
                  cs.predictedPoints.push(predCanvas);
                } else {
                  console.info(`[PredDebug] pred: null`);
                  this.controller.handwritingNode.predictedPoint = null;
                }
              } catch (e) {
                console.info(`[PredDebug] error: ${e}`);
                this.controller.handwritingNode.predictedPoint = null;
              }
            } else {
              this.controller.handwritingNode.predictedPoint = null;
            }

            this.controller.invalidateHandwriting();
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

          const cs = this.controller.handwritingNode.currentStroke;
          if (cs !== null && cs.points.length > 1) {
            this.controller.handwritingNode.strokes.push(cs);
          }
          this.controller.handwritingNode.currentStroke = null;
          this.controller.handwritingNode.predictedPoint = null;
          this.controller.invalidateHandwriting();
        }
      })

      // 底部工具栏
      Column({ space: 8 }) {
        Row({ space: 12 }) {
          Button(this.mode === 'petal' ? '🌸 花瓣模式' : '🌸', { type: ButtonType.Normal })
            .backgroundColor(this.mode === 'petal' ? '#EC4899' : '#FCE4EC')
            .fontColor(this.mode === 'petal' ? '#FFFFFF' : '#AD1457')
            .fontSize(14)
            .borderRadius(20)
            .height(36)
            .onClick(() => {
              this.mode = 'petal';
            })

          Button(this.mode === 'draw' ? '✏️ 画笔模式' : '✏️', { type: ButtonType.Normal })
            .backgroundColor(this.mode === 'draw' ? '#EC4899' : '#FCE4EC')
            .fontColor(this.mode === 'draw' ? '#FFFFFF' : '#AD1457')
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
                .fontColor('#EC4899')
                .width(28)
                .height(28)
                .textAlign(TextAlign.Center)
                .borderRadius(14)
                .backgroundColor('#FCE4EC')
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
                .fontColor('#EC4899')
                .width(28)
                .height(28)
                .textAlign(TextAlign.Center)
                .borderRadius(14)
                .backgroundColor('#FCE4EC')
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
            .fontColor(this.predictionEnabled ? '#EC4899' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.predictionEnabled })
            .selectedColor('#EC4899')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.predictionEnabled = isOn;
              if (!isOn) {
                this.controller.handwritingNode.predictedPoint = null;
                this.controller.invalidateHandwriting();
              }
            })
            .width(44)
            .height(24)
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .padding({ top: 4, bottom: 4 })

        // ★ 调试点显示开关
        Row() {
          Text('📍 显示触摸点')
            .fontSize(13)
            .fontColor(this.showDebugPoints ? '#EC4899' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.showDebugPoints })
            .selectedColor('#EC4899')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.showDebugPoints = isOn;
              this.controller.handwritingNode.showDebugPoints = isOn;
              this.controller.invalidateHandwriting();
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
              .backgroundColor(this.debugPointMode === 'all' ? '#EC4899' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'all' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => {
                this.debugPointMode = 'all';
                this.controller.handwritingNode.debugPointMode = 'all';
                this.controller.invalidateHandwriting();
              })

            Button(this.debugPointMode === 'actual' ? '✅ 原始点' : '原始点', { type: ButtonType.Normal })
              .backgroundColor(this.debugPointMode === 'actual' ? '#2ECC71' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'actual' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => {
                this.debugPointMode = 'actual';
                this.controller.handwritingNode.debugPointMode = 'actual';
                this.controller.invalidateHandwriting();
              })

            Button(this.debugPointMode === 'predicted' ? '✅ 预测点' : '预测点', { type: ButtonType.Normal })
              .backgroundColor(this.debugPointMode === 'predicted' ? '#E74C3C' : '#F3F4F6')
              .fontColor(this.debugPointMode === 'predicted' ? '#FFF' : '#666')
              .fontSize(12).borderRadius(14).height(28)
              .onClick(() => {
                this.debugPointMode = 'predicted';
                this.controller.handwritingNode.debugPointMode = 'predicted';
                this.controller.invalidateHandwriting();
              })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .padding({ bottom: 4 })
        }

        // ★ 平滑算法开关
        Row() {
          Text('➰ 笔画平滑')
            .fontSize(13)
            .fontColor(this.smoothEnabled ? '#EC4899' : '#9CA3AF')

          Toggle({ type: ToggleType.Switch, isOn: this.smoothEnabled })
            .selectedColor('#EC4899')
            .switchPointColor('#FFFFFF')
            .onChange((isOn: boolean) => {
              this.smoothEnabled = isOn;
              this.controller.handwritingNode.smoothEnabled = isOn;
              this.controller.invalidateHandwriting();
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
                .onClick(() => {
                  this.actualPointColor = c;
                  const rgb = this.hexToRgb(c);
                  this.controller.handwritingNode.actualPointColorR = rgb[0];
                  this.controller.handwritingNode.actualPointColorG = rgb[1];
                  this.controller.handwritingNode.actualPointColorB = rgb[2];
                  this.controller.invalidateHandwriting();
                })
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
                .onClick(() => {
                  this.predictedPointColor = c;
                  const rgb = this.hexToRgb(c);
                  this.controller.handwritingNode.predictedPointColorR = rgb[0];
                  this.controller.handwritingNode.predictedPointColorG = rgb[1];
                  this.controller.handwritingNode.predictedPointColorB = rgb[2];
                  this.controller.invalidateHandwriting();
                })
            })
          }
          .width('100%')
          .justifyContent(FlexAlign.Start)
          .padding({ bottom: 4 })
        }

        if (this.mode === 'draw') {
          Row({ space: 8 }) {
            Text('颜色')
              .fontSize(13)
              .fontColor('#9CA3AF')
              .margin({ right: 4 })

            ForEach(this.colorHexList, (color: string, index: number) => {
              Column()
                .width(this.selectedColorIndex === index ? 28 : 24)
                .height(this.selectedColorIndex === index ? 28 : 24)
                .borderRadius(this.selectedColorIndex === index ? 14 : 12)
                .backgroundColor(color)
                .border({
                  width: this.selectedColorIndex === index ? 3 : 0,
                  color: '#FFFFFF'
                })
                .shadow(this.selectedColorIndex === index ? {
                  radius: 6,
                  color: color,
                  offsetX: 0,
                  offsetY: 2
                } : undefined)
                .onClick(() => {
                  this.selectedColorIndex = index;
                  const rgb = this.colorList[index];
                  this.strokeR = rgb[0];
                  this.strokeG = rgb[1];
                  this.strokeB = rgb[2];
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
                  .backgroundColor(this.lineWidth === w ? this.colorHexList[this.selectedColorIndex] : '#D1D5DB')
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
                const strokes = this.controller.handwritingNode.strokes;
                if (strokes.length > 0) {
                  strokes.pop();
                  this.controller.invalidateHandwriting();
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
              colors: [['#EC4899', 0.0], ['#F97316', 1.0]]
            })
            .onClick(() => {
              this.petalDrawn = true;
              this.controller.petalNode.petalCount = this.petalCount;
              this.controller.petalNode.showPetals = true;
              this.controller.invalidatePetals();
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

  /** 将 hex 颜色转换为 [r, g, b] 数组 */
  private hexToRgb(hex: string): number[] {
    const r = parseInt(hex.slice(1, 3), 16);
    const g = parseInt(hex.slice(3, 5), 16);
    const b = parseInt(hex.slice(5, 7), 16);
    return [r, g, b];
  }
}
