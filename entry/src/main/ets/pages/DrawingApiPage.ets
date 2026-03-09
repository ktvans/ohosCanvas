import { router, FrameNode, NodeController, RenderNode, DrawContext } from '@kit.ArkUI';
import { drawing, common2D } from '@kit.ArkGraphics2D';

/** 路径点 */
interface DrawPoint {
  x: number;
  y: number;
}

/** 笔画数据 */
interface DrawStroke {
  points: DrawPoint[];
  colorR: number;
  colorG: number;
  colorB: number;
  width: number;
}

/** 花瓣绘制 RenderNode —— 负责绘制花瓣图案 */
class PetalRenderNode extends RenderNode {
  petalCount: number = 6;
  showPetals: boolean = false;

  draw(context: DrawContext): void {
    const canvas = context.canvas;
    const size = context.size;
    const w = size.width;
    const h = size.height;

    // 绘制浅色网格背景
    this.drawGrid(canvas, w, h);

    if (this.showPetals) {
      this.drawFlower(canvas, w, h);
    }
  }

  private drawGrid(canvas: drawing.Canvas, w: number, h: number): void {
    const gridPen = new drawing.Pen();
    const gridColor: common2D.Color = { alpha: 30, red: 180, green: 180, blue: 200 };
    gridPen.setColor(gridColor);
    gridPen.setStrokeWidth(0.5);
    canvas.attachPen(gridPen);

    const step = 30;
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

    // 花瓣颜色 (R, G, B)
    const petalColors: number[][] = [
      [255, 107, 107],
      [255, 142, 142],
      [255, 180, 180],
      [255, 82, 82],
      [255, 121, 121],
      [255, 160, 160],
      [255, 64, 129],
      [255, 128, 171],
      [255, 178, 209]
    ];

    for (let i = 0; i < this.petalCount; i++) {
      const angle = (i * 2 * Math.PI) / this.petalCount;
      const colorArr = petalColors[i % petalColors.length];

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(angle * 180 / Math.PI, 0, 0);

      // 创建花瓣路径
      const path = new drawing.Path();
      path.moveTo(0, 0);
      path.cubicTo(petalW, -petalLen * 0.3, petalW, -petalLen * 0.7, 0, -petalLen);
      path.cubicTo(-petalW, -petalLen * 0.7, -petalW, -petalLen * 0.3, 0, 0);
      path.close();

      // 用 Brush 填充花瓣
      const brush = new drawing.Brush();
      const brushColor: common2D.Color = {
        alpha: 220,
        red: colorArr[0],
        green: colorArr[1],
        blue: colorArr[2]
      };
      brush.setColor(brushColor);
      canvas.attachBrush(brush);
      canvas.drawPath(path);
      canvas.detachBrush();

      // 用 Pen 描边花瓣
      const pen = new drawing.Pen();
      const penColor: common2D.Color = {
        alpha: 150,
        red: colorArr[0],
        green: colorArr[1],
        blue: colorArr[2]
      };
      pen.setColor(penColor);
      pen.setStrokeWidth(1.5);
      canvas.attachPen(pen);
      canvas.drawPath(path);
      canvas.detachPen();

      // 叶脉线
      const veinPen = new drawing.Pen();
      const veinColor: common2D.Color = { alpha: 90, red: 255, green: 255, blue: 255 };
      veinPen.setColor(veinColor);
      veinPen.setStrokeWidth(1);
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

    // 花心描边
    const centerPen = new drawing.Pen();
    const centerPenColor: common2D.Color = { alpha: 130, red: 200, green: 120, blue: 0 };
    centerPen.setColor(centerPenColor);
    centerPen.setStrokeWidth(1.5);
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
      canvas.drawCircle(dotX, dotY, 2);
    }
    canvas.detachBrush();

    // 茎
    const stemPath = new drawing.Path();
    stemPath.moveTo(cx, cy + petalLen * 0.18);
    stemPath.cubicTo(
      cx - 15, cy + petalLen * 0.8,
      cx + 20, cy + petalLen * 1.2,
      cx - 5, cy + petalLen * 1.8
    );
    const stemPen = new drawing.Pen();
    const stemColor: common2D.Color = { alpha: 255, red: 45, green: 139, blue: 70 };
    stemPen.setColor(stemColor);
    stemPen.setStrokeWidth(3);
    stemPen.setCapStyle(drawing.CapStyle.ROUND_CAP);
    canvas.attachPen(stemPen);
    canvas.drawPath(stemPath);
    canvas.detachPen();

    // 叶子
    this.drawLeaf(canvas, cx - 8, cy + petalLen * 0.9, -35, petalLen * 0.3);
    this.drawLeaf(canvas, cx + 12, cy + petalLen * 1.1, 30, petalLen * 0.25);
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

    // 叶脉
    const leafVeinPen = new drawing.Pen();
    const leafVeinColor: common2D.Color = { alpha: 100, red: 0, green: 100, blue: 0 };
    leafVeinPen.setColor(leafVeinColor);
    leafVeinPen.setStrokeWidth(0.8);
    canvas.attachPen(leafVeinPen);
    canvas.drawLine(0, 0, size * 0.9, 0);
    canvas.detachPen();

    canvas.restore();
  }
}

/** 手写绘制 RenderNode —— 负责绘制手写笔画 */
class HandwritingRenderNode extends RenderNode {
  strokes: DrawStroke[] = [];
  currentStroke: DrawStroke | null = null;

  draw(context: DrawContext): void {
    const canvas = context.canvas;

    // 绘制已完成的笔画
    for (const stroke of this.strokes) {
      this.drawSingleStroke(canvas, stroke);
    }

    // 绘制当前正在进行的笔画
    if (this.currentStroke !== null) {
      this.drawSingleStroke(canvas, this.currentStroke);
    }
  }

  private drawSingleStroke(canvas: drawing.Canvas, stroke: DrawStroke): void {
    if (stroke.points.length < 2) {
      return;
    }

    const path = new drawing.Path();
    path.moveTo(stroke.points[0].x, stroke.points[0].y);

    // 使用二次贝塞尔曲线进行平滑
    for (let i = 1; i < stroke.points.length - 1; i++) {
      const midX = (stroke.points[i].x + stroke.points[i + 1].x) / 2;
      const midY = (stroke.points[i].y + stroke.points[i + 1].y) / 2;
      path.quadTo(stroke.points[i].x, stroke.points[i].y, midX, midY);
    }

    // 最后一个点
    const last = stroke.points[stroke.points.length - 1];
    path.lineTo(last.x, last.y);

    const pen = new drawing.Pen();
    const color: common2D.Color = {
      alpha: 255,
      red: stroke.colorR,
      green: stroke.colorG,
      blue: stroke.colorB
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
}

/** 自定义的 NodeController 管理 RenderNode */
class DrawingNodeController extends NodeController {
  private rootNode: FrameNode | null = null;
  petalNode: PetalRenderNode = new PetalRenderNode();
  handwritingNode: HandwritingRenderNode = new HandwritingRenderNode();

  makeNode(uiContext: UIContext): FrameNode | null {
    this.rootNode = new FrameNode(uiContext);

    const renderNode = new RenderNode();
    renderNode.frame = { x: 0, y: 0, width: 0, height: 0 };

    // 花瓣层在底部
    this.rootNode.getRenderNode()?.appendChild(this.petalNode);
    // 手写层在顶部
    this.rootNode.getRenderNode()?.appendChild(this.handwritingNode);

    return this.rootNode;
  }

  updateSize(width: number, height: number): void {
    // onAreaChange 返回的是 vp，RenderNode.frame 需要 px
    const pxW = vp2px(width);
    const pxH = vp2px(height);
    this.petalNode.frame = { x: 0, y: 0, width: pxW, height: pxH };
    this.handwritingNode.frame = { x: 0, y: 0, width: pxW, height: pxH };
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

  // 笔画颜色 (RGB 分量)
  @State strokeR: number = 26;
  @State strokeG: number = 26;
  @State strokeB: number = 46;
  @State selectedColorIndex: number = 0;
  // 线宽
  @State lineWidth: number = 3;
  // 模式
  @State mode: string = 'petal';
  // 花瓣数量
  @State petalCount: number = 6;
  @State petalDrawn: boolean = false;
  // 画布尺寸
  private areaWidth: number = 0;
  private areaHeight: number = 0;

  // 颜色列表 (R, G, B)
  private colorList: number[][] = [
    [26, 26, 46],
    [231, 76, 60],
    [52, 152, 219],
    [46, 204, 113],
    [243, 156, 18],
    [155, 89, 182],
    [26, 188, 156],
    [233, 30, 99]
  ];
  private colorHexList: string[] = [
    '#1A1A2E', '#E74C3C', '#3498DB', '#2ECC71',
    '#F39C12', '#9B59B6', '#1ABC9C', '#E91E63'
  ];

  // 线宽列表
  private lineWidths: number[] = [1, 2, 3, 5, 8];

  /** 解析 hex 颜色为 RGB */
  private hexToRgb(hex: string): number[] {
    const r = parseInt(hex.slice(1, 3), 16);
    const g = parseInt(hex.slice(3, 5), 16);
    const b = parseInt(hex.slice(5, 7), 16);
    return [r, g, b];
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

      // 绘制区域
      Column() {
        NodeContainer(this.controller)
          .width('100%')
          .height('100%')
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor('#FAFBFE')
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
        // touch 坐标是 vp，canvas 绘制使用 px，需要转换
        const px = vp2px(touch.x);
        const py = vp2px(touch.y);
        if (event.type === TouchType.Down) {
          this.controller.handwritingNode.currentStroke = {
            points: [{ x: px, y: py }],
            colorR: this.strokeR,
            colorG: this.strokeG,
            colorB: this.strokeB,
            width: vp2px(this.lineWidth)
          };
        } else if (event.type === TouchType.Move) {
          const cs = this.controller.handwritingNode.currentStroke;
          if (cs !== null) {
            cs.points.push({ x: px, y: py });
            this.controller.invalidateHandwriting();
          }
        } else if (event.type === TouchType.Up) {
          const cs = this.controller.handwritingNode.currentStroke;
          if (cs !== null && cs.points.length > 1) {
            this.controller.handwritingNode.strokes.push(cs);
          }
          this.controller.handwritingNode.currentStroke = null;
          this.controller.invalidateHandwriting();
        }
      })

      // 底部工具栏
      Column({ space: 8 }) {
        // 模式切换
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

        // 画笔模式工具
        if (this.mode === 'draw') {
          // 颜色选择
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

        // 花瓣绘制按钮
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
}
