param([string]$Vanilla, [string]$Out)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System; using System.Collections.Generic; using System.Drawing; using System.Drawing.Imaging; using System.IO; using System.Runtime.InteropServices;
public class Cv {
  public int W,H; public const int S=4; public double[] P; // premultiplied rgba at S x
  public Cv(int w,int h){W=w*S;H=h*S;P=new double[W*H*4];}
  public void Blend(int x,int y,double r,double g,double b,double a){ if(a<=0)return; int i=(y*W+x)*4; double k=1-a;
    P[i]=P[i]*k+r*a;P[i+1]=P[i+1]*k+g*a;P[i+2]=P[i+2]*k+b*a;P[i+3]=P[i+3]*k+a; }
  static double Cl(double v){return v<0?0:v>1?1:v;}
  // rounded rect in gui pixels; border 0.5 gui px drawn inside
  public void RR(double x0,double y0,double x1,double y1,double r,int fill,int line){
    double cx=(x0+x1)/2*S,cy=(y0+y1)/2*S,hx=(x1-x0)/2*S,hy=(y1-y0)/2*S,rr=Math.Min(r*S,Math.Min(hx,hy));
    for(int y=Math.Max(0,(int)(y0*S)-1);y<Math.Min(H,(int)(y1*S)+2);y++) for(int x=Math.Max(0,(int)(x0*S)-1);x<Math.Min(W,(int)(x1*S)+2);x++){
      double qx=Math.Abs(x+.5-cx)-hx+rr,qy=Math.Abs(y+.5-cy)-hy+rr;
      double d=Math.Sqrt(Math.Pow(Math.Max(qx,0),2)+Math.Pow(Math.Max(qy,0),2))+Math.Min(Math.Max(qx,qy),0)-rr;
      double o=Cl(.5-d),inn=Cl(.5-(d+2)); Px(x,y,fill,inn); Px(x,y,line,o-inn); Px(x,y,fill,0);
    }}
  void Px(int x,int y,int c,double k){ uint u=(uint)c; Blend(x,y,((u>>16)&255)/255.0,((u>>8)&255)/255.0,(u&255)/255.0,((u>>24)&255)/255.0*k); }
  public void Block(int gx,int gy,int c){ for(int y=0;y<S;y++)for(int x=0;x<S;x++)Px(gx*S+x,gy*S+y,c,1); }
  public void Save(string f){ Directory.CreateDirectory(Path.GetDirectoryName(f)); int[] d=new int[W*H];
    for(int i=0;i<d.Length;i++){ double a=P[i*4+3]; if(a<=0)continue; Func<double,int> q=v=>(int)Math.Round(Cl(v/a)*255); d[i]=((int)Math.Round(Cl(a)*255)<<24)|(q(P[i*4])<<16)|(q(P[i*4+1])<<8)|q(P[i*4+2]); }
    using(Bitmap b=new Bitmap(W,H,PixelFormat.Format32bppArgb)){ BitmapData l=b.LockBits(new Rectangle(0,0,W,H),ImageLockMode.WriteOnly,b.PixelFormat); Marshal.Copy(d,0,l.Scan0,d.Length); b.UnlockBits(l); b.Save(f,ImageFormat.Png);} }
}
public static class Glass {
  const int PANEL=unchecked((int)0xC414161C), PLINE=unchecked((int)0x66FFFFFF), SLOT=unchecked((int)0x17FFFFFF), SLINE=unchecked((int)0x38FFFFFF),
            DARK=unchecked((int)0x70000000), GLYPH=unchecked((int)0x8CFFFFFF);
  static int[] Load(string f,out int w,out int h){ using(Bitmap s=new Bitmap(f)){ w=s.Width;h=s.Height; int[] d=new int[w*h]; for(int y=0;y<h;y++)for(int x=0;x<w;x++)d[y*w+x]=s.GetPixel(x,y).ToArgb(); return d; } }
  class Comp{public int x0=9999,y0=9999,x1=-1,y1=-1;public List<int> px=new List<int>();public int BW{get{return x1-x0+1;}}public int BH{get{return y1-y0+1;}}public double Fill{get{return px.Count/(double)(BW*BH);}}}
  static List<Comp> Comps(bool[] m,int w,int h){ List<Comp> r=new List<Comp>(); bool[] v=new bool[m.Length]; Stack<int> st=new Stack<int>();
    for(int i=0;i<m.Length;i++){ if(!m[i]||v[i])continue; Comp c=new Comp(); v[i]=true; st.Push(i);
      while(st.Count>0){int p=st.Pop();int x=p%w,y=p/w;c.px.Add(p);c.x0=Math.Min(c.x0,x);c.x1=Math.Max(c.x1,x);c.y0=Math.Min(c.y0,y);c.y1=Math.Max(c.y1,y);
        if(x>0&&m[p-1]&&!v[p-1]){v[p-1]=true;st.Push(p-1);} if(x<w-1&&m[p+1]&&!v[p+1]){v[p+1]=true;st.Push(p+1);} if(y>0&&m[p-w]&&!v[p-w]){v[p-w]=true;st.Push(p-w);} if(y<h-1&&m[p+w]&&!v[p+w]){v[p+w]=true;st.Push(p+w);} }
      r.Add(c);} return r; }
  static bool[] Mask(int[] d,Func<int,bool> f){ bool[] m=new bool[d.Length]; for(int i=0;i<d.Length;i++)m[i]=f(d[i]); return m; }
  static int Sat(int v){ int r=(v>>16)&255,g=(v>>8)&255,b=v&255; return Math.Max(r,Math.Max(g,b))-Math.Min(r,Math.Min(g,b)); }
  static int A(int c){return (int)((uint)c>>24);}
  public static string Container(string src,string dst){ int w,h; int[] d=Load(src,out w,out h); Cv c=new Cv(w,h); int slots=0,glyph=0,kept=0;
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0),w,h)) if(p.BW>20&&p.BH>12) c.RR(p.x0,p.y0,p.x1+1,p.y1+1,6,PANEL,PLINE);
    bool[] used=new bool[d.Length];
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&(v&0xFFFFFF)==0x000000),w,h)) if(p.BW>=14&&p.BH>=10&&p.Fill>.6){ c.RR(p.x0-1,p.y0-1,p.x1+2,p.y1+2,3,DARK,SLINE); Use(used,p,w); }
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&(v&0xFFFFFF)==0x8B8B8B),w,h)){
      if(used[p.px[0]])continue;
      if((p.BW>=10&&p.BH>=10||p.BW>=5&&p.BH>=40)&&p.Fill>.7){ c.RR(p.x0-.5,p.y0-.5,p.x1+1.5,p.y1+1.5,3,SLOT,SLINE); Use(used,p,w); slots++; }
      else if(p.px.Count>=6){ HashSet<int> set=new HashSet<int>(p.px); foreach(int q in p.px){ bool ok=q%w+16<=w; for(int yy=0;yy<16&&ok;yy++)for(int xx=0;xx<16&&ok;xx++) ok=set.Contains(q+yy*w+xx); if(!ok)continue; int sx=q%w,sy=q/w; c.RR(sx-.5,sy-.5,sx+16.5,sy+16.5,3,SLOT,SLINE); slots++; for(int yy=0;yy<16;yy++)for(int xx=0;xx<16;xx++){set.Remove(q+yy*w+xx);used[q+yy*w+xx]=true;} } foreach(int i in set) c.Block(i%w,i/w,GLYPH); glyph++; } }
    string nm=Path.GetFileNameWithoutExtension(src); bool noIcons=nm=="anvil"||nm=="smithing"||nm=="recipe_book"||nm=="enchanting_table";
    foreach(Comp p in Comps(Mask(d,v=>A(v)>0&&Sat(v)>10),w,h)) if(p.BW>=18&&p.BH>=30&&p.Fill>.8){ c.RR(p.x0,p.y0,p.x1+1,p.y1+1,3,DARK,SLINE); Use(used,p,w); }
    for(int i=0;i<d.Length&&!noIcons;i++){ int v=d[i]; if(A(v)==0||used[i])continue; int r=(v>>16)&255,g=(v>>8)&255,b=v&255; if(Math.Max(r,Math.Max(g,b))-Math.Min(r,Math.Min(g,b))>10){ c.Block(i%w,i/w,v); kept++; } }
    c.Save(dst); return Path.GetFileName(src)+": slots "+slots+", glyphs "+glyph+", coloured px "+kept; }
  static void Use(bool[] u,Comp p,int w){ for(int y=p.y0;y<=p.y1;y++)for(int x=p.x0;x<=p.x1;x++)u[y*w+x]=true; }
  // pixels equal in the normal and highlighted sprite are the icon; the rest is button background
  public static void IconBox(string a,string b,string dst,int fill,int line){ int w,h; int[] p=Load(a,out w,out h),q=Load(b,out w,out h); Cv c=new Cv(w,h); c.RR(0,0,w,h,4,fill,line); for(int i=0;i<p.Length;i++) if(p[i]==q[i]&&A(p[i])>0&&!((p[i]&0xFFFFFF)==0xFFFFFF&&(i%w<2||i/w<2||i%w>=w-2||i/w>=h-2))) c.Block(i%w,i/w,p[i]); c.Save(dst); }
  public static void Tint(string a,string dst,int col){ int w,h; int[] p=Load(a,out w,out h); Cv c=new Cv(w,h); for(int i=0;i<p.Length;i++) if(A(p[i])>0) c.Block(i%w,i/w,col); c.Save(dst); }
  public static void Box(string dst,int w,int h,double x0,double y0,double x1,double y1,double r,int fill,int line){ Cv c=new Cv(w,h); c.RR(x0,y0,x1,y1,r,fill,line); c.Save(dst); }
}
'@
function C([string]$h) { [BitConverter]::ToInt32([BitConverter]::GetBytes([Convert]::ToUInt32($h, 16)), 0) }
$v = "$Vanilla\assets\minecraft\textures\gui"; $o = "$Out\assets\minecraft\textures\gui"
Get-ChildItem "$v\container" -Recurse -Filter *.png | Where-Object Name -ne 'gamemode_switcher.png' | ForEach-Object { [Glass]::Container($_.FullName, $o + $_.FullName.Substring($v.Length)) }
if (Test-Path "$v\recipe_book.png") { [Glass]::Container("$v\recipe_book.png", "$o\recipe_book.png") }
$sp = "$o\sprites\container"; $line = C '38FFFFFF'; $slot = C '17FFFFFF'; $blue = C 'E02B4BFF'; $bline = C '99A9B8FF'; $hov = C '38FFFFFF'; $panel = C 'C414161C'
foreach ($i in 1..7) {
  [Glass]::Box("$sp\creative_inventory\tab_top_unselected_$i.png", 26, 32, 1, 6, 25, 27, 5, $panel, $line)
  [Glass]::Box("$sp\creative_inventory\tab_top_selected_$i.png", 26, 32, 1, 6, 25, 27, 5, $blue, $bline)
  [Glass]::Box("$sp\creative_inventory\tab_bottom_unselected_$i.png", 26, 32, 1, 5, 25, 26, 5, $panel, $line)
  [Glass]::Box("$sp\creative_inventory\tab_bottom_selected_$i.png", 26, 32, 1, 5, 25, 26, 5, $blue, $bline)
}
foreach ($d in 'creative_inventory', 'loom', 'stonecutter') {
  [Glass]::Box("$sp\$d\scroller.png", 12, 15, 2, 0, 10, 15, 4, $blue, $bline)
  [Glass]::Box("$sp\$d\scroller_disabled.png", 12, 15, 2, 0, 10, 15, 4, $slot, $line)
}
[Glass]::Box("$sp\villager\scroller.png", 6, 27, 1, 0, 5, 27, 2, $blue, $bline)
[Glass]::Box("$sp\villager\scroller_disabled.png", 6, 27, 1, 0, 5, 27, 2, $slot, $line)
[Glass]::Box("$sp\slot.png", 18, 18, 0.5, 0.5, 17.5, 17.5, 3, $slot, $line)
[Glass]::Box("$sp\slot_highlight_back.png", 24, 24, 3.5, 3.5, 20.5, 20.5, 3, $hov, (C 'B0FFFFFF'))
[Glass]::Box("$sp\slot_highlight_front.png", 24, 24, 3.5, 3.5, 20.5, 20.5, 3, 0, 0)
foreach ($n in 'slot_highlight_back', 'slot_highlight_front') { Copy-Item "$v\sprites\container\$n.png.mcmeta" "$sp\$n.png.mcmeta" }
[Glass]::Box("$sp\anvil\text_field.png", 110, 16, 0, 0, 110, 16, 3, (C '70000000'), (C '99FFFFFF'))
[Glass]::Box("$sp\anvil\text_field_disabled.png", 110, 16, 0, 0, 110, 16, 3, $slot, $line)
[Glass]::Box("$sp\stonecutter\recipe.png", 16, 18, 0, 0, 16, 18, 3, $slot, $line)
[Glass]::Box("$sp\stonecutter\recipe_highlighted.png", 16, 18, 0, 0, 16, 18, 3, $hov, (C 'B0FFFFFF'))
[Glass]::Box("$sp\stonecutter\recipe_selected.png", 16, 18, 0, 0, 16, 18, 3, $blue, $bline)
[Glass]::Box("$sp\loom\pattern.png", 14, 14, 0, 0, 14, 14, 2, (C '60FFFFFF'), $line)
[Glass]::Box("$sp\loom\pattern_highlighted.png", 14, 14, 0, 0, 14, 14, 2, (C '90FFFFFF'), (C 'B0FFFFFF'))
[Glass]::Box("$sp\loom\pattern_selected.png", 14, 14, 0, 0, 14, 14, 2, $blue, $bline)
[Glass]::Box("$sp\beacon\button.png", 22, 22, 0, 0, 22, 22, 4, $slot, $line)
[Glass]::Box("$sp\beacon\button_disabled.png", 22, 22, 0, 0, 22, 22, 4, (C '50000000'), $line)
[Glass]::Box("$sp\beacon\button_highlighted.png", 22, 22, 0, 0, 22, 22, 4, $hov, (C 'B0FFFFFF'))
[Glass]::Box("$sp\beacon\button_selected.png", 22, 22, 0, 0, 22, 22, 4, $blue, $bline)
# Container titles are hard-coded #404040; lift exactly that colour so they stay readable on dark glass.
$enc = New-Object Text.UTF8Encoding($false)
foreach ($n in 'rendertype_text', 'rendertype_text_intensity') {
  $t = [IO.File]::ReadAllText("$Vanilla\assets\minecraft\shaders\core\$n.vsh")
  $old = 'vertexColor = Color * texelFetch(Sampler2, UV2 / 16, 0);'
  if (-not $t.Contains($old)) { throw "unexpected shader source: $n" }
  $new = "vec4 textColor = Color;`n    if (ivec3(round(Color.rgb * 255.0)) == ivec3(64)) textColor.rgb = vec3(0.92);`n    if (ivec3(round(Color.rgb * 255.0)) == ivec3(104, 94, 74)) textColor.rgb = vec3(0.85);`n    if (ivec3(round(Color.rgb * 255.0)) == ivec3(52, 47, 37)) textColor.rgb = vec3(0.45);`n    vertexColor = textColor * texelFetch(Sampler2, UV2 / 16, 0);"
  New-Item -ItemType Directory -Force "$Out\assets\minecraft\shaders\core" | Out-Null
  [IO.File]::WriteAllText("$Out\assets\minecraft\shaders\core\$n.vsh", $t.Replace($old, $new), $enc)
}
[IO.File]::WriteAllText("$Out\pack.mcmeta", '{"pack":{"description":"Dark glass inventory and container menus","min_format":75,"max_format":75}}', $enc)

$rb = "$o\sprites\recipe_book"; $rv = "$v\sprites\recipe_book"; $white = C 'B0FFFFFF'; $red = C '30FF5050'; $redl = C '80FF7070'; $green = C '5030C878'; $greenl = C '9960E0A0'
[Glass]::IconBox("$rv\button.png", "$rv\button_highlighted.png", "$rb\button.png", $slot, $line)
[Glass]::IconBox("$rv\button.png", "$rv\button_highlighted.png", "$rb\button_highlighted.png", $blue, $bline)
foreach ($p in 'filter', 'furnace_filter') {
  [Glass]::IconBox("$rv\${p}_disabled.png", "$rv\${p}_disabled_highlighted.png", "$rb\${p}_disabled.png", $slot, $line)
  [Glass]::IconBox("$rv\${p}_disabled.png", "$rv\${p}_disabled_highlighted.png", "$rb\${p}_disabled_highlighted.png", $hov, $white)
  [Glass]::IconBox("$rv\${p}_enabled.png", "$rv\${p}_enabled_highlighted.png", "$rb\${p}_enabled.png", $green, $greenl)
  [Glass]::IconBox("$rv\${p}_enabled.png", "$rv\${p}_enabled_highlighted.png", "$rb\${p}_enabled_highlighted.png", $green, $white)
}
foreach ($p in 'crafting_overlay', 'furnace_overlay') {
  [Glass]::Box("$rb\$p.png", 24, 24, 0, 0, 24, 24, 4, $slot, $line)
  [Glass]::Box("$rb\${p}_highlighted.png", 24, 24, 0, 0, 24, 24, 4, $blue, $bline)
  [Glass]::Box("$rb\${p}_disabled.png", 24, 24, 0, 0, 24, 24, 4, $red, $redl)
  [Glass]::Box("$rb\${p}_disabled_highlighted.png", 24, 24, 0, 0, 24, 24, 4, $red, $white)
}
foreach ($p in 'craftable', 'many_craftable') { [Glass]::Box("$rb\slot_$p.png", 25, 25, 0.5, 0.5, 24.5, 24.5, 4, $slot, $line) }
foreach ($p in 'uncraftable', 'many_uncraftable') { [Glass]::Box("$rb\slot_$p.png", 25, 25, 0.5, 0.5, 24.5, 24.5, 4, $red, $redl) }
foreach ($p in 'page_backward', 'page_forward') { [Glass]::Tint("$rv\$p.png", "$rb\$p.png", (C '8CFFFFFF')); [Glass]::Tint("$rv\$p.png", "$rb\${p}_highlighted.png", (C 'FFFFFFFF')) }
[Glass]::Box("$rb\tab.png", 35, 27, 1, 1, 31, 26, 5, $panel, $line)
[Glass]::Box("$rb\tab_selected.png", 35, 27, 1, 1, 31, 26, 5, $blue, $bline)
[Glass]::Box("$rb\overlay_recipe.png", 32, 32, 0, 0, 32, 32, 4, (C 'F0181A21'), (C '66FFFFFF'))
Copy-Item "$rv\overlay_recipe.png.mcmeta" "$rb\overlay_recipe.png.mcmeta"
# Enchanting table options and tooltips
[Glass]::Box("$sp\enchanting_table\enchantment_slot.png", 108, 19, 0, 0, 108, 19, 4, $slot, $line)
[Glass]::Box("$sp\enchanting_table\enchantment_slot_disabled.png", 108, 19, 0, 0, 108, 19, 4, (C '40000000'), (C '20FFFFFF'))
[Glass]::Box("$sp\enchanting_table\enchantment_slot_highlighted.png", 108, 19, 0, 0, 108, 19, 4, $blue, $bline)
$tt = "$o\sprites\tooltip"
[Glass]::Box("$tt\background.png", 100, 100, 8, 8, 92, 92, 4, (C 'E814161C'), (C '66FFFFFF'))
[Glass]::Box("$tt\frame.png", 100, 100, 8, 8, 92, 92, 4, 0, 0)
$meta = '{"gui":{"scaling":{"type":"nine_slice","width":100,"height":100,"border":13,"stretch_inner":true}}}'
foreach ($n in 'background', 'frame') { [IO.File]::WriteAllText("$tt\$n.png.mcmeta", $meta, $enc) }