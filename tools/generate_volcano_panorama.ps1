Add-Type -AssemblyName System.Drawing
$source = @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;
public static class Panorama {
  static double Hash(int x,int y) { unchecked { uint n=(uint)(x*374761393+y*668265263);n=(n^(n>>13))*1274126177u;n^=n>>16;return(n&0x00ffffff)/16777215.0; } }
  static double Clamp01(double x){return Math.Max(0,Math.Min(1,x));}
  public static void Build(string sourcePath,string destinationPath) {
    const int w=4096,h=2048,band=96;using(var src=new Bitmap(sourcePath))using(var bmp=new Bitmap(w,h,PixelFormat.Format24bppRgb)){
      var sr=src.LockBits(new Rectangle(0,0,src.Width,src.Height),ImageLockMode.ReadOnly,PixelFormat.Format24bppRgb);var dr=bmp.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format24bppRgb);
      int sw=src.Width,sh=src.Height,ss=sr.Stride,ds=dr.Stride;byte[] input=new byte[ss*sh],output=new byte[ds*h];Marshal.Copy(sr.Scan0,input,0,input.Length);
      for(int y=0;y<h;y++){double v=(double)y/(h-1);double sourceV=Clamp01(v-.14*Math.Sin(2*Math.PI*v)/(2*Math.PI));double py=sourceV*(sh-1);int y0=(int)Math.Floor(py),y1=Math.Min(sh-1,y0+1);double fy=py-y0;
        for(int x=0;x<w;x++){double u=(double)x/w;double px=u*sw;int x0=((int)Math.Floor(px))%sw,x1=(x0+1)%sw;double fx=px-Math.Floor(px);int outp=y*ds+x*3;
          for(int c=0;c<3;c++){int c0=y0*ss+x0*3+c,c1=y0*ss+x1*3+c,c2=y1*ss+x0*3+c,c3=y1*ss+x1*3+c;double a=input[c0]*(1-fx)+input[c1]*fx,b=input[c2]*(1-fx)+input[c3]*fx;double value=a*(1-fy)+b*fy;
            int xl=(x0+sw-1)%sw,xr=(x0+1)%sw,yt=Math.Max(0,y0-1),yb=Math.Min(sh-1,y0+1);double center=input[y0*ss+x0*3+c];double laplace=center-(input[y0*ss+xl*3+c]+input[y0*ss+xr*3+c]+input[yt*ss+x0*3+c]+input[yb*ss+x0*3+c])*.25;value+=laplace*.22+(Hash(x,y)-.5)*2.0;output[outp+c]=(byte)Math.Max(0,Math.Min(255,(int)Math.Round(value)));
          }
        }
      }
      for(int y=0;y<h;y++){int row=y*ds;for(int x=0;x<band;x++){double t=(double)x/band;t=t*t*(3-2*t);int l=row+x*3,r=row+(w-1-x)*3;for(int c=0;c<3;c++){double edge=(output[row+c]+output[row+(w-1)*3+c])*.5;output[l+c]=(byte)Math.Round(edge*(1-t)+output[l+c]*t);output[r+c]=(byte)Math.Round(edge*(1-t)+output[r+c]*t);}}}
      Marshal.Copy(output,0,dr.Scan0,output.Length);bmp.UnlockBits(dr);src.UnlockBits(sr);bmp.Save(destinationPath,ImageFormat.Png);
    }
  }
}
'@
$runtimePath = Split-Path (Get-Command pwsh).Source
Add-Type -TypeDefinition $source -ReferencedAssemblies @((Join-Path $runtimePath 'System.Drawing.Common.dll'), (Join-Path $runtimePath 'System.Drawing.Primitives.dll'), (Join-Path $runtimePath 'System.Private.Windows.Core.dll'), (Join-Path $runtimePath 'System.Private.Windows.GdiPlus.dll'))
$projectPath = Split-Path $PSScriptRoot
[Panorama]::Build((Join-Path $projectPath 'assets\textures\volcano_infernal_v2.png'), (Join-Path $projectPath 'assets\textures\volcano_panorama_4k.png'))
