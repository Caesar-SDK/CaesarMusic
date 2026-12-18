# Regenerate the checked-in icon from vector distances. No Internet or Python.
# Run on Windows: pwsh -File tools/make-icon.ps1 [-Preview]
[CmdletBinding()]
param([switch]$Preview)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
if (-not ('Caesar.MusicGlass' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
namespace Caesar {
    public static class MusicGlass {
        struct RGB {
            public double r,g,b;
            public RGB(double r,double g,double b){this.r=r;this.g=g;this.b=b;}
            public RGB Mix(RGB c,double f){
                f=Sat(f);
                return new RGB(r+(c.r-r)*f,g+(c.g-g)*f,b+(c.b-b)*f);
            }
        }
        static readonly RGB white=new RGB(255,255,255), silver=new RGB(226,235,239),
            graphite=new RGB(27,37,43), charcoal=new RGB(9,15,20);
        static readonly double[] heights={.212,.37,.614,.348,.50,.23};
        static double Sat(double t){return Math.Max(0,Math.Min(1,t));}
        static double Gauss(double d,double sigma){double t=d/sigma;return Math.Exp(-.5*t*t);}
        static double Sqr(double f){return f*f;}
        static double Face(double x,double y){
            // Continuous-curvature squircle.
            return .456-Math.Pow(Sqr(Sqr(x))+Sqr(Sqr(y)),.25);
        }
        struct Pixel {
            double r,g,b,a;
            public void Over(RGB c,double alpha) {
                alpha=Sat(alpha);
                double keep=1-alpha;
                r=c.r*alpha+r*keep;g=c.g*alpha+g*keep;b=c.b*alpha+b*keep;
                a=alpha+a*keep;
            }
            public RGB Result(out double alpha){
                alpha=a;
                return a>0?new RGB(r/a,g/a,b/a):new RGB(0,0,0);
            }
        }
        static RGB Sample(double x,double y,int side,out double a){
            double d=Face(x,y);
            double tiny=Sat((44-side)/28.0);
            Pixel p=new Pixel();
            if(d<0){
                p.Over(charcoal,.19*Gauss(Face(x-.001,y-.013),.012+.003*tiny));
                return p.Result(out a);
            }
            double angle=Math.Atan2(y,x);
            double upper=Sat(.52+.48*Math.Cos(angle+2.22));
            double lower=Sat(.50+.50*Math.Cos(angle-.68));
            double bevelScale=1+.44*tiny;
            // The face is genuine near-zero-alpha glass; only the optical
            // bevel, directional reflections and signal bars carry opacity.
            p.Over(silver,.028);
            p.Over(white,.070*Gauss(y+.28+.22*x+.65*Sqr(x+.10),.043)*Gauss(x+.19,.23));
            p.Over(graphite,Gauss(d-.017*bevelScale,.011*bevelScale)*(.39+.28*lower));
            p.Over(white,Gauss(d-.005*bevelScale,.0068*bevelScale)*(.31+.57*upper));
            p.Over(silver,Gauss(d-.042*bevelScale,.016*bevelScale)*(.13+.52*upper*upper+.26*lower*lower));
            p.Over(white,Gauss(d-.060*bevelScale,.0055*bevelScale)*(.12+.44*lower*lower*lower));
            double step=side<=20?.125:.117;
            int i=(int)Math.Round(x/step+2.5);
            if(i<0||i>=heights.Length)return p.Result(out a);
            double cx=(i-2.5)*step;
            if(side<=32)cx=(Math.Round(cx*side-.5)+.5)/side;
            double w=.026+.011*tiny;
            double h=heights[i]*.5;
            double tx=x-cx;
            double ty=Math.Max(0,Math.Abs(y)-h+w);
            double b=w-Math.Sqrt(tx*tx+ty*ty);
            double cast=w-Math.Sqrt(Sqr(tx-.005)+Sqr(Math.Max(0,Math.Abs(y-.010)-h+w)));
            p.Over(charcoal,(.55+.21*tiny)*Gauss(Math.Max(0,-cast),.008+.007*tiny));
            if(b>=0){
                RGB crystal=white.Mix(silver,.18+.35*Sat(.5+tx/(2*w)));
                p.Over(crystal,.66+.16*tiny);
                p.Over(white,.41*Gauss(tx+.34*w,.007)+.16*Gauss(b-.002,.004));
            }
            return p.Result(out a);
        }
        public static byte[] Pixels(int n){
            int ss=n<=48?8:n<=128?5:3;
            byte[] pixels=new byte[n*n*4];
            for(int y=0;y<n;++y) for(int x=0;x<n;++x){
                double a=0,r=0,g=0,b=0;
                for(int j=0;j<ss;++j)for(int i=0;i<ss;++i){
                    double alpha;
                    RGB c=Sample((x+(i+.5)/ss)/n-.5,(y+(j+.5)/ss)/n-.5,n,out alpha);
                    alpha=Sat(alpha);
                    a+=alpha;r+=alpha*c.r;g+=alpha*c.g;b+=alpha*c.b;
                }
                if(a<.001)continue;
                int p=(x+y*n)*4;
                pixels[p]=(byte)Math.Round(b/a);pixels[p+1]=(byte)Math.Round(g/a);
                pixels[p+2]=(byte)Math.Round(r/a);pixels[p+3]=(byte)Math.Round(255*a/(ss*ss));
            }
            return pixels;
        }
    }
}
'@
}

function Render-Glass([int]$size) {
    $format=[Drawing.Imaging.PixelFormat]::Format32bppArgb
    $image=[Drawing.Bitmap]::new($size,$size,$format)
    $data=$image.LockBits([Drawing.Rectangle]::new(0,0,$size,$size),[Drawing.Imaging.ImageLockMode]::WriteOnly,$format)
    try {
        $pixels=[Caesar.MusicGlass]::Pixels($size)
        [Runtime.InteropServices.Marshal]::Copy($pixels,0,$data.Scan0,$pixels.Length)
    } finally { $image.UnlockBits($data) }
    return $image
}

$root=Split-Path $PSScriptRoot
$dest=[IO.Path]::Combine($root,'assets','CaesarMusic.ico')
[IO.Directory]::CreateDirectory((Split-Path $dest))|Out-Null
# Include 28, 35, 42, 49 and 56px for the 28 DIP sidebar mark at 100-200% DPI.
$sizes=@(16,20,24,28,32,35,40,42,48,49,56,64,72,80,96,128,256)
$images=@{}
$stream=[IO.MemoryStream]::new()
$writer=[IO.BinaryWriter]::new($stream)
try {
    $writer.Write([uint16]0);$writer.Write([uint16]1);$writer.Write([uint16]$sizes.Count)
    $offset=6+16*$sizes.Count
    foreach ($size in $sizes) {
        $image=Render-Glass $size
        $png=[IO.MemoryStream]::new()
        try {
            $image.Save($png,[Drawing.Imaging.ImageFormat]::Png)
            $images[$size]=$png.ToArray()
        } finally { $png.Dispose();$image.Dispose() }
        $writer.Write([byte]($size%256));$writer.Write([byte]($size%256))
        $writer.Write([uint16]0);$writer.Write([uint16]1);$writer.Write([uint16]32)
        $writer.Write([uint32]$images[$size].Length);$writer.Write([uint32]$offset)
        $offset+=$images[$size].Length
    }
    foreach ($size in $sizes) { $writer.Write([byte[]]$images[$size]) }
    $writer.Flush()
    [IO.File]::WriteAllBytes($dest,$stream.ToArray())
} finally { $writer.Dispose();$stream.Dispose() }
Write-Output $dest

if ($Preview) {
    $dir=[IO.Path]::Combine($root,'build','visual')
    [IO.Directory]::CreateDirectory($dir)|Out-Null
    $sheet=[Drawing.Bitmap]::new(900,600)
    $g=[Drawing.Graphics]::FromImage($sheet)
    try {
        $g.Clear([Drawing.Color]::FromArgb(22,28,42))
        $g.FillRectangle([Drawing.Brushes]::WhiteSmoke,0,300,900,300)
        $x=20
        foreach ($size in @(256,128,96,64,48,42,35,28,24,20,16)) {
            $png=[IO.MemoryStream]::new([byte[]]$images[$size])
            $img=[Drawing.Image]::FromStream($png)
            try {
                foreach ($y in @(150,450)) { $g.DrawImageUnscaled($img,[int]$x,[int]($y-$size/2)) }
            } finally { $img.Dispose();$png.Dispose() }
            $x+=$size+11
        }
        $sheet.Save((Join-Path $dir 'music-icon.png'),[Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose();$sheet.Dispose() }
}