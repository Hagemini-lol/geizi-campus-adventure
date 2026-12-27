using System;
using System.IO;
using System.Diagnostics;
using System.Drawing;
using System.Windows.Forms;
using System.Runtime.InteropServices;
using Microsoft.Web.WebView2.Core;
using Microsoft.Web.WebView2.WinForms;

// One owned window per encounter. No network listener or game-wide browser.
sealed class Table : Form {
  [DllImport("user32.dll")] static extern bool SetProcessDpiAwarenessContext(IntPtr mode);
  [DllImport("user32.dll")] static extern bool GetClientRect(IntPtr h, out Rectangle r);
  [DllImport("user32.dll")] static extern bool ClientToScreen(IntPtr h, ref Point p);
  [DllImport("user32.dll")] static extern bool IsIconic(IntPtr h);
  [DllImport("user32.dll")] static extern IntPtr SetWindowLongPtr(IntPtr h,int key,IntPtr value);
  readonly WebView2 web = new WebView2();
  readonly Timer monitor = new Timer { Interval=130 };
  readonly string session;
  readonly IntPtr owner;
  bool done;
  const string root="https://campus.invalid/";
  Table(string[] args) {
    session=Path.GetFullPath(args[0]);
    owner=new IntPtr(long.Parse(args[1]));
    FormBorderStyle=FormBorderStyle.None;
    ShowInTaskbar=false;
    StartPosition=FormStartPosition.Manual;
    BackColor=Color.FromArgb(16,20,23);
    web.Dock=DockStyle.Fill;
    web.DefaultBackgroundColor=BackColor;
    Controls.Add(web);
    Shown+=Boot;
    FormClosing+=(s,e)=>{if(!done) Save("{\"outcome\":\"cancelled\"}");};
    monitor.Tick+=(s,e)=>Fit();
    Fit();
  }
  void Fit() {
    Point p=Point.Empty;
    Rectangle r;
    if(owner==IntPtr.Zero){Bounds=new Rectangle(30,30,1152,680);return;}
    if(!GetClientRect(owner,out r)){ Close(); return; }
    if(IsIconic(owner))return;
    ClientToScreen(owner,ref p);
    if(r.Width>0 && r.Height>0) Bounds=new Rectangle(p,r.Size);
  }
  void Save(string data) {
    if(done)return;
    var path=Path.Combine(session,"result.json");
    File.WriteAllText(path+".tmp",data);
    File.Move(path+".tmp",path);
    done=true;
  }
  async void Boot(object sender,EventArgs e) {
    try {
      if(owner!=IntPtr.Zero) SetWindowLongPtr(Handle,-8,owner);
      monitor.Start();
      var env=await CoreWebView2Environment.CreateAsync(null,Path.Combine(Path.GetTempPath(),"GeiziCampusWeb"),new CoreWebView2EnvironmentOptions("--disable-background-networking --no-first-run"));
      await web.EnsureCoreWebView2Async(env);
      var core=web.CoreWebView2;
      core.Settings.AreDefaultContextMenusEnabled=false;
      core.Settings.AreDevToolsEnabled=false;
      core.Settings.IsZoomControlEnabled=false;
      core.Settings.AreBrowserAcceleratorKeysEnabled=false;
      core.SetVirtualHostNameToFolderMapping("campus.invalid",Directory.GetParent(Application.StartupPath).FullName,CoreWebView2HostResourceAccessKind.Deny);
      core.SetVirtualHostNameToFolderMapping("encounter.invalid",session,CoreWebView2HostResourceAccessKind.Allow);
      string models=Path.Combine(Directory.GetParent(Application.StartupPath).Parent.FullName,"model","local");
      if(Directory.Exists(models))core.SetVirtualHostNameToFolderMapping("models.invalid",models,CoreWebView2HostResourceAccessKind.Allow);
      core.NavigationStarting+=(s,a)=>{a.Cancel=!a.Uri.StartsWith(root);};
      core.NewWindowRequested+=(s,a)=>{a.Handled=true;};
      core.WebMessageReceived+=async (s,a)=>{
        if(a.Source!=root+"campus.html")return;
        string message=a.TryGetWebMessageAsString();
        if(message=="ready")core.PostWebMessageAsJson(File.ReadAllText(Path.Combine(session,"context.json")));
        else if(message=="capture") {
          using(var file=File.Create(Path.Combine(session,"table.png")))await core.CapturePreviewAsync(CoreWebView2CapturePreviewImageFormat.Png,file);
          core.PostWebMessageAsString("captured");
        } else if(message.StartsWith("{")){Save(message);Close();}
      };
      core.Navigate(root+"campus.html");
      Activate(); web.Focus();
    } catch(Exception ex) {
      File.WriteAllText(Path.Combine(session,"error.txt"),ex.ToString());
      Close();
    }
  }
  [STAThread] static void Main(string[] args) {
    if(args.Length!=2)return;
    SetProcessDpiAwarenessContext(new IntPtr(-4));
    Application.EnableVisualStyles();
    Application.Run(new Table(args));
  }
}
