import SwiftUI
import MetalKit

// MARK: - Metal 玻璃星云球
//
// 参考图里的球是「透明玻璃 + 内部流动星云 + 锐利边缘光 + 左上镜面高光」。
// SwiftUI 渐变画不出折射和菲涅尔，这里用一个全屏三角形跑片元着色器：
//   域扭曲 FBM 星云 / 脊状光丝 / 菲涅尔边缘 / Blinn-Phong 高光 / 外辉光。
// 着色器在运行时编译；任何一步失败都退回 SwiftUI 渐变球，绝不白屏。

struct SFMetalOrb: View {
    var a: Color
    var b: Color
    var level: Double = 1.0
    /// 球体直径（不含外辉光）
    var diameter: CGFloat = 240
    /// 球外的倾斜轨道环
    var rings: Bool = false

    var body: some View {
        ZStack {
            if rings {
                orbit(scale: 1.22, tilt: 74, opacity: 0.5)
                orbit(scale: 1.42, tilt: 66, opacity: 0.28)
            }
            // Metal 不可用或着色器编译失败时的渐变兜底；正常时被不透明球体完全盖住
            Circle()
                .fill(RadialGradient(colors: [
                    a.opacity(0.95), b.opacity(0.75), Color.black.opacity(0.85)
                ], center: UnitPoint(x: 0.38, y: 0.32), startRadius: 4, endRadius: diameter * 0.62))
                .overlay(Circle().stroke(.white.opacity(0.22), lineWidth: 1))
                .frame(width: diameter, height: diameter)
            SFMetalOrbRepresentable(a: a, b: b, level: level)
        }
        .frame(width: diameter * 1.34, height: diameter * 1.34)
        // 辉光区域不拦截点击，点击透传给外层
        .allowsHitTesting(false)
    }

    private func orbit(scale: CGFloat, tilt: Double, opacity: Double) -> some View {
        let rw = diameter * scale
        let rh = diameter * scale * 0.42
        return ZStack {
            Ellipse()
                .stroke(
                    LinearGradient(colors: [.clear, .white.opacity(0.55 * opacity),
                                            a.opacity(0.45 * opacity),
                                            b.opacity(0.35 * opacity), .clear],
                                   startPoint: .leading, endPoint: .trailing),
                    lineWidth: 1.0)
            Circle()
                .fill(Color.white)
                .frame(width: 3.2, height: 3.2)
                .shadow(color: a, radius: 6)
                .offset(x: rw * 0.5, y: 0)
            Circle()
                .fill(Color(hex: 0xFFE3B0))
                .frame(width: 2.4, height: 2.4)
                .shadow(color: Color(hex: 0xFFD28A), radius: 5)
                .offset(x: -rw * 0.42, y: rh * 0.32)
        }
        .frame(width: rw, height: rh)
        .rotation3DEffect(.degrees(tilt), axis: (x: 1, y: 0, z: 0), perspective: 0.35)
    }
}

private struct SFMetalOrbRepresentable: UIViewRepresentable {
    var a: Color
    var b: Color
    var level: Double

    func makeCoordinator() -> Coordinator { Coordinator(a: a, b: b, level: level) }

    func makeUIView(context: Context) -> MTKView {
        let v = MTKView()
        v.device = MTLCreateSystemDefaultDevice()
        v.isOpaque = false
        v.backgroundColor = .clear
        v.clearColor = MTLClearColorMake(0, 0, 0, 0)
        v.colorPixelFormat = .bgra8Unorm
        v.framebufferOnly = true
        v.preferredFramesPerSecond = 30
        v.delegate = context.coordinator
        context.coordinator.attach(view: v)
        return v
    }

    func updateUIView(_ uiView: MTKView, context: Context) {
        context.coordinator.a = UIColor(a)
        context.coordinator.b = UIColor(b)
        context.coordinator.level = Float(level)
    }

    final class Coordinator: NSObject, MTKViewDelegate {
        var a: UIColor
        var b: UIColor
        var level: Float
        private var device: MTLDevice?
        private var queue: MTLCommandQueue?
        private var pipeline: MTLRenderPipelineState?
        private let start = CACurrentMediaTime()

        struct Uniforms {
            var time: Float
            var level: Float
            var ca: SIMD3<Float>
            var cb: SIMD3<Float>
        }

        init(a: Color, b: Color, level: Double) {
            self.a = UIColor(a)
            self.b = UIColor(b)
            self.level = Float(level)
            super.init()
            guard let dev = MTLCreateSystemDefaultDevice() else { return }
            device = dev
            queue = dev.makeCommandQueue()
            guard let lib = try? dev.makeLibrary(source: Self.shader, options: nil),
                  let vf = lib.makeFunction(name: "vs"),
                  let ff = lib.makeFunction(name: "fs") else { return }
            let desc = MTLRenderPipelineDescriptor()
            desc.vertexFunction = vf
            desc.fragmentFunction = ff
            desc.colorAttachments[0].pixelFormat = .bgra8Unorm
            desc.colorAttachments[0].isBlendingEnabled = true
            desc.colorAttachments[0].sourceRGBBlendFactor = .sourceAlpha
            desc.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
            desc.colorAttachments[0].sourceAlphaBlendFactor = .one
            desc.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
            pipeline = try? dev.makeRenderPipelineState(descriptor: desc)
        }

        func attach(view: MTKView) {
            if pipeline == nil { view.isPaused = true }
        }

        func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

        func draw(in view: MTKView) {
            guard let pipeline, let queue,
                  let drawable = view.currentDrawable,
                  let rpd = view.currentRenderPassDescriptor else { return }
            let t = Float(CACurrentMediaTime() - start)
            var u = Uniforms(time: t, level: level,
                            ca: Self.rgb(a), cb: Self.rgb(b))
            guard let buf = queue.makeCommandBuffer(),
                  let enc = buf.makeRenderCommandEncoder(descriptor: rpd) else { return }
            enc.setRenderPipelineState(pipeline)
            enc.setFragmentBytes(&u, length: MemoryLayout<Uniforms>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
            buf.present(drawable)
            buf.commit()
        }

        private static func rgb(_ c: UIColor) -> SIMD3<Float> {
            var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, al: CGFloat = 0
            c.getRed(&r, green: &g, blue: &b, alpha: &al)
            return SIMD3<Float>(Float(r), Float(g), Float(b))
        }

        static let shader = #"""
        #include <metal_stdlib>
        using namespace metal;

        struct VOut { float4 pos [[position]]; float2 uv; };

        vertex VOut vs(uint vid [[vertex_id]]) {
            const float2 p[3] = { float2(-1,-1), float2(3,-1), float2(-1,3) };
            VOut o;
            o.pos = float4(p[vid], 0.0, 1.0);
            o.uv = p[vid] * 0.5 + 0.5;
            return o;
        }

        struct U {
            float time;
            float level;
            float3 ca;
            float3 cb;
        };

        float hash21(float2 p) {
            p = fract(p * float2(123.34, 456.21));
            p += dot(p, p + 45.32);
            return fract(p.x * p.y);
        }

        float noise(float2 p) {
            float2 i = floor(p), f = fract(p);
            f = f*f*(3.0-2.0*f);
            float a = hash21(i);
            float b = hash21(i + float2(1,0));
            float c = hash21(i + float2(0,1));
            float d = hash21(i + float2(1,1));
            return mix(mix(a,b,f.x), mix(c,d,f.x), f.y);
        }

        float fbm(float2 p) {
            float v = 0.0, a = 0.5;
            float2x2 m = float2x2(1.6, 1.2, -1.2, 1.6);
            for (int i=0;i<5;i++) {
                v += a * noise(p);
                p = m * p;
                a *= 0.5;
            }
            return v;
        }

        float ridged(float2 p) {
            float n = fbm(p);
            return pow(1.0 - abs(2.0*n - 1.0), 2.4);
        }

        fragment float4 fs(VOut in [[stage_in]], constant U& u [[buffer(0)]]) {
            float2 q = in.uv * 2.0 - 1.0;
            const float R = 0.74;
            float r = length(q);
            float t = u.time * 0.035;

            // 球外柔辉光
            if (r > R) {
                float g = 1.0 - smoothstep(R, 1.20, r);
                float3 glow = mix(u.cb, u.ca, 0.5) * g * 0.30;
                return float4(glow, g * 0.26);
            }

            float z = sqrt(max(0.0, R*R - r*r)) / R;
            float3 n = normalize(float3(q / R, z));
            float ang = atan2(q.y, q.x);
            float radial = clamp(r / R, 0.0, 1.0);
            float innerMask = 1.0 - smoothstep(0.70, 1.0, radial);

            // 域扭曲流场：参考图是细丝絮，不是大块大陆云
            float2 p = q * 2.35;
            float2 warp = float2(fbm(p + float2(0.0, t)),
                                 fbm(p + float2(4.7, 1.3) - t));
            float n1 = fbm(p + 1.8*warp + t*0.5);
            float ridge1 = pow(1.0 - abs(2.0*fbm(p*1.35 + warp*1.6 - t*0.4) - 1.0), 5.0);
            float ridge2 = pow(1.0 - abs(2.0*fbm(p*2.60 - warp + t*0.3) - 1.0), 9.0);
            float silkMask = smoothstep(0.25, 0.78, n1) * innerMask;
            float veins = (ridge1*0.65 + ridge2*0.45) * silkMask;

            // 主题色只染一部分，始终保留玻璃本身的青蓝/紫
            float3 coolC = float3(0.38, 0.86, 1.0);
            float3 coolV = float3(0.58, 0.48, 1.0);
            float3 ca = mix(coolC, u.ca, 0.38);
            float3 cb = mix(coolV, u.cb, 0.42);

            float3 col = mix(float3(0.012, 0.022, 0.052), cb*0.30,
                             smoothstep(0.0, 0.95, radial));
            col += mix(cb, ca, n1) * 0.15 * innerMask;
            col += mix(ca, float3(0.82, 0.96, 1.0), 0.35) * veins * 1.25;

            // 很小的暖核，避免整片发棕
            float cd = length(q - float2(0.12, -0.03));
            col += float3(1.0, 0.80, 0.52) * exp(-cd*cd*46.0) * 0.42;

            // 球体下部压暗
            col *= 0.70 + 0.30 * smoothstep(-0.9, 0.55, q.y);

            // 虹彩菲涅尔边缘
            float fres = pow(1.0 - z, 2.4);
            float3 irid = 0.5 + 0.5*cos(ang*1.7 + fres*4.0 + float3(0.0, 2.1, 4.2));
            float3 rim = mix(float3(0.55, 0.84, 1.0), irid, 0.22);
            col += rim * fres * (0.72 + 0.35*smoothstep(-0.8, 0.8, n.y));

            // 左上柔光箱反射：大柔光 + 小核心，用指数衰减避免硬白斑
            float2 hp = q - float2(-0.28, 0.34);
            hp.x *= 1.7; hp.y *= 0.85;
            float hd = dot(hp, hp);
            col += float3(1.0) * exp(-hd*9.0) * 0.20;
            col += float3(1.0) * exp(-hd*38.0) * 0.38;

            // 右下环境反光
            float2 bp = q - float2(0.30, -0.40);
            bp.x *= 2.4;
            col += ca * exp(-dot(bp,bp)*16.0) * 0.15;

            // 零星小气泡的亮边
            float2 gp = q * 5.5;
            float2 gid = floor(gp);
            float2 gf = fract(gp);
            float gr = hash21(gid);
            if (gr > 0.70) {
                float2 dc = float2(hash21(gid + 1.7), hash21(gid + 3.1));
                float dd = length(gf - dc);
                float ring = 1.0 - smoothstep(0.0, 0.018, abs(dd - 0.085));
                col += float3(0.80, 0.95, 1.0) * ring * 0.26 * innerMask;
            }

            // 锐利玻璃口沿
            col += float3(0.75, 0.92, 1.0) * smoothstep(R-0.014, R, r) * 0.55;

            // ACES 风格压缩，防止高光死白
            col *= 1.12;
            col = clamp((col*(2.51*col + 0.03)) /
                        (col*(2.43*col + 0.59) + 0.14), 0.0, 1.0);
            col = pow(col, float3(1.0/2.2));
            return float4(col, 1.0);
        }
        """#
    }
}
