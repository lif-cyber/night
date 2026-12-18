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
        Ellipse()
            .stroke(
                LinearGradient(colors: [.clear, .white.opacity(0.5 * opacity),
                                        a.opacity(0.35 * opacity), .clear],
                               startPoint: .leading, endPoint: .trailing),
                lineWidth: 0.9)
            .frame(width: diameter * scale, height: diameter * scale * 0.42)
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
            float t = u.time * 0.05;

            // 球外：一层很柔的辉光
            if (r > R) {
                float g = 1.0 - smoothstep(R, 1.18, r);
                float3 glow = mix(u.cb, u.ca, 0.5) * g * 0.35;
                return float4(glow, g * 0.30);
            }

            float z = sqrt(max(0.0, R*R - r*r)) / R;
            float3 n = normalize(float3(q / R, z));

            // 域扭曲星云
            float2 p = q * 2.1;
            float2 warp = float2(fbm(p + float2(0.0, t)),
                                 fbm(p + float2(5.2, 1.3) - t));
            float base = fbm(p + 2.1*warp + t*0.6);
            float filaments = ridged(p*1.7 + warp*1.9 - t*0.8);
            float veins = smoothstep(0.55, 1.0, filaments);

            // 配色：深底 -> 主题双色 -> 暖核
            float3 deep = float3(0.012, 0.020, 0.045);
            float3 col = mix(deep, u.cb*0.55, smoothstep(0.25, 0.85, base));
            col = mix(col, u.ca*0.85, smoothstep(0.45, 0.95, base) * 0.7);
            float warm = 1.0 - smoothstep(0.15, 0.72, length(q - float2(0.10,-0.05)));
            col += float3(1.0, 0.82, 0.55) * warm * 0.55;
            col += mix(u.ca, float3(0.85,0.95,1.0), 0.4) * veins * 0.55;

            // 底部压暗，做出球体厚度
            col *= 0.72 + 0.28 * smoothstep(-0.9, 0.5, q.y);

            // 菲涅尔边缘光（上亮下暗，带一点暖边）
            float fres = pow(1.0 - z, 2.6);
            float topLight = smoothstep(-0.9, 0.8, n.y*0.7 - n.x*0.2);
            float3 rim = mix(u.cb, float3(0.85,0.97,1.0), topLight);
            rim = mix(rim, float3(1.0,0.80,0.55), smoothstep(0.2,0.9, q.x*0.8 - q.y*0.4)*0.35);
            col += rim * fres * (0.55 + 0.5*topLight);

            // 左上主镜面高光（小而锐）+ 大片柔光
            float3 L = normalize(float3(-0.45, 0.62, 0.75));
            float3 H = normalize(L + float3(0,0,1));
            float spec = pow(max(dot(n,H),0.0), 90.0);
            float broad = pow(max(dot(n,H),0.0), 10.0) * 0.18;
            float2 hp = q - float2(-0.30, 0.34);
            hp.x *= 1.7;
            float soft = 1.0 - smoothstep(0.0, 0.34, length(hp));
            col += float3(1.0) * (spec*1.4 + broad + soft*0.32);

            // 右下一点环境反光
            float2 bp = q - float2(0.34, -0.38);
            bp.y *= 2.2;
            col += u.ca * (1.0 - smoothstep(0.0, 0.22, length(bp))) * 0.22;

            // 玻璃边缘亮线
            float edge = smoothstep(R-0.012, R, r);
            col += float3(0.8,0.92,1.0) * edge * 0.5;

            float alpha = 1.0;
            return float4(col, alpha);
        }
        """#
    }
}
