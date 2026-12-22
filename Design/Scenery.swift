import AppKit

// Run from the project root. Every landscape is a stack of opaque silhouettes.
// The last foothill matches the app background, so the illustration has no seam.
let output = URL(fileURLWithPath: "Reset/Assets.xcassets")
let night = 0x0d0e13
typealias Point = (Double,Double)
func point(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x:x,y:y) }
func rgb(_ n: Int) -> CGColor {
    NSColor(srgbRed:CGFloat(n >> 16)/255,green:CGFloat((n >> 8) & 255)/255,
            blue:CGFloat(n & 255)/255,alpha:1).cgColor
}
func draw(_ key:String, _ width:Int, _ height:Int, _ body:(CGContext) -> Void) throws {
    let context = CGContext(data:nil,width:width,height:height,bitsPerComponent:8,bytesPerRow:width*4,
                            space:CGColorSpace(name:CGColorSpace.sRGB)!,bitmapInfo:CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.translateBy(x:0,y:CGFloat(height))
    context.scaleBy(x:CGFloat(width)/1000,y:-CGFloat(width)/1000)
    body(context)
    let folder = output.appendingPathComponent(key == "Icon" ? "AppIcon.appiconset" : key+".imageset")
    try FileManager.default.createDirectory(at:folder,withIntermediateDirectories:true)
    let bitmap = NSBitmapImageRep(cgImage:context.makeImage()!)
    let bitmapURL = folder.appendingPathComponent(key+".png")
    let data = bitmap.representation(using:.png,properties:[:])!
    if (try? Data(contentsOf:bitmapURL)) != data {try data.write(to:bitmapURL,options:.atomic)}
    if key != "Icon" {
        let json = #"{"images":[{"filename":"\#(key).png","idiom":"universal","scale":"3x"}],"info":{"author":"xcode","version":1}}"#
        let target = folder.appendingPathComponent("Contents.json")
        if (try? String(contentsOf:target,encoding:.utf8)) != json {
            try json.write(to:target,atomically:true,encoding:.utf8)
        }
    }
}

struct Palette {
    let name:String
    let sky, sun, far, mid, close, trees:Int
    let disc:(x:Double,y:Double,r:Double)
}
let scenes = [
    Palette(name:"Dusk", sky:0x322052,sun:0xcdaaff,far:0x879ddd,mid:0x516ca8,close:0x373752,trees:0x242337,disc:(345,274,162)),
    Palette(name:"Dawn", sky:0x60294f,sun:0xffdae7,far:0xf398ba,mid:0xad5184,close:0x673760,trees:0x3d2444,disc:(652,264,160)),
    Palette(name:"Noon", sky:0x164165,sun:0x9ff5ff,far:0x69c8ee,mid:0x3779b2,close:0x244d80,trees:0x162d50,disc:(287,216,97)),
    Palette(name:"Tarn", sky:0x0b403e,sun:0xb6ffdf,far:0x5bceb2,mid:0x259281,close:0x185963,trees:0x103d44,disc:(578,235,122)),
    Palette(name:"Ridge", sky:0x392761,sun:0xf7e3ff,far:0xac8cf6,mid:0x7462cd,close:0x433985,trees:0x2b2251,disc:(765,212,98)),
    Palette(name:"Coast", sky:0x1c285d,sun:0xc2d9ff,far:0x7399ed,mid:0x495db8,close:0x253b86,trees:0x192351,disc:(384,226,110)),
    Palette(name:"Grove", sky:0x233f36,sun:0xe4ffb3,far:0xa4db96,mid:0x5eaa81,close:0x236153,trees:0x113d39,disc:(257,246,128)),
    Palette(name:"BloomSky", sky:0x502553,sun:0xffc4f0,far:0xeb7ed3,mid:0xa248a1,close:0x62367b,trees:0x34224d,disc:(521,254,172))
]

final class Painter {
    let ctx:CGContext
    let p:Palette
    private var seed:UInt64
    init(_ ctx:CGContext, _ palette:Palette, seed:UInt64) {
        self.ctx=ctx
        p=palette
        self.seed=seed
    }
    func rand()->Double {
        seed = seed &* 6364136223846793005 &+ 1
        return Double(seed >> 32)/4294967296
    }
    func polygon(_ color:Int,_ vertices:[Point]) {
        ctx.beginPath()
        ctx.addLines(between:vertices.map(point))
        ctx.closePath()
        ctx.setFillColor(rgb(color))
        ctx.fillPath()
    }
    func disk(_ color:Int,_ x:Double,_ y:Double,_ r:Double) {
        ctx.setFillColor(rgb(color))
        ctx.fillEllipse(in:CGRect(x:x-r,y:y-r,width:r*2,height:r*2))
    }
    func band(_ color:Int,_ x:Double,_ y:Double,_ w:Double,_ h:Double) {
        ctx.setFillColor(rgb(color))
        ctx.fill(CGRect(x:x,y:y,width:w,height:h))
    }
    func birds(at x:Double,_ y:Double,_ count:Int = 3) {
        for i in 0..<count {
            let bx=x+Double(i)*28+rand()*10, by=y+sin(Double(i)*1.8)*22+rand()*8, s=7+rand()*6
            ctx.beginPath()
            ctx.move(to:point(bx-s,by-s*0.42))
            ctx.addQuadCurve(to:point(bx,by),control:point(bx-s*0.4,by-s*0.42))
            ctx.addQuadCurve(to:point(bx+s,by-s*0.76),control:point(bx+s*0.4,by-s*0.76))
            ctx.addQuadCurve(to:point(bx,by+s*0.32),control:point(bx+s*0.5,by-s*0.5))
            ctx.closePath()
            ctx.setFillColor(rgb(0x101225))
            ctx.fillPath()
        }
    }
    func starField() {
        for _ in 0..<115 {
            let x=rand()*1000, y=rand()*350
            let size=rand()
            disk(size>0.86 ? p.sun : p.far,x,y,0.38+size*size*1.42)
        }
    }
    // Midpoint displacement gives the ridgelines an irregular but repeatable edge.
    func ridge(_ values:[Double],_ color:Int,_ texture:Double = 0.65,forest:Double = 0) {
        var heights=values
        var step=1000/Double(values.count-1)
        while step>1.0 {
            var result=[Double]()
            for i in 0..<(heights.count-1) {
                result.append(heights[i])
                result.append((heights[i]+heights[i+1])/2+texture*(rand()-0.5)*pow(step,0.78))
            }
            result.append(heights.last!)
            heights=result
            step/=2
        }
        var outline:[Point]=[(-2,760)]
        for (i,y) in heights.enumerated() {
            let x=Double(i)*step
            outline.append((x,y))
            if forest>0 && rand()>0.47 {
                let h=rand()*rand()*forest
                outline.append((x+0.5,y-h))
                outline.append((x+2.1,y+1))
            }
        }
        outline.append((1002,760))
        polygon(color,outline)
    }
    func fir(_ x:Double,_ y:Double,_ h:Double,_ color:Int) {
        band(color,x-h*0.013,y-h*0.9,h*0.026,h*0.97)
        for i in 0..<11 {
            let t=Double(i)/11
            let w=(0.042+0.115*t)*h
            let top=y-h+h*0.75*t
            let end=top+h*(0.16+t*0.055)
            var tips:[Point] = [(x,top)]
            for k in 1...11 {
                let fraction=Double(k)/11
                tips.append((x-fraction*w*(0.86+rand()*0.27),top+(end-top)*fraction))
            }
            tips.append((x,end-0.037*h))
            for k in (1...11).reversed() {
                let fraction=Double(k)/11
                tips.append((x+fraction*w*(0.86+rand()*0.27),top+(end-top)*fraction))
            }
            polygon(color,tips)
        }
    }
    func woods(_ span:ClosedRange<Double>,base:Double,height:Double,count:Int,color:Int) {
        for _ in 0..<count {
            let x=span.lowerBound+(span.upperBound-span.lowerBound)*rand()
            let h=(0.33+0.67*rand())*height
            fir(x,base+rand()*12,h,color)
        }
    }
    func peak(_ x:Double,_ y:Double,_ width:Double,_ depth:Double) {
        func v(_ a:Double,_ b:Double)->Point {(x+a*width,y+b*depth)}
        polygon(p.mid,[v(-1,1),v(-0.58,0.51),v(-0.48,0.48),v(-0.19,0.13),v(0,0),v(0.43,0.47),v(0.54,0.48),v(1,1.1)])
        polygon(p.far,[v(-1,1),v(-0.58,0.51),v(-0.48,0.48),v(-0.19,0.13),v(0,0),v(-0.16,0.39),v(-0.11,0.34),v(-0.22,0.6),v(-0.43,0.7),v(-0.4,0.6)])
        polygon(p.sun,[v(-0.48,0.48),v(-0.19,0.13),v(0,0),v(0.26,0.28),v(0.16,0.22),v(0.21,0.35),v(0.06,0.21),v(-0.02,0.26),v(-0.04,0.16),v(-0.27,0.41),v(-0.2,0.26)])
        polygon(p.close,[v(0.2,0.43),v(0.48,0.61),v(0.78,0.93),v(0.45,0.78)])
    }
    func water(_ y:Double) {
        band(p.close,0,y,1000,700-y)
        for _ in 0..<70 {
            let x=rand()*1000, level=rand()
            band(level>0.48 ? p.trees:p.mid,x,y+level*113,4+rand()*57,0.8+rand()*1.5)
        }
        for _ in 0..<38 {
            let level=rand()
            let x=p.disc.x+(rand()-0.5)*(52+130*(1-level))
            band(level>0.5 ? p.far:p.sun,x-15,y+3+level*88,3+rand()*39,1+rand()*3)
        }
    }
    func paint(showDisc:Bool = true){
        band(p.sky,0,0,1000,700)
        starField()
        let d=p.disc
        if showDisc {disk(p.sun,d.x,d.y,d.r)}
        switch p.name {
        case "Dawn":
            birds(at:198,178,4)
            ridge([354,310,255,327,319,278,325,315,364,332,277],p.far,1.0)
            ridge([243,306,356,319,372,391,344,378,309,264,312],p.mid)
            ridge([250,309,373,394,382,410,422,397,356,333,339],p.close,forest:12)
            ridge([320,398,428,446,469,435,403,416,395,365,329],p.trees,0.4,forest:25)
            woods(880...1010,base:445,height:160,count:24,color:p.trees)
        case "Noon":
            birds(at:119,223)
            ridge([270,286,345,269,237,305,232,290,262,332,203],p.mid,1.1)
            peak(799,190,268,265)
            peak(539,117,282,308)
            ridge([227,349,329,389,368,393,355,325,302,254,230],p.close,0.9)
            ridge([355,361,417,394,458,421,437,398,379,395,337],p.trees,forest:21)
            woods(0...165,base:422,height:113,count:34,color:p.trees)
        case "Tarn":
            birds(at:211,196)
            ridge([235,198,258,239,282,257,297,261,221,242,197],p.far,0.72)
            ridge([198,260,290,279,332,310,328,297,269,240,168],p.mid,0.7)
            ridge([245,275,323,329,368,369,367,316,332,292,236],p.trees,0.45,forest:18)
            water(354)
            ridge([271,351,376,442,486,504,506,473,419,378,368],p.trees,0.23,forest:9)
            woods(5...100,base:361,height:215,count:12,color:p.trees)
            woods(815...1000,base:445,height:172,count:22,color:p.trees)
        case "Ridge":
            birds(at:108,169)
            ridge([289,242,315,281,301,276,337,311,284,214,250],p.mid,0.95)
            peak(209,233,324,242)
            peak(584,206,282,270)
            peak(395,89,329,317)
            ridge([254,295,329,403,389,378,367,314,355,309,249],p.close,0.9)
            ridge([261,363,390,418,445,457,409,398,365,321,309],p.trees,forest:15)
        case "Coast":
            if showDisc {disk(p.sky,d.x+48,d.y-40,d.r*0.855)}
            birds(at:650,212)
            ridge([236,269,310,344,378,343,299,326,256,242,199],p.mid,0.55)
            ridge([267,334,328,362,390,391,346,307,291,276,245],p.close)
            water(335)
            ridge([376,403,413,457,493,487,457,363,336,322,301],p.trees,0.54)
            // A small beacon on the headland.
            polygon(p.trees,[(779,346),(790,225),(811,225),(824,346)])
            band(p.trees,781,243,40,5)
            band(p.sun,793,231,15,12)
            polygon(p.trees,[(782,226),(801,209),(819,226)])
            band(p.trees,799,196,3,16)
            for y in [262.0,284.0,306.0] {band(p.far,798,y,5,8)}
            woods(901...1010,base:373,height:131,count:19,color:p.trees)
        case "Grove":
            birds(at:567,160,5)
            ridge([325,302,315,309,281,269,242,255,294,274,294],p.far,0.36)
            ridge([257,254,292,355,362,362,341,298,265,178,165],p.mid,0.36,forest:8)
            ridge([301,326,354,366,409,372,364,334,326,260,225],p.close,0.33,forest:26)
            ridge([353,352,380,415,431,451,416,343,321,287,274],p.trees,0.31,forest:26)
            woods(747...996,base:382,height:190,count:44,color:p.trees)
            fir(867,310,246,p.trees)
        case "BloomSky":
            birds(at:459,221)
            ridge([247,224,254,280,291,300,279,285,228,207,227],p.far)
            ridge([238,314,298,341,356,366,346,307,303,235,225],p.mid,0.75)
            // Narrow rock spires frame a bright valley.
            ridge([165,175,249,252,373,366,405,411,417,429,429,423,404,396,353,261,260,166,127],p.close,0.88)
            ridge([296,279,299,423,389,436,425,453,462,429,430,406,391,400,318,334,281],p.trees,0.85,forest:9)
        default:
            birds(at:649,208)
            ridge([320,283,239,300,317,330,247,317,253,294,266],p.far,0.96)
            ridge([225,291,326,341,410,355,390,326,311,237,202],p.mid,0.78)
            ridge([258,314,342,379,391,440,480,423,400,348,302],p.close,0.60)
            ridge([359,364,389,411,464,443,428,383,346,323,290],p.trees,0.58,forest:25)
        }
        let left=300+rand()*130, right=292+rand()*124
        ridge([left,409,446,469,497,514,511,485,469,420,right],0x151724,0.48,forest:27)
        if p.name == "Tarn" || p.name == "Grove" || p.name == "Noon" {
            woods(-10...135,base:472,height:202,count:19,color:0x151724)
            fir(49,452,255,0x151724)
        }
        ridge([440,488,522,555,594,610,573,548,525,447,403],night,0.42,forest:20)
        if p.name == "Dawn" || p.name == "Ridge" || p.name == "Coast" {
            woods(852...1020,base:515,height:173,count:22,color:night)
            fir(942,491,255,night)
        }
    }
}

try draw("BatterySky",1500,1050) { context in
    Painter(context,scenes[0],seed:886).paint(showDisc:false)
}

for (index, palette) in scenes.enumerated() {
    // The fixed mascot row occupies the upper sky on the setup screens.
    try draw("Setup"+palette.name,1500,1050) { context in
        solid(context,palette.sky)
        context.translateBy(x:0,y:118)
        context.scaleBy(x:1,y:0.70)
        Painter(context,palette,seed:886 + UInt64(index)*47).paint(showDisc:false)
    }
    try draw(palette.name,1500,1050) { context in
        Painter(context,palette,seed:886 + UInt64(index)*47).paint()
    }
}

func solid(_ ctx:CGContext,_ color:Int) {
    ctx.setFillColor(rgb(color))
    ctx.fill(CGRect(x:0,y:0,width:1000,height:1000))
}
try draw("Icon",1024,1024) { ctx in
    let ink = 0x201c33
    func box(_ color:Int,_ x:Double,_ y:Double,_ w:Double,_ h:Double,_ r:Double) {
        ctx.setFillColor(rgb(color))
        ctx.addPath(CGPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerWidth:r,cornerHeight:r,transform:nil))
        ctx.fillPath()
    }
    func sparkle(_ x:Double,_ y:Double,_ size:Double) {
        ctx.saveGState()
        ctx.translateBy(x:x,y:y)
        ctx.setFillColor(rgb(0xffffff))
        ctx.move(to:point(0,-size))
        for _ in 0..<4 {
            ctx.addQuadCurve(to:point(size,0),control:point(0,0))
            ctx.rotate(by:.pi/2)
        }
        ctx.fillPath()
        ctx.restoreGState()
    }
    solid(ctx,0x2e2547)
    sparkle(800,189,54)
    sparkle(182,824,37)
    ctx.translateBy(x:500,y:500)
    ctx.rotate(by:-0.10)
    ctx.translateBy(x:-500,y:-500)
    for x in [291.0,573] {
        box(ink,x,684,94,135,46)
        box(0xe9e6fc,x+12,700,70,105,35)
    }
    box(ink,760,399,119,192,40)
    box(0xd0cbe6,770,414,94,162,26)
    box(ink,109,257,712,506,147)
    box(0xc5bedf,125,278,680,466,132)
    box(0xffffff,125,260,680,458,132)
    box(0x95e8c7,157,292,616,394,103)
    box(0xffffff,231,322,110,18,9)
    box(0xffffff,359,322,18,18,9)
    for x in [342.0,588] {
        box(ink,x-33,404,66,110,33)
        box(0xffffff,x-18,420,20,20,10)
    }
    for x in [253.0,677] {box(0xff9eac,x-44,528,88,40,20)}
    ctx.setStrokeColor(rgb(ink))
    ctx.setLineWidth(24)
    ctx.setLineCap(.round)
    ctx.move(to:point(410,506))
    ctx.addQuadCurve(to:point(520,506),control:point(465,592))
    ctx.strokePath()
}
