# ============================================
#  工作搭子 · 桌面挂件
#  每秒都在赚钱的小挂件（WPF / PowerShell）
# ============================================
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

$script:AppDir = Split-Path -Parent $MyInvocation.MyCommand.Definition
if (-not $script:AppDir) { $script:AppDir = (Get-Location).Path }
$script:CfgPath = Join-Path $script:AppDir 'config.json'
$script:LogPath = Join-Path $script:AppDir 'error.log'

# 单实例
$script:MtxCreated = $false
$script:Mtx = [System.Threading.Mutex]::new($true, 'Local\GongZuoDaZi_5A7C', [ref]$script:MtxCreated)
if (-not $script:MtxCreated) { exit }

# ---------- 成就清单（价格, 名字） ----------
$script:Perks = @(
    @{ p = 1;     n = '一瓶矿泉水' },
    @{ p = 3;     n = '一瓶快乐水' },
    @{ p = 6;     n = '一根烤肠' },
    @{ p = 9;     n = '一份早餐' },
    @{ p = 13;    n = '一杯咖啡' },
    @{ p = 18;    n = '一碗牛肉面' },
    @{ p = 25;    n = '一份猪脚饭' },
    @{ p = 32;    n = '一杯星巴克' },
    @{ p = 40;    n = '一份炸鸡' },
    @{ p = 52;    n = '一张电影票' },
    @{ p = 65;    n = '一次理发' },
    @{ p = 80;    n = '一顿小火锅' },
    @{ p = 99;    n = '一本好书' },
    @{ p = 120;   n = '一顿烤肉' },
    @{ p = 150;   n = '一双拖鞋' },
    @{ p = 188;   n = '一顿海底捞' },
    @{ p = 220;   n = '一件T恤' },
    @{ p = 268;   n = '一次按摩' },
    @{ p = 320;   n = '一副墨镜' },
    @{ p = 388;   n = '一双运动鞋' },
    @{ p = 460;   n = '一顿日料' },
    @{ p = 540;   n = '一个机械键盘' },
    @{ p = 640;   n = '一台小家电' },
    @{ p = 760;   n = '一双球鞋' },
    @{ p = 900;   n = '一次短途旅行' },
    @{ p = 1080;  n = '一台Switch' },
    @{ p = 1280;  n = '一部新手机' },
    @{ p = 1680;  n = '一张机票' },
    @{ p = 2080;  n = '一台笔记本' },
    @{ p = 2880;  n = '一部iPhone' }
)

$script:Quotes = @(
    '每一秒都在偷偷进账',
    '摸鱼也是带薪的快乐',
    '今天也在认真搬砖',
    '钱在长，慢慢来',
    '累了就抬头看看窗外',
    '你比昨天更有钱了'
)

# ---------- 尺寸档位 ----------
$script:Sizes = @{
    mini  = @{ w = 254; h = 158 }
    mid   = @{ w = 332; h = 492 }
    large = @{ w = 404; h = 518 }
}
$script:SettingsBox = @{ w = 340; h = 742 }

# ---------------- 配置 ----------------
function New-DefaultCfg {
    [pscustomobject]@{
        monthSalary   = 0.0
        workDays      = 22
        workStart     = '09:00'
        workEnd       = '18:00'
        lunchStart    = '12:00'
        lunchEnd      = '13:00'
        deductLunch   = $true
        weekendPay    = $true
        topMost       = $true
        autoStart     = $false
        size          = 'mid'
        sizePrev      = 'mid'
        theme         = 'orange'
        themeCustom   = '#FF9AAE'
        glass         = 'solid'
        blurBg        = $true
        bgImage       = ''
        cardOpacity   = 1.0
        restDays      = @()
        reminders     = @(
            [pscustomobject]@{ name = '喝水'; min = 45; on = $true }
            [pscustomobject]@{ name = '起来活动'; min = 60; on = $true }
        )
        city          = '潮州'
        lat           = 23.6569
        lon           = 116.6226
        geoCity       = ''
        hireDate      = ''
        totalBase     = 0.0
        lastDate      = ''
        lastDayAmount = 0.0
        x             = -1.0
        y             = -1.0
    }
}

function Load-Cfg {
    $d = New-DefaultCfg
    $src = $null
    $script:FirstRun = -not (Test-Path -LiteralPath $script:CfgPath)
    foreach ($p in @($script:CfgPath, ($script:CfgPath + '.bak'))) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        try {
            $j = Get-Content -LiteralPath $p -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $j -and $j.PSObject.Properties.Name -contains 'monthSalary') { $src = $j; break }
        } catch { }
    }
    if ($null -ne $src) {
        foreach ($pr in $d.PSObject.Properties) {
            if ($src.PSObject.Properties.Name -contains $pr.Name) { $pr.Value = $src.($pr.Name) }
        }
        # 老版本配置里没有 reminders，就用喝水和起身拼一份
        if (-not ($src.PSObject.Properties.Name -contains 'reminders')) {
            $old = @()
            if ($src.PSObject.Properties.Name -contains 'drinkOn') {
                if ([bool]$src.drinkOn) { $old += [pscustomobject]@{ name = '喝水'; min = [double]$src.drinkMin; on = $true } }
            }
            if ($src.PSObject.Properties.Name -contains 'standOn') {
                if ([bool]$src.standOn) { $old += [pscustomobject]@{ name = '起来活动'; min = [double]$src.standMin; on = $true } }
            }
            if ($old.Count -gt 0) { $d.reminders = $old }
        }
    }
    $fix = @()
    foreach ($r in @($d.reminders)) {
        if ($null -eq $r) { continue }
        $n = [string]$r.name
        if ([string]::IsNullOrWhiteSpace($n)) { $n = '休息一下' }
        $m = 30.0
        try { $m = [double]$r.min } catch { $m = 30.0 }
        if ($m -lt 1) { $m = 1 }
        if ($m -gt 600) { $m = 600 }
        $fix += [pscustomobject]@{ name = $n; min = $m; on = [bool]$r.on }
    }
    if ($fix.Count -eq 0) { $fix = @([pscustomobject]@{ name = '喝水'; min = 45.0; on = $true }) }
    if ($fix.Count -gt 6) { $fix = @($fix[0..5]) }
    $d.reminders = $fix
    # 老配置里的柔光 / 液态，统一归到玻璃
    if ([string]$d.glass -eq 'soft' -or [string]$d.glass -eq 'liquid') { $d.glass = 'frost' }
    return $d
}

function Save-Cfg {
    try {
        if ($script:Win -ne $null -and $script:Win.IsLoaded -and $null -eq $script:BoxAnim) {
            $script:Cfg.x = [double]$script:Win.Left
            $script:Cfg.y = [double]$script:Win.Top
        }
        $o = [ordered]@{
            monthSalary   = [double]$script:Cfg.monthSalary
            workDays      = [double]$script:Cfg.workDays
            workStart     = [string]$script:Cfg.workStart
            workEnd       = [string]$script:Cfg.workEnd
            lunchStart    = [string]$script:Cfg.lunchStart
            lunchEnd      = [string]$script:Cfg.lunchEnd
            deductLunch   = [bool]$script:Cfg.deductLunch
            weekendPay    = [bool]$script:Cfg.weekendPay
            topMost       = [bool]$script:Cfg.topMost
            autoStart     = [bool]$script:Cfg.autoStart
            size          = [string]$script:Cfg.size
            sizePrev      = [string]$script:Cfg.sizePrev
            theme         = [string]$script:Cfg.theme
            themeCustom   = [string]$script:Cfg.themeCustom
            glass         = [string]$script:Cfg.glass
            blurBg        = [bool]$script:Cfg.blurBg
            bgImage       = [string]$script:Cfg.bgImage
            cardOpacity   = [double]$script:Cfg.cardOpacity
            restDays      = @($script:Cfg.restDays)
            reminders     = @(foreach ($r in $script:Cfg.reminders) {
                [ordered]@{ name = [string]$r.name; min = [double]$r.min; on = [bool]$r.on }
            })
            hireDate      = [string]$script:Cfg.hireDate
            totalBase     = [double]$script:Cfg.totalBase
            lastDate      = [string]$script:Cfg.lastDate
            lastDayAmount = [double]$script:Cfg.lastDayAmount
            x             = [double]$script:Cfg.x
            y             = [double]$script:Cfg.y
        }
        $txt = $o | ConvertTo-Json
        $tmp = $script:CfgPath + '.tmp'
        [System.IO.File]::WriteAllText($tmp, $txt, (New-Object System.Text.UTF8Encoding($false)))
        if (Test-Path -LiteralPath $script:CfgPath) {
            try { Copy-Item -LiteralPath $script:CfgPath -Destination ($script:CfgPath + '.bak') -Force } catch { }
        }
        Move-Item -LiteralPath $tmp -Destination $script:CfgPath -Force
    } catch { }
}

# ---------------- 计算 ----------------
function Get-Plan($c) {
    $ws = [TimeSpan]::Zero; $we = [TimeSpan]::Zero
    $ls = [TimeSpan]::Zero; $le = [TimeSpan]::Zero
    if (-not [TimeSpan]::TryParse([string]$c.workStart, [ref]$ws)) { $ws = [TimeSpan]::FromHours(9) }
    if (-not [TimeSpan]::TryParse([string]$c.workEnd,   [ref]$we)) { $we = [TimeSpan]::FromHours(18) }
    if (-not [TimeSpan]::TryParse([string]$c.lunchStart,[ref]$ls)) { $ls = [TimeSpan]::FromHours(12) }
    if (-not [TimeSpan]::TryParse([string]$c.lunchEnd,  [ref]$le)) { $le = [TimeSpan]::FromHours(13) }
    $lunchH = 0.0
    if ($c.deductLunch) {
        $lunchH = ($le - $ls).TotalHours
        if ($lunchH -lt 0) { $lunchH = 0 }
    }
    $hours = ($we - $ws).TotalHours - $lunchH
    if ($hours -le 0.25) { $hours = 8.0 }
    $days = [double]$c.workDays
    if ($days -le 0) { $days = 21.75 }
    $dayPay = [double]$c.monthSalary / $days
    [pscustomobject]@{
        ws      = $ws
        we      = $we
        ls      = $ls
        le      = $le
        lunchH  = $lunchH
        hours   = $hours
        dayPay  = $dayPay
        hourPay = $dayPay / $hours
        minPay  = $dayPay / $hours / 60
        secPay  = $dayPay / $hours / 3600
    }
}

function Get-WorkedHours($plan, $now, $c) {
    $t = $now.TimeOfDay
    if ($t -lt $plan.ws) { return 0.0 }
    if ($t -ge $plan.we) { return [double]$plan.hours }
    $h = ($t - $plan.ws).TotalHours
    if ($c.deductLunch -and $t -gt $plan.ls) {
        $cut = ($t - $plan.ls).TotalHours
        if ($cut -gt $plan.lunchH) { $cut = $plan.lunchH }
        if ($cut -lt 0) { $cut = 0 }
        $h = $h - $cut
    }
    if ($h -lt 0) { $h = 0 }
    if ($h -gt $plan.hours) { $h = $plan.hours }
    return $h
}

# 某天是否被标记成休息日（不固定休息时手动点）
function Test-RestDay([datetime]$d) {
    $k = $d.ToString('yyyy-MM-dd')
    foreach ($x in @($script:Cfg.restDays)) {
        if ([string]$x -eq $k) { return $true }
    }
    return $false
}

# 从入职日到今天，累计该拿的钱（不含今天正在涨的部分）
function Get-Accrued {
    $c = $script:Cfg
    $now = Get-Date
    $key = $now.ToString('yyyy-MM-dd') + '|' + [string]$c.hireDate + '|' + [string]$c.monthSalary + '|' + [string]$c.workDays + '|' + [string]$c.weekendPay + '|' + (@($c.restDays) -join ',')
    if ($null -ne $script:AccCache -and [string]$script:AccCache.key -eq $key) { return $script:AccCache }

    $p = $script:Plan
    $hd = [datetime]::MinValue
    if (-not [datetime]::TryParse([string]$c.hireDate, [ref]$hd)) { $hd = $now.Date }
    $start = $hd.Date
    $today = $now.Date
    if ($start -gt $today) { $start = $today }
    $monthFirst = Get-Date -Year $today.Year -Month $today.Month -Day 1 -Hour 0 -Minute 0 -Second 0

    $past = 0.0
    $pastMonth = 0.0
    $d = $start
    while ($d -lt $today) {
        if (Test-RestDay $d) { $d = $d.AddDays(1); continue }
        $wd = ($d.DayOfWeek -eq [System.DayOfWeek]::Saturday -or $d.DayOfWeek -eq [System.DayOfWeek]::Sunday)
        if ($c.weekendPay -or (-not $wd)) {
            $past += $p.dayPay
            if ($d -ge $monthFirst) { $pastMonth += $p.dayPay }
        }
        $d = $d.AddDays(1)
    }

    $script:AccCache = [pscustomobject]@{
        key       = $key
        past      = $past
        pastMonth = $pastMonth
        hireDays  = ($today - $start).Days + 1
        startText = $start.ToString('yyyy年M月d日')
    }
    return $script:AccCache
}

function Fmt($v, $d) {
    if ($v -lt 0) { $v = 0 }
    if ($d -le 0) { return ([double]$v).ToString('#,##0', [System.Globalization.CultureInfo]::InvariantCulture) }
    $pat = '#,##0.' + ('0' * $d)
    return ([double]$v).ToString($pat, [System.Globalization.CultureInfo]::InvariantCulture)
}

function FmtSpan($s) {
    if ($s.TotalSeconds -lt 0) { $s = [TimeSpan]::Zero }
    $h = [int][math]::Floor($s.TotalHours)
    return ('{0:00}:{1:00}:{2:00}' -f $h, $s.Minutes, $s.Seconds)
}

function FmtMoney($v) {
    if ($v -ge 10000) {
        $w = [double]$v / 10000.0
        if ($w -ge 100) { return ([math]::Round($w)).ToString('#,##0', [System.Globalization.CultureInfo]::InvariantCulture) + '万' }
        $s = $w.ToString('0.0', [System.Globalization.CultureInfo]::InvariantCulture).TrimEnd('0').TrimEnd('.')
        return $s + '万'
    }
    return Fmt $v 0
}

# ---------------- 开机自启 ----------------
function Set-AutoStart([bool]$on) {
    try {
        $startup = [Environment]::GetFolderPath('Startup')
        $lnk = Join-Path $startup '工作搭子.lnk'
        if ($on) {
            $vbs = Join-Path $script:AppDir '启动工作搭子.vbs'
            if (-not (Test-Path -LiteralPath $vbs)) { return $false }
            $wsh = New-Object -ComObject WScript.Shell
            $sc = $wsh.CreateShortcut($lnk)
            $sc.TargetPath = $vbs
            $sc.WorkingDirectory = $script:AppDir
            $sc.Description = '工作搭子 · 桌面挂件'
            $sc.Save()
        } else {
            if (Test-Path -LiteralPath $lnk) { Remove-Item -LiteralPath $lnk -Force }
        }
        return $true
    } catch { return $false }
}

# ---------------- 界面 ----------------
$xamlText = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="工作搭子" Width="332" Height="592"
        WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True"
        Background="Transparent" Topmost="True" ShowInTaskbar="False"
        WindowStartupLocation="Manual" UseLayoutRounding="True"
        FontFamily="Microsoft YaHei UI, Segoe UI" FontSize="12">
  <Window.Resources>
    <LinearGradientBrush x:Key="CardBg" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#FFFCF8" Offset="0"/>
      <GradientStop Color="#FFF6EC" Offset="1"/>
    </LinearGradientBrush>
    <LinearGradientBrush x:Key="BarFillBg" StartPoint="0,0" EndPoint="1,0">
      <GradientStop Color="#FFC392" Offset="0"/>
      <GradientStop Color="#FF8259" Offset="1"/>
    </LinearGradientBrush>
    <SolidColorBrush x:Key="Accent" Color="#FF8259"/>
    <SolidColorBrush x:Key="AccentSoft" Color="#FF8A62"/>
    <SolidColorBrush x:Key="AccentDeep" Color="#C4784F"/>
    <SolidColorBrush x:Key="AccentPale" Color="#CB9C7E"/>
    <SolidColorBrush x:Key="TintCard" Color="#FFF3E8"/>
    <SolidColorBrush x:Key="PerkBg" Color="#F2FAF6"/>
    <SolidColorBrush x:Key="PerkLabel" Color="#8FAF9F"/>
    <SolidColorBrush x:Key="PerkTitle" Color="#3C5A4C"/>
    <SolidColorBrush x:Key="PerkSub" Color="#9DBAAB"/>
    <LinearGradientBrush x:Key="AccentGrad" StartPoint="0.1,0" EndPoint="0.85,1">
      <GradientStop Color="#FFC9A8" Offset="0"/>
      <GradientStop Color="#FF8D6B" Offset="1"/>
    </LinearGradientBrush>
    <Style x:Key="ShadowCard" TargetType="Border">
      <Setter Property="CornerRadius" Value="26"/>
      <Setter Property="BorderBrush" Value="#FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Background" Value="{StaticResource CardBg}"/>
      <Setter Property="Effect">
        <Setter.Value>
          <DropShadowEffect BlurRadius="24" ShadowDepth="3" Direction="270" Color="#4A3520" Opacity="0.20"/>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SliderFill" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton">
            <Border Background="{DynamicResource Accent}" CornerRadius="3" Height="6" VerticalAlignment="Center"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SliderEmpty" TargetType="RepeatButton">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton">
            <Border Background="Transparent" Height="6"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="SliderKnob" TargetType="Thumb">
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Grid Width="14" Height="14">
              <Ellipse Fill="#FFFFFF" Stroke="#EADCCB" StrokeThickness="1"/>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="ThinSlider" TargetType="Slider">
      <Setter Property="Height" Value="20"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Slider">
            <Grid Height="20" VerticalAlignment="Center">
              <Border Height="6" CornerRadius="3" Background="#F2E8DD" VerticalAlignment="Center"/>
              <Track x:Name="PART_Track" VerticalAlignment="Center">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Command="Slider.DecreaseLarge" Style="{StaticResource SliderFill}"/>
                </Track.DecreaseRepeatButton>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Command="Slider.IncreaseLarge" Style="{StaticResource SliderEmpty}"/>
                </Track.IncreaseRepeatButton>
                <Track.Thumb>
                  <Thumb Style="{StaticResource SliderKnob}"/>
                </Track.Thumb>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="FieldBox" TargetType="TextBox">
      <Setter Property="Height" Value="30"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Padding" Value="8,0"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Foreground" Value="#4A3F38"/>
      <Setter Property="CaretBrush" Value="#FF8259"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="Bd" CornerRadius="10" Background="#FFFFFF" BorderBrush="#EDE3D8" BorderThickness="1">
              <ScrollViewer x:Name="PART_ContentHost" Margin="8,0" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#F3D9C6"/>
              </Trigger>
              <Trigger Property="IsFocused" Value="True">
                <Setter TargetName="Bd" Property="BorderBrush" Value="#FF9F76"/>
                <Setter TargetName="Bd" Property="Background" Value="#FFFDFB"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="Lbl" TargetType="TextBlock">
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="Foreground" Value="#B3A79E"/>
      <Setter Property="Margin" Value="2,0,0,3"/>
    </Style>
    <Style x:Key="Chk" TargetType="CheckBox">
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Foreground" Value="#7A6B60"/>
      <Setter Property="Margin" Value="0,0,0,8"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <StackPanel Orientation="Horizontal" Background="Transparent">
              <Border x:Name="Box" Width="15" Height="15" CornerRadius="5" Background="#FFFFFF"
                      BorderBrush="#E3D6C8" BorderThickness="1" VerticalAlignment="Center">
                <TextBlock x:Name="Tick" Text="✓" FontSize="9.5" Foreground="#FFFFFF"
                           HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Collapsed" Margin="0,-1,0,0"/>
              </Border>
              <ContentPresenter Margin="7,0,0,0" VerticalAlignment="Center"/>
            </StackPanel>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="Box" Property="Background" Value="#FF9A72"/>
                <Setter TargetName="Box" Property="BorderBrush" Value="#FF9A72"/>
                <Setter TargetName="Tick" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="Box" Property="BorderBrush" Value="#FFB08C"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="IconBtn" TargetType="Border">
      <Setter Property="Width" Value="26"/>
      <Setter Property="Height" Value="26"/>
      <Setter Property="CornerRadius" Value="13"/>
      <Setter Property="Background" Value="#F7EEE5"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Style.Triggers>
        <Trigger Property="IsMouseOver" Value="True">
          <Setter Property="Background" Value="#F0E0D2"/>
        </Trigger>
      </Style.Triggers>
    </Style>
    <Style x:Key="IconGlyph" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Foreground" Value="#9A8877"/>
      <Setter Property="HorizontalAlignment" Value="Center"/>
      <Setter Property="VerticalAlignment" Value="Center"/>
    </Style>
  </Window.Resources>

  <Grid Margin="12">
    <!-- ============ 标准卡片 ============ -->
    <Border x:Name="Card" Style="{StaticResource ShadowCard}">
      <Grid>
        <!-- 玻璃质感装饰层（不挡点击） -->
        <Border x:Name="GlassTop" CornerRadius="26" IsHitTestVisible="False" Visibility="Collapsed">
          <Border.Background>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0.25,1">
              <GradientStop Color="#52FFFFFF" Offset="0"/>
              <GradientStop Color="#1FFFFFFF" Offset="0.4"/>
              <GradientStop Color="#00FFFFFF" Offset="1"/>
            </LinearGradientBrush>
          </Border.Background>
        </Border>
        <Border x:Name="GlassBand" CornerRadius="26" IsHitTestVisible="False" Visibility="Collapsed">
          <Border.Background>
            <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
              <GradientStop Color="#00FFFFFF" Offset="0"/>
              <GradientStop Color="#5CFFFFFF" Offset="0.3"/>
              <GradientStop Color="#14FFFFFF" Offset="0.52"/>
              <GradientStop Color="#00FFFFFF" Offset="0.72"/>
            </LinearGradientBrush>
          </Border.Background>
        </Border>
        <Border x:Name="GlassFoot" CornerRadius="26" IsHitTestVisible="False" Visibility="Collapsed"
                VerticalAlignment="Bottom" Height="95">
          <Border.Background>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#00FFFFFF" Offset="0"/>
              <GradientStop Color="#21000000" Offset="1"/>
            </LinearGradientBrush>
          </Border.Background>
        </Border>

      <StackPanel Margin="18,14,18,16">
        <!-- 头部 -->
        <Grid x:Name="DragArea" Height="42" Background="Transparent">
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <Grid x:Name="MascotHost" Width="40" Height="40" VerticalAlignment="Center" Background="Transparent" Cursor="Hand">
              <Grid.RenderTransform>
                <TranslateTransform x:Name="MascotShift" X="0" Y="0"/>
              </Grid.RenderTransform>
              <Canvas Width="40" Height="40">
                <Ellipse Canvas.Left="0" Canvas.Top="0" Width="40" Height="40" Fill="{DynamicResource AccentGrad}"/>
                <Ellipse Canvas.Left="5" Canvas.Top="4" Width="20" Height="14" Fill="#2EFFFFFF"/>
                <Ellipse x:Name="EyeL" Canvas.Left="12" Canvas.Top="16" Width="5" Height="6" Fill="#4C3A31">
                  <Ellipse.RenderTransform>
                    <ScaleTransform x:Name="EyeLScale" ScaleX="1" ScaleY="1" CenterX="2.5" CenterY="3"/>
                  </Ellipse.RenderTransform>
                </Ellipse>
                <Ellipse x:Name="EyeR" Canvas.Left="23" Canvas.Top="16" Width="5" Height="6" Fill="#4C3A31">
                  <Ellipse.RenderTransform>
                    <ScaleTransform x:Name="EyeRScale" ScaleX="1" ScaleY="1" CenterX="2.5" CenterY="3"/>
                  </Ellipse.RenderTransform>
                </Ellipse>
                <Ellipse Canvas.Left="7" Canvas.Top="24" Width="7" Height="4" Fill="#FF9C86" Opacity="0.7"/>
                <Ellipse Canvas.Left="26" Canvas.Top="24" Width="7" Height="4" Fill="#FF9C86" Opacity="0.7"/>
                <Path Stroke="#4C3A31" StrokeThickness="1.4" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                      Data="M 16,25 Q 20,29.5 24,25"/>
              </Canvas>
            </Grid>
            <StackPanel Margin="10,0,0,0" VerticalAlignment="Center">
              <TextBlock Text="工作搭子" FontSize="15" FontWeight="SemiBold" Foreground="#2F2A26"/>
              <TextBlock x:Name="TxtSub" Text="每一秒都在偷偷进账" FontSize="10" Foreground="#B3A79E" Margin="0,2,0,0"/>
            </StackPanel>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
            <Border x:Name="BtnSettings" Style="{StaticResource IconBtn}" Margin="0,0,7,0">
              <TextBlock Style="{StaticResource IconGlyph}" Text="&#xE713;"/>
            </Border>
            <Border x:Name="BtnClose" Style="{StaticResource IconBtn}">
              <TextBlock Style="{StaticResource IconGlyph}" Text="&#xE711;"/>
            </Border>
          </StackPanel>

          <!-- 灵动岛（提醒时从中间展开） -->
          <Border x:Name="Island" Visibility="Collapsed" Width="30" Height="12"
                  CornerRadius="18" Background="#2C2620"
                  HorizontalAlignment="Center" VerticalAlignment="Center">
            <Grid x:Name="IslandInner" Opacity="0">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Border x:Name="IslandGlyphHost" Grid.Column="0" Width="20" Height="20" CornerRadius="10" Background="#FF8259"
                      VerticalAlignment="Center" Margin="8,0,0,0">
                <TextBlock x:Name="IslandGlyph" Text="水" FontSize="10" Foreground="#FFFFFF"
                           HorizontalAlignment="Center" VerticalAlignment="Center"/>
              </Border>
              <TextBlock x:Name="IslandText" Grid.Column="1" Text="" FontSize="11" Foreground="#F6EFE7"
                         VerticalAlignment="Center" TextAlignment="Center" Margin="8,0,6,0"/>
              <Border x:Name="IslandBtn" Grid.Column="2" CornerRadius="10" Background="#4A423A" Padding="9,3" Margin="0,0,8,0" Cursor="Hand" VerticalAlignment="Center">
                <TextBlock x:Name="IslandBtnText" Text="好啦" FontSize="10" Foreground="#FFFFFF"/>
              </Border>
            </Grid>
          </Border>
        </Grid>

        <!-- 日期 / 入职天数 -->
        <StackPanel Orientation="Horizontal" Margin="2,8,2,0">
          <TextBlock x:Name="TxtDate" Text="1月1日 周一" FontSize="10.5" Foreground="#B3A79E"/>
          <TextBlock x:Name="TxtHire" Text="" FontSize="10.5" Foreground="{DynamicResource AccentPale}" Margin="7,0,0,0"/>
        </StackPanel>

        <!-- 今日已赚 -->
        <StackPanel Margin="0,10,0,0">
          <TextBlock Text="今日已赚" FontSize="10.5" Foreground="#B3A79E" Margin="2,0,0,1"/>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Bottom">
            <TextBlock Text="¥" FontSize="20" FontWeight="SemiBold" Foreground="{DynamicResource AccentSoft}" VerticalAlignment="Bottom" Margin="0,0,4,8"/>
            <TextBlock x:Name="TxtToday" Text="0.000" FontSize="40" FontWeight="Bold"
                       FontFamily="Bahnschrift, Segoe UI" Foreground="#2F2A26"/>
          </StackPanel>
        </StackPanel>

        <!-- 本月 / 累计 -->
        <Grid Margin="2,7,2,0">
          <TextBlock x:Name="TxtMonth" Text="本月 ¥0" FontSize="10.5" Foreground="#B3A79E" HorizontalAlignment="Left"/>
          <TextBlock x:Name="TxtTotal" Text="累计 ¥0" FontSize="10.5" Foreground="{DynamicResource AccentDeep}" HorizontalAlignment="Right" FontWeight="SemiBold"/>
        </Grid>

        <!-- 薪资拆解 -->
        <UniformGrid Columns="3" Margin="0,14,0,0">
          <Border Background="{DynamicResource TintCard}" CornerRadius="14" Padding="10,7" Margin="0,0,5,0">
            <StackPanel>
              <TextBlock Text="时薪" FontSize="10" Foreground="#B3A79E"/>
              <TextBlock x:Name="TxtHour" Text="¥0" FontSize="12.5" FontWeight="SemiBold" Foreground="#5C4F46" Margin="0,1,0,0"/>
            </StackPanel>
          </Border>
          <Border Background="{DynamicResource TintCard}" CornerRadius="14" Padding="10,7" Margin="2.5,0">
            <StackPanel>
              <TextBlock Text="分薪" FontSize="10" Foreground="#B3A79E"/>
              <TextBlock x:Name="TxtMin" Text="¥0" FontSize="12.5" FontWeight="SemiBold" Foreground="#5C4F46" Margin="0,1,0,0"/>
            </StackPanel>
          </Border>
          <Border Background="{DynamicResource TintCard}" CornerRadius="14" Padding="10,7" Margin="5,0,0,0">
            <StackPanel>
              <TextBlock Text="秒薪" FontSize="10" Foreground="#B3A79E"/>
              <TextBlock x:Name="TxtSec" Text="¥0" FontSize="12.5" FontWeight="SemiBold" Foreground="#5C4F46" Margin="0,1,0,0"/>
            </StackPanel>
          </Border>
        </UniformGrid>

        <!-- 进度条 -->
        <Grid Margin="2,15,2,0">
          <Grid x:Name="BarTrack" Height="9" VerticalAlignment="Top">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="0.0001*"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Border Grid.ColumnSpan="2" Background="#F2E8DD" CornerRadius="4.5"/>
            <Border x:Name="BarFill" Grid.Column="0" CornerRadius="4.5" Background="{DynamicResource BarFillBg}"/>
          </Grid>
          <Grid Margin="0,28,0,0">
            <TextBlock x:Name="TxtStart" Text="09:00 上班" FontSize="10" Foreground="#B3A79E" HorizontalAlignment="Left"/>
            <TextBlock x:Name="TxtPct" Text="共 8 小时" FontSize="10" Foreground="#A08F82" HorizontalAlignment="Center"/>
            <TextBlock x:Name="TxtEnd" Text="18:00 下班" FontSize="10" Foreground="#B3A79E" HorizontalAlignment="Right"/>
          </Grid>
        </Grid>

        <!-- 下班倒计时 -->
        <Border Background="{DynamicResource TintCard}" CornerRadius="18" Padding="14,10" Margin="0,18,0,0">
          <Grid>
            <StackPanel>
              <TextBlock x:Name="TxtCdLabel" Text="距离下班" FontSize="10.5" Foreground="{DynamicResource AccentDeep}"/>
              <TextBlock x:Name="TxtCountdown" Text="00:00:00" FontSize="24" FontWeight="Bold"
                         FontFamily="Bahnschrift, Segoe UI" Foreground="#3B2E25" Margin="0,1,0,0"/>
            </StackPanel>
            <TextBlock x:Name="TxtCdHint" Text="今日进度 0%" FontSize="10.5" Foreground="{DynamicResource AccentDeep}"
                       HorizontalAlignment="Right" VerticalAlignment="Center"/>
          </Grid>
        </Border>

        <!-- 成就 -->
        <Border Background="{DynamicResource PerkBg}" CornerRadius="18" Padding="14,10" Margin="0,10,0,0">
          <StackPanel>
            <Grid>
              <TextBlock Text="今日已赚到" FontSize="10.5" Foreground="{DynamicResource PerkLabel}"/>
              <TextBlock x:Name="TxtPerkCount" Text="0 / 30" FontSize="10" Foreground="{DynamicResource PerkSub}" HorizontalAlignment="Right"/>
            </Grid>
            <TextBlock x:Name="TxtPerk" Text="还没开张，再等等…" FontSize="15" FontWeight="SemiBold"
                       Foreground="{DynamicResource PerkTitle}" Margin="0,3,0,0"/>
            <TextBlock x:Name="TxtNext" Text="再赚 ¥1.00 解锁 一瓶矿泉水" FontSize="10.5" Foreground="{DynamicResource PerkSub}" Margin="0,3,0,0"/>
          </StackPanel>
        </Border>
      </StackPanel>
      </Grid>
    </Border>

    <!-- ============ 迷你卡片 ============ -->
    <Border x:Name="MiniCard" Style="{StaticResource ShadowCard}" CornerRadius="22" Visibility="Collapsed">
      <Grid>
        <Border x:Name="MiniGlassTop" CornerRadius="22" IsHitTestVisible="False" Visibility="Collapsed">
          <Border.Background>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0.4,1">
              <GradientStop Color="#4DFFFFFF" Offset="0"/>
              <GradientStop Color="#12FFFFFF" Offset="0.55"/>
              <GradientStop Color="#00FFFFFF" Offset="1"/>
            </LinearGradientBrush>
          </Border.Background>
        </Border>
      <StackPanel Margin="14,10,14,11">
        <Grid x:Name="MiniDrag" Height="24" Background="Transparent">
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <Grid Width="22" Height="22" VerticalAlignment="Center">
              <Canvas Width="22" Height="22">
                <Ellipse Canvas.Left="0" Canvas.Top="0" Width="22" Height="22" Fill="{DynamicResource AccentGrad}"/>
                <Ellipse Canvas.Left="6.5" Canvas.Top="9" Width="3" Height="3.4" Fill="#4C3A31"/>
                <Ellipse Canvas.Left="12.5" Canvas.Top="9" Width="3" Height="3.4" Fill="#4C3A31"/>
                <Path Stroke="#4C3A31" StrokeThickness="1" StrokeStartLineCap="Round" StrokeEndLineCap="Round"
                      Data="M 8.6,14 Q 11,16.2 13.4,14"/>
              </Canvas>
            </Grid>
            <TextBlock Text="今日已赚" FontSize="9.5" Foreground="#B3A79E" Margin="10,0,0,0" VerticalAlignment="Center"/>
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
            <Border x:Name="MiniSettings" Width="22" Height="22" CornerRadius="11" Background="#F7EEE5" Cursor="Hand">
              <TextBlock Style="{StaticResource IconGlyph}" FontSize="9" Text="&#xE713;"/>
            </Border>
            <Border x:Name="MiniClose" Width="22" Height="22" CornerRadius="11" Background="#F7EEE5" Margin="6,0,0,0" Cursor="Hand">
              <TextBlock Style="{StaticResource IconGlyph}" FontSize="9" Text="&#xE711;"/>
            </Border>
          </StackPanel>

          <!-- 迷你档的灵动岛 -->
          <Border x:Name="MiniIsland" Visibility="Collapsed" Width="26" Height="10"
                  CornerRadius="12" Background="#2C2620"
                  HorizontalAlignment="Center" VerticalAlignment="Center">
            <Grid x:Name="MiniIslandInner" Opacity="0">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <TextBlock x:Name="MiniIslandText" Grid.Column="0" Text="" FontSize="9.5" Foreground="#F6EFE7"
                         VerticalAlignment="Center" TextAlignment="Center" Margin="9,0,6,0"/>
              <Border x:Name="MiniIslandBtn" Grid.Column="1" CornerRadius="8" Background="#4A423A" Padding="7,2" Margin="0,0,7,0" Cursor="Hand" VerticalAlignment="Center">
                <TextBlock x:Name="MiniIslandBtnText" Text="好啦" FontSize="9" Foreground="#FFFFFF"/>
              </Border>
            </Grid>
          </Border>
        </Grid>

        <TextBlock x:Name="MiniToday" Text="¥0.000" FontSize="29" FontWeight="Bold"
                   FontFamily="Bahnschrift, Segoe UI" Foreground="#2F2A26" Margin="1,5,0,0"/>

        <Grid Margin="1,5,1,0">
          <TextBlock x:Name="MiniCdLabel" Text="距离下班" FontSize="9.5" Foreground="#B3A79E" VerticalAlignment="Center"/>
          <TextBlock x:Name="MiniCd" Text="00:00:00" FontSize="13" FontWeight="SemiBold"
                     FontFamily="Bahnschrift, Segoe UI" Foreground="{DynamicResource AccentDeep}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
        </Grid>

        <Grid x:Name="MiniBarTrack" Height="6" Margin="1,9,1,0">
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="0.0001*"/>
            <ColumnDefinition Width="*"/>
          </Grid.ColumnDefinitions>
          <Border Grid.ColumnSpan="2" Background="#F2E8DD" CornerRadius="3"/>
          <Border x:Name="MiniBarFill" Grid.Column="0" CornerRadius="3" Background="{DynamicResource BarFillBg}"/>
        </Grid>
      </StackPanel>
      </Grid>
    </Border>

    <!-- ============ 设置面板 ============ -->
    <Border x:Name="SettingsPanel" CornerRadius="24" Background="#FFFCF8" Visibility="Collapsed">
      <Border.Effect>
        <DropShadowEffect BlurRadius="16" ShadowDepth="0" Color="#4A3520" Opacity="0.12"/>
      </Border.Effect>
      <Grid Margin="18,14,18,14">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>
        <Grid Grid.Row="0">
          <TextBlock Text="设置" FontSize="13.5" FontWeight="SemiBold" Foreground="#2F2A26" VerticalAlignment="Center"/>
          <Border x:Name="BtnSettingsClose" Style="{StaticResource IconBtn}" Width="24" Height="24" CornerRadius="12" HorizontalAlignment="Right">
            <TextBlock Style="{StaticResource IconGlyph}" FontSize="10" Text="&#xE711;"/>
          </Border>
        </Grid>

        <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" Margin="0,12,0,0">
        <StackPanel Margin="0,0,2,0">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="10"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <StackPanel Grid.Row="0" Grid.Column="0">
              <TextBlock Style="{StaticResource Lbl}" Text="月薪（元）"/>
              <TextBox x:Name="TSalary" Style="{StaticResource FieldBox}"/>
            </StackPanel>
            <StackPanel Grid.Row="0" Grid.Column="2">
              <TextBlock Style="{StaticResource Lbl}" Text="每月工作日"/>
              <TextBox x:Name="TDays" Style="{StaticResource FieldBox}"/>
            </StackPanel>
            <StackPanel Grid.Row="1" Grid.Column="0" Margin="0,9,0,0">
              <TextBlock Style="{StaticResource Lbl}" Text="上班时间"/>
              <TextBox x:Name="TStart" Style="{StaticResource FieldBox}"/>
            </StackPanel>
            <StackPanel Grid.Row="1" Grid.Column="2" Margin="0,9,0,0">
              <TextBlock Style="{StaticResource Lbl}" Text="下班时间"/>
              <TextBox x:Name="TEnd" Style="{StaticResource FieldBox}"/>
            </StackPanel>
            <StackPanel Grid.Row="2" Grid.Column="0" Margin="0,9,0,0">
              <TextBlock Style="{StaticResource Lbl}" Text="午休开始"/>
              <TextBox x:Name="TLunchS" Style="{StaticResource FieldBox}"/>
            </StackPanel>
            <StackPanel Grid.Row="2" Grid.Column="2" Margin="0,9,0,0">
              <TextBlock Style="{StaticResource Lbl}" Text="午休结束"/>
              <TextBox x:Name="TLunchE" Style="{StaticResource FieldBox}"/>
            </StackPanel>
          </Grid>

          <StackPanel Orientation="Horizontal" Margin="2,11,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="入职日期" VerticalAlignment="Center" Margin="0,0,0,0"/>
            <TextBox x:Name="THire" Style="{StaticResource FieldBox}" Width="110" Height="26" Margin="8,0,0,0" FontSize="11.5"/>
            <TextBlock Text="从这天开始算累计" FontSize="10" Foreground="#BCAA9C" VerticalAlignment="Center" Margin="9,0,0,0"/>
          </StackPanel>

          <Grid Margin="2,11,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="休息日" VerticalAlignment="Top" Margin="0,7,0,0"/>
            <StackPanel Margin="52,0,0,0">
              <StackPanel Orientation="Horizontal">
                <DatePicker x:Name="DpRest" Width="126" Height="26" FontSize="11" SelectedDateFormat="Short"
                            Background="#FFFFFF" BorderBrush="#EEE3D8"/>
                <Border x:Name="BtnAddRest" CornerRadius="13" Background="{DynamicResource Accent}" Padding="12,5"
                        Margin="7,0,0,0" Cursor="Hand" VerticalAlignment="Center">
                  <TextBlock Text="记上" FontSize="11" Foreground="#FFFFFF"/>
                </Border>
              </StackPanel>
              <WrapPanel x:Name="RestChips" Margin="0,8,0,0"/>
              <TextBlock Text="选好日期点「记上」，那天不算上班，也不进累计" FontSize="9.5"
                         Foreground="#BCAA9C" Margin="1,6,0,0"/>
            </StackPanel>
          </Grid>

          <Grid Margin="2,12,2,0">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="60"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <TextBlock Grid.Column="0" Style="{StaticResource Lbl}" Text="定时提醒" VerticalAlignment="Top" Margin="0,5,0,0"/>
            <StackPanel Grid.Column="1">
              <StackPanel x:Name="RemindList"/>
              <Border x:Name="BtnAddRemind" HorizontalAlignment="Left" CornerRadius="9" Background="#F4EAE0" Padding="10,4" Cursor="Hand" Margin="0,3,0,0">
                <TextBlock Text="+ 再加一个" FontSize="10.5" Foreground="#9C8B7D"/>
              </Border>
              <TextBlock Text="只在上班时间弹，点胶囊上的按钮就算完成" FontSize="9.5"
                         Foreground="#BCAA9C" Margin="1,7,0,0" TextWrapping="Wrap"/>
            </StackPanel>
          </Grid>

          <Border Height="1" Background="#F1E7DC" Margin="2,12,2,10"/>

          <StackPanel>
            <CheckBox x:Name="CbLunch" Style="{StaticResource Chk}" Content="午休时间不算钱"/>
            <CheckBox x:Name="CbWeekend" Style="{StaticResource Chk}" Content="周末也照常赚钱"/>
            <CheckBox x:Name="CbTop" Style="{StaticResource Chk}" Content="总在最前面"/>
            <CheckBox x:Name="CbAuto" Style="{StaticResource Chk}" Content="开机自动启动"/>
          </StackPanel>

          <Grid Margin="2,9,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="挂件大小" VerticalAlignment="Center" Margin="0,0,0,0"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Border x:Name="BtnSizeMini" CornerRadius="11" Background="#F4EAE0" Padding="12,5" Cursor="Hand">
                <TextBlock x:Name="TxtSizeMini" Text="迷你" FontSize="11" Foreground="#8A7A6E"/>
              </Border>
              <Border x:Name="BtnSizeMid" CornerRadius="11" Background="#F4EAE0" Padding="12,5" Margin="6,0" Cursor="Hand">
                <TextBlock x:Name="TxtSizeMid" Text="中" FontSize="11" Foreground="#8A7A6E"/>
              </Border>
              <Border x:Name="BtnSizeLarge" CornerRadius="11" Background="#F4EAE0" Padding="12,5" Cursor="Hand">
                <TextBlock x:Name="TxtSizeLarge" Text="大" FontSize="11" Foreground="#8A7A6E"/>
              </Border>
            </StackPanel>
          </Grid>

          <Grid Margin="2,10,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="配色" VerticalAlignment="Center" Margin="0,0,0,0"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Border x:Name="BtnThemeOrange" Width="24" Height="24" CornerRadius="12" Background="#FF8D6B" BorderThickness="0" Cursor="Hand"/>
              <Border x:Name="BtnThemeGreen" Width="24" Height="24" CornerRadius="12" Background="#7FB89A" BorderThickness="0" Margin="8,0" Cursor="Hand"/>
              <Border x:Name="BtnThemeBlue" Width="24" Height="24" CornerRadius="12" Background="#7C9CBB" BorderThickness="0" Cursor="Hand"/>
            </StackPanel>
          </Grid>

          <UniformGrid x:Name="CustomHost" Columns="10" Margin="2,9,2,0"/>

          <Grid Margin="2,10,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="壁纸" VerticalAlignment="Center" TextWrapping="NoWrap"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Border x:Name="BtnWall" CornerRadius="11" Background="#F4EAE0" Padding="10,5" Cursor="Hand">
                <TextBlock x:Name="TxtWall" Text="选图片" FontSize="10.5" Foreground="#8A7A6E"/>
              </Border>
              <Border x:Name="BtnWallClear" CornerRadius="11" Background="#F4EAE0" Padding="10,5" Margin="6,0,0,0" Cursor="Hand">
                <TextBlock Text="清除" FontSize="10.5" Foreground="#8A7A6E"/>
              </Border>
            </StackPanel>
          </Grid>

          <Border Height="1" Background="#F1E7DC" Margin="2,12,2,10"/>

          <Grid Margin="2,0,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="透明度" VerticalAlignment="Center"/>
            <TextBlock x:Name="TxtOpacity" Text="100%" FontSize="10.5" Foreground="#9C8B7D"
                       HorizontalAlignment="Right" VerticalAlignment="Center"/>
            <Slider x:Name="SlOpacity" Style="{StaticResource ThinSlider}" Minimum="55" Maximum="100" Value="100" Margin="66,0,44,0"
                    IsSnapToTickEnabled="True" TickFrequency="5" VerticalAlignment="Center"/>
          </Grid>

          <Grid Margin="2,10,2,0">
            <TextBlock Style="{StaticResource Lbl}" Text="质感" VerticalAlignment="Center"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <Border x:Name="BtnGlassSolid" CornerRadius="11" Background="#F4EAE0" Padding="10,5" Cursor="Hand">
                <TextBlock Text="实色" FontSize="10.5" Foreground="#8A7A6E"/>
              </Border>
              <Border x:Name="BtnGlassFrost" CornerRadius="11" Background="#F4EAE0" Padding="10,5" Margin="6,0,0,0" Cursor="Hand">
                <TextBlock Text="玻璃" FontSize="10.5" Foreground="#8A7A6E"/>
              </Border>
            </StackPanel>
          </Grid>

          <CheckBox x:Name="CbBlurBg" Style="{StaticResource Chk}" Content="背景磨砂（把背后的画面糊掉）" Margin="2,9,0,0"/>

          <TextBlock x:Name="TxtErr" Text="" FontSize="10.5" Foreground="#E06A4E" Margin="2,6,0,0"/>
        </StackPanel>
        </ScrollViewer>

        <StackPanel Grid.Row="2" Margin="0,8,0,0">
          <TextBlock FontSize="10" Foreground="#AA9587" TextWrapping="Wrap" LineHeight="16" Margin="2,0,2,10"
                     Text="只算上班时间赚到的钱，下班后数字停住，累计从入职那天开始算。拖住顶部可以挪位置。"/>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <Border x:Name="BtnQuit" CornerRadius="14" Background="#F4EAE0" Padding="14,7" Margin="0,0,8,0" Cursor="Hand">
              <TextBlock Text="退出" FontSize="12" Foreground="#A2917F"/>
            </Border>
            <Border x:Name="BtnCancel" CornerRadius="14" Background="#F4EAE0" Padding="16,7" Margin="0,0,8,0" Cursor="Hand">
              <TextBlock Text="取消" FontSize="12" Foreground="#8A7A6E"/>
            </Border>
            <Border x:Name="BtnSave" CornerRadius="14" Background="{DynamicResource Accent}" Padding="18,7" Cursor="Hand">
              <TextBlock Text="保存" FontSize="12" Foreground="#FFFFFF" FontWeight="SemiBold"/>
            </Border>
          </StackPanel>
        </StackPanel>
      </Grid>
    </Border>

    <!-- ============ 解锁提示 ============ -->
    <Border x:Name="Toast" Opacity="0" IsHitTestVisible="False" VerticalAlignment="Top"
            HorizontalAlignment="Center" Background="#3A2E25" CornerRadius="16" Padding="14,8" Margin="0,2,0,0">
      <Border.RenderTransform>
        <TranslateTransform x:Name="ToastShift" X="0" Y="0"/>
      </Border.RenderTransform>
      <TextBlock x:Name="ToastText" Text="" FontSize="11.5" Foreground="#FFF7EE"/>
    </Border>
  </Grid>
</Window>
'@

function Req($n) {
    $v = $script:Win.FindName($n)
    if ($null -eq $v) { throw ("找不到控件: " + $n) }
    return $v
}

try {
    $script:Cfg = Load-Cfg
    $script:Plan = Get-Plan $script:Cfg

    $sr = New-Object System.IO.StringReader($xamlText)
    $xr = [System.Xml.XmlReader]::Create($sr)
    $script:Win = [System.Windows.Markup.XamlReader]::Load($xr)

    $script:Card        = Req 'Card'
    $script:MiniCard    = Req 'MiniCard'
    $script:DragArea    = Req 'DragArea'
    $script:MiniDrag    = Req 'MiniDrag'
    $script:MascotHost  = Req 'MascotHost'
    $script:Island      = Req 'Island'
    $script:IslandInner = Req 'IslandInner'
    $script:IslandGlyphHost = Req 'IslandGlyphHost'
    $script:IslandGlyph = Req 'IslandGlyph'
    $script:IslandText  = Req 'IslandText'
    $script:IslandBtn   = Req 'IslandBtn'
    $script:IslandBtnText = Req 'IslandBtnText'
    $script:MiniIsland  = Req 'MiniIsland'
    $script:MiniIslandInner = Req 'MiniIslandInner'
    $script:MiniIslandText = Req 'MiniIslandText'
    $script:MiniIslandBtn = Req 'MiniIslandBtn'
    $script:MiniIslandBtnText = Req 'MiniIslandBtnText'
    $script:DragArea    = Req 'DragArea'
    $script:MascotShift = Req 'MascotShift'
    $script:EyeLScale   = Req 'EyeLScale'
    $script:EyeRScale   = Req 'EyeRScale'
    $script:TxtSub      = Req 'TxtSub'
    $script:TxtDate     = Req 'TxtDate'
    $script:TxtHire     = Req 'TxtHire'
    $script:TxtToday    = Req 'TxtToday'
    $script:TxtMonth    = Req 'TxtMonth'
    $script:TxtTotal    = Req 'TxtTotal'
    $script:TxtHour     = Req 'TxtHour'
    $script:TxtMin      = Req 'TxtMin'
    $script:TxtSec      = Req 'TxtSec'
    $script:BarTrack    = Req 'BarTrack'
    $script:BarFill     = Req 'BarFill'
    $script:TxtStart    = Req 'TxtStart'
    $script:TxtEnd      = Req 'TxtEnd'
    $script:TxtPct      = Req 'TxtPct'
    $script:TxtCdLabel  = Req 'TxtCdLabel'
    $script:TxtCountdown = Req 'TxtCountdown'
    $script:TxtCdHint   = Req 'TxtCdHint'
    $script:TxtPerk     = Req 'TxtPerk'
    $script:TxtPerkCount = Req 'TxtPerkCount'
    $script:TxtNext     = Req 'TxtNext'
    $script:DpRest      = Req 'DpRest'
    $script:BtnAddRest  = Req 'BtnAddRest'
    $script:RestChips   = Req 'RestChips'
    $script:BtnSettings = Req 'BtnSettings'
    $script:BtnClose    = Req 'BtnClose'
    $script:MiniToday   = Req 'MiniToday'
    $script:MiniCd      = Req 'MiniCd'
    $script:MiniCdLabel = Req 'MiniCdLabel'
    $script:MiniBarTrack = Req 'MiniBarTrack'
    $script:MiniBarFill = Req 'MiniBarFill'
    $script:MiniSettings = Req 'MiniSettings'
    $script:MiniClose   = Req 'MiniClose'
    $script:SettingsPanel = Req 'SettingsPanel'
    $script:BtnSettingsClose = Req 'BtnSettingsClose'
    $script:TSalary     = Req 'TSalary'
    $script:TDays       = Req 'TDays'
    $script:TStart      = Req 'TStart'
    $script:TEnd        = Req 'TEnd'
    $script:TLunchS     = Req 'TLunchS'
    $script:TLunchE     = Req 'TLunchE'
    $script:THire       = Req 'THire'
    $script:CbLunch     = Req 'CbLunch'
    $script:CbWeekend   = Req 'CbWeekend'
    $script:CbTop       = Req 'CbTop'
    $script:CbAuto      = Req 'CbAuto'
    $script:CbBlurBg    = Req 'CbBlurBg'
    $script:BtnWall     = Req 'BtnWall'
    $script:TxtWall     = Req 'TxtWall'
    $script:BtnWallClear = Req 'BtnWallClear'
    $script:RemindList  = Req 'RemindList'
    $script:BtnAddRemind = Req 'BtnAddRemind'
    $script:GlassTop    = Req 'GlassTop'
    $script:GlassBand   = Req 'GlassBand'
    $script:GlassFoot   = Req 'GlassFoot'
    $script:MiniGlassTop = Req 'MiniGlassTop'
    $script:SlOpacity   = Req 'SlOpacity'
    $script:TxtOpacity  = Req 'TxtOpacity'
    $script:BtnGlassSolid = Req 'BtnGlassSolid'
    $script:BtnGlassFrost = Req 'BtnGlassFrost'
    $script:BtnQuit     = Req 'BtnQuit'
    $script:BtnSizeMini = Req 'BtnSizeMini'
    $script:BtnSizeMid  = Req 'BtnSizeMid'
    $script:BtnSizeLarge = Req 'BtnSizeLarge'
    $script:TxtSizeMini = Req 'TxtSizeMini'
    $script:TxtSizeMid  = Req 'TxtSizeMid'
    $script:TxtSizeLarge = Req 'TxtSizeLarge'
    $script:TxtErr      = Req 'TxtErr'
    $script:BtnThemeOrange = Req 'BtnThemeOrange'
    $script:BtnThemeGreen  = Req 'BtnThemeGreen'
    $script:BtnThemeBlue   = Req 'BtnThemeBlue'
    $script:CustomHost     = Req 'CustomHost'
    $script:BtnSave     = Req 'BtnSave'
    $script:BtnCancel   = Req 'BtnCancel'
    $script:Toast       = Req 'Toast'
    $script:ToastShift  = Req 'ToastShift'
    $script:ToastText   = Req 'ToastText'

    $script:LastPerkCount = -1
    $script:QuoteIdx = 0
    $script:SettingsTemp = $false

    $script:FontBase = @(
        @{ el = 'TxtToday'; size = 40.0 },
        @{ el = 'TxtCountdown'; size = 24.0 },
        @{ el = 'TxtPerk'; size = 15.0 },
        @{ el = 'TxtHour'; size = 12.5 },
        @{ el = 'TxtMin'; size = 12.5 },
        @{ el = 'TxtSec'; size = 12.5 },
        @{ el = 'TxtMonth'; size = 10.0 },
        @{ el = 'TxtTotal'; size = 10.0 }
    )

    # ---------------- 动画 ----------------
    function Invoke-Blink {
        try {
            $dur = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(150))
            foreach ($sc in @($script:EyeLScale, $script:EyeRScale)) {
                $a = New-Object -TypeName 'System.Windows.Media.Animation.DoubleAnimation' -ArgumentList @(1.0, 0.08, $dur)
                $a.AutoReverse = $true
                $sc.BeginAnimation([System.Windows.Media.ScaleTransform]::ScaleYProperty, $a)
            }
        } catch { }
    }

    function Invoke-Bounce {
        try {
            $dur = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(130))
            $a = New-Object -TypeName 'System.Windows.Media.Animation.DoubleAnimation' -ArgumentList @(0.0, -7.0, $dur)
            $a.AutoReverse = $true
            $a.RepeatBehavior = New-Object -TypeName 'System.Windows.Media.Animation.RepeatBehavior' -ArgumentList @(2)
            $script:MascotShift.BeginAnimation([System.Windows.Media.TranslateTransform]::YProperty, $a)
        } catch { }
    }

    function Show-Toast([string]$text) {
        try {
            $script:ToastText.Text = $text
            if ($script:SettingsPanel -and $script:SettingsPanel.Visibility -eq [System.Windows.Visibility]::Visible) { return }
            $script:ToastShift.Y = 0.0
            $kf = New-Object -TypeName 'System.Windows.Media.Animation.DoubleAnimationUsingKeyFrames'
            $kf.Duration = [System.Windows.Duration]::new([TimeSpan]::FromMilliseconds(2700))
            $frames = @(
                @(0.0, 0),
                @(1.0, 180),
                @(1.0, 2050),
                @(0.0, 2700)
            )
            foreach ($f in $frames) {
                $kt = [System.Windows.Media.Animation.KeyTime]::FromTimeSpan([TimeSpan]::FromMilliseconds([double]$f[1]))
                $kf.KeyFrames.Add((New-Object -TypeName 'System.Windows.Media.Animation.LinearDoubleKeyFrame' -ArgumentList @([double]$f[0], $kt)))
            }
            $script:Toast.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $kf)
        } catch { }
    }

    # ---------------- 尺寸 ----------------
    function Refresh-RestChips {
        try {
            $script:RestChips.Children.Clear()
            $days = @(@($script:Cfg.restDays) | Where-Object { $_ } | Sort-Object)
            $lab = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(188, 170, 156))
            if ($days.Count -eq 0) {
                $empty = New-Object System.Windows.Controls.TextBlock
                $empty.Text = '还没记过休息日'
                $empty.FontSize = 10
                $empty.Foreground = $lab
                [void]$script:RestChips.Children.Add($empty)
                return
            }
            $shown = $days
            if ($shown.Count -gt 5) { $shown = @($shown | Select-Object -Last 5) }
            foreach ($d in $shown) {
                $dt = [datetime]::MinValue
                if (-not [datetime]::TryParse([string]$d, [ref]$dt)) { continue }
                $bd = New-Object System.Windows.Controls.Border
                $bd.CornerRadius = New-Object System.Windows.CornerRadius(9)
                $bd.Background = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(244, 234, 224))
                $bd.Padding = New-Object System.Windows.Thickness(8, 3, 8, 3)
                $bd.Margin = New-Object System.Windows.Thickness(0, 0, 6, 5)
                $bd.Cursor = [System.Windows.Input.Cursors]::Hand
                $bd.Tag = $dt.ToString('yyyy-MM-dd')
                $tb = New-Object System.Windows.Controls.TextBlock
                $tb.Text = $dt.ToString('M/d') + '  ✕'
                $tb.FontSize = 10
                $tb.Foreground = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(138, 122, 110))
                $bd.Child = $tb
                $bd.Add_MouseLeftButtonUp({
                    try {
                        $k = [string]$this.Tag
                        $script:Cfg.restDays = @(@($script:Cfg.restDays) | Where-Object { [string]$_ -ne $k })
                        $script:AccCache = $null
                        Save-Cfg
                        Refresh-RestChips
                        Update-UI
                    } catch { }
                })
                [void]$script:RestChips.Children.Add($bd)
            }
            if ($days.Count -gt 5) {
                $more = New-Object System.Windows.Controls.TextBlock
                $more.Text = '+' + ($days.Count - 5) + ' 天'
                $more.FontSize = 10
                $more.Foreground = $lab
                $more.Margin = New-Object System.Windows.Thickness(1, 3, 0, 0)
                [void]$script:RestChips.Children.Add($more)
            }
        } catch { }
    }

    function Set-SizeButtons {
        $map = @{ mini = @($script:BtnSizeMini, $script:TxtSizeMini); mid = @($script:BtnSizeMid, $script:TxtSizeMid); large = @($script:BtnSizeLarge, $script:TxtSizeLarge) }
        $acc = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(255, 130, 89))
        if ($null -ne $script:AccentBrush) { $acc = $script:AccentBrush }
        foreach ($k in $map.Keys) {
            $bd = $map[$k][0]
            $tb = $map[$k][1]
            if ($k -eq [string]$script:Cfg.size) {
                $bd.Background = $acc
                $tb.Foreground = (New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(255, 255, 255)))
            } else {
                $bd.Background = (New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(244, 234, 224)))
                $tb.Foreground = (New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(138, 122, 110)))
            }
        }
    }

    # ---------------- 配色 ----------------
    function New-SolidBrush([string]$hex) {
        $x = "<SolidColorBrush xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' Color='" + $hex + "'/>"
        return [System.Windows.Markup.XamlReader]::Parse($x)
    }

    function New-GradBrush([string]$a, [string]$b, [double]$sx, [double]$sy, [double]$ex, [double]$ey) {
        $ci = [System.Globalization.CultureInfo]::InvariantCulture
        $sp = $sx.ToString($ci) + ',' + $sy.ToString($ci)
        $ep = $ex.ToString($ci) + ',' + $ey.ToString($ci)
        $x = "<LinearGradientBrush xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' StartPoint='" + $sp + "' EndPoint='" + $ep + "'><GradientStop Color='" + $a + "' Offset='0'/><GradientStop Color='" + $b + "' Offset='1'/></LinearGradientBrush>"
        return [System.Windows.Markup.XamlReader]::Parse($x)
    }

    function Get-Hsl([string]$hex) {
        $hx = $hex.TrimStart('#')
        $r = [Convert]::ToInt32($hx.Substring(0, 2), 16) / 255.0
        $g = [Convert]::ToInt32($hx.Substring(2, 2), 16) / 255.0
        $b = [Convert]::ToInt32($hx.Substring(4, 2), 16) / 255.0
        $mx = [math]::Max($r, [math]::Max($g, $b))
        $mn = [math]::Min($r, [math]::Min($g, $b))
        $l = ($mx + $mn) / 2.0
        $s = 0.0
        $hh = 0.0
        if ($mx -ne $mn) {
            $d = $mx - $mn
            if ($l -gt 0.5) { $s = $d / (2.0 - $mx - $mn) } else { $s = $d / ($mx + $mn) }
            if ($mx -eq $r) { $hh = (($g - $b) / $d) }
            elseif ($mx -eq $g) { $hh = (($b - $r) / $d) + 2 }
            else { $hh = (($r - $g) / $d) + 4 }
            $hh = $hh * 60.0
        }
        while ($hh -lt 0) { $hh += 360 }
        while ($hh -ge 360) { $hh -= 360 }
        return @{ h = $hh; s = $s; l = $l }
    }

    function To-Hex([double]$h, [double]$s, [double]$l) {
        while ($h -lt 0) { $h += 360 }
        while ($h -ge 360) { $h -= 360 }
        if ($s -lt 0) { $s = 0 }
        if ($s -gt 1) { $s = 1 }
        if ($l -lt 0) { $l = 0 }
        if ($l -gt 1) { $l = 1 }
        $c = (1 - [math]::Abs(2 * $l - 1)) * $s
        $x = $c * (1 - [math]::Abs((($h / 60.0) % 2) - 1))
        $m = $l - $c / 2
        if ($h -lt 60) { $r = $c; $g = $x; $b = 0 }
        elseif ($h -lt 120) { $r = $x; $g = $c; $b = 0 }
        elseif ($h -lt 180) { $r = 0; $g = $c; $b = $x }
        elseif ($h -lt 240) { $r = 0; $g = $x; $b = $c }
        elseif ($h -lt 300) { $r = $x; $g = 0; $b = $c }
        else { $r = $c; $g = 0; $b = $x }
        $ri = [int][math]::Round(($r + $m) * 255)
        $gi = [int][math]::Round(($g + $m) * 255)
        $bi = [int][math]::Round(($b + $m) * 255)
        return ('#{0:X2}{1:X2}{2:X2}' -f $ri, $gi, $bi)
    }

    function New-CustomPalette([string]$hex) {
        if ($hex -notmatch '^#[0-9A-Fa-f]{6}$') { $hex = '#FF9AAE' }
        $hl = Get-Hsl $hex
        $h = [double]$hl.h
        $s = [double]$hl.s
        $l = [double]$hl.l
        if ($s -lt 0.22) { $s = 0.42 }
        if ($l -lt 0.36) { $l = 0.44 }
        if ($l -gt 0.80) { $l = 0.76 }
        $ph = $h + 150.0
        $pb = '#F2FAF6'; $pl = '#8FAF9F'; $pt = '#3C5A4C'; $ps2 = '#9DBAAB'
        if ($h -ge 70 -and $h -le 200) {
            $pb = '#FBF4EA'; $pl = '#AE9583'; $pt = '#4A3A2D'; $ps2 = '#C0A791'
        }
        return @{
            accent    = (To-Hex $h $s $l)
            soft      = (To-Hex $h ([math]::Max(0.30, $s - 0.05)) ([math]::Min(0.87, $l + 0.09)))
            deep      = (To-Hex $h ([math]::Max(0.26, $s - 0.14)) ([math]::Max(0.29, $l - 0.28)))
            pale      = (To-Hex $h ([math]::Max(0.28, $s - 0.08)) ([math]::Min(0.89, $l + 0.15)))
            tint      = (To-Hex $h ($s * 0.50) 0.945)
            barA      = (To-Hex $h ([math]::Min(1.0, $s * 0.80)) 0.760)
            barB      = (To-Hex $h $s $l)
            mascA     = (To-Hex $h ([math]::Min(1.0, $s * 0.72)) 0.840)
            mascB     = (To-Hex $h ([math]::Min(1.0, $s * 0.95)) ([math]::Max(0.55, $l - 0.03)))
            perkBg    = $pb
            perkLabel = $pl
            perkTitle = $pt
            perkSub   = $ps2
        }
    }

    function Apply-Theme([string]$name) {
        $p = @{
            accent = '#FF8259'; soft = '#FF8A62'; deep = '#C4784F'; pale = '#CB9C7E'
            tint = '#FFF3E8'
            barA = '#FFC392'; barB = '#FF8259'
            mascA = '#FFC9A8'; mascB = '#FF8D6B'
            perkBg = '#F2FAF6'; perkLabel = '#8FAF9F'; perkTitle = '#3C5A4C'; perkSub = '#9DBAAB'
        }
        if ($name -eq 'green') {
            $p = @{
                accent = '#78B295'; soft = '#86BCA2'; deep = '#4E8A6C'; pale = '#7FB89A'
                tint = '#E8F2EA'
                barA = '#B4DCC3'; barB = '#78B295'
                mascA = '#CDE9D8'; mascB = '#7FB89A'
                perkBg = '#F7FBF8'; perkLabel = '#8FB09A'; perkTitle = '#34553F'; perkSub = '#A6C2AF'
            }
        }
        if ($name -eq 'blue') {
            $p = @{
                accent = '#7C9CBB'; soft = '#8AA9C4'; deep = '#53748F'; pale = '#86A6C4'
                tint = '#E8F1F8'
                barA = '#C2D6E6'; barB = '#7C9CBB'
                mascA = '#D2E2F0'; mascB = '#86A6C4'
                perkBg = '#EEF4FA'; perkLabel = '#8FA6B9'; perkTitle = '#33475A'; perkSub = '#A7BCCC'
            }
        }
        if ($name -ne 'orange' -and $name -ne 'green' -and $name -ne 'blue') {
            $p = New-CustomPalette ([string]$script:Cfg.themeCustom)
        }
        $res = $script:Win.Resources
        $script:AccentBrush = (New-SolidBrush $p.accent)
        $res['Accent'] = $script:AccentBrush
        $res['AccentSoft'] = (New-SolidBrush $p.soft)
        $res['AccentDeep'] = (New-SolidBrush $p.deep)
        $res['AccentPale'] = (New-SolidBrush $p.pale)
        $res['TintCard'] = (New-SolidBrush $p.tint)
        $res['PerkBg'] = (New-SolidBrush $p.perkBg)
        $res['PerkLabel'] = (New-SolidBrush $p.perkLabel)
        $res['PerkTitle'] = (New-SolidBrush $p.perkTitle)
        $res['PerkSub'] = (New-SolidBrush $p.perkSub)
        $res['BarFillBg'] = (New-GradBrush $p.barA $p.barB 0 0 1 0)
        $res['AccentGrad'] = (New-GradBrush $p.mascA $p.mascB 0.1 0 0.85 1)
        Set-SizeButtons
    }

    function Set-ThemeButtons {
        $map = @{ orange = $script:BtnThemeOrange; green = $script:BtnThemeGreen; blue = $script:BtnThemeBlue }
        $cur = [string]$script:Cfg.theme
        $curHex = ([string]$script:Cfg.themeCustom).ToUpper()
        foreach ($k in $map.Keys) {
            $bd = $map[$k]
            if ($k -eq $cur) {
                $bd.BorderBrush = (New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(47, 42, 38)))
                $bd.BorderThickness = (New-Object System.Windows.Thickness(2))
            } else {
                $bd.BorderThickness = (New-Object System.Windows.Thickness(0))
            }
        }
        if ($null -ne $script:CustomHost) {
            foreach ($b in $script:CustomHost.Children) {
                $hex = ([string]$b.Tag).ToUpper()
                if ($cur -eq 'custom' -and $hex -eq $curHex) {
                    $b.BorderBrush = (New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(47, 42, 38)))
                    $b.BorderThickness = (New-Object System.Windows.Thickness(2))
                } else {
                    $b.BorderThickness = (New-Object System.Windows.Thickness(0))
                }
            }
        }
    }

    function New-GradBrushA([string]$c1, [string]$c2, [double]$sx, [double]$sy, [double]$ex, [double]$ey) {
        $ci = [System.Globalization.CultureInfo]::InvariantCulture
        $sp = $sx.ToString($ci) + ',' + $sy.ToString($ci)
        $ep = $ex.ToString($ci) + ',' + $ey.ToString($ci)
        $x = "<LinearGradientBrush xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' StartPoint='" + $sp + "' EndPoint='" + $ep + "'><GradientStop Color='" + $c1 + "' Offset='0'/><GradientStop Color='" + $c2 + "' Offset='1'/></LinearGradientBrush>"
        return [System.Windows.Markup.XamlReader]::Parse($x)
    }

    function New-WhiteBrush([double]$a) {
        $x = "<SolidColorBrush xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' Color='#" + (('{0:X2}' -f [int]([math]::Round(255 * $a)))) + "FFFFFF'/>"
        return [System.Windows.Markup.XamlReader]::Parse($x)
    }

    # ---------------- 背景磨砂：截屏降采样，模拟真正的毛玻璃 ----------------
    $script:BgBmp = $null
    $script:BgBusy = $false
    $script:BgArmed = $false
    $script:BgHwnd = [IntPtr]::Zero

    if (-not ('GzBlurApi' -as [type])) {
        try {
            Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class GzBlurApi {
    [DllImport("user32.dll")]
    public static extern bool SetWindowDisplayAffinity(IntPtr hWnd, uint dwAffinity);
    [DllImport("user32.dll")]
    public static extern int GetSystemMetrics(int nIndex);
}
"@
        } catch { }
    }

    function Get-BgRatio {
        return 18.0
    }

    function New-BgBrush($bmp, [string]$c1, [string]$c2, [string]$fit) {
        $w = [double]$bmp.PixelWidth
        $h = [double]$bmp.PixelHeight
        $dg = New-Object System.Windows.Media.DrawingGroup
        $idr = New-Object System.Windows.Media.ImageDrawing
        $idr.ImageSource = $bmp
        $idr.Rect = (New-Object System.Windows.Rect(0, 0, $w, $h))
        $null = $dg.Children.Add($idr)
        $rg = New-Object System.Windows.Media.RectangleGeometry
        $rg.Rect = (New-Object System.Windows.Rect(0, 0, $w, $h))
        $gd = New-Object System.Windows.Media.GeometryDrawing
        $gd.Geometry = $rg
        $gd.Brush = (New-GradBrushA $c1 $c2 0 0 1 1)
        $null = $dg.Children.Add($gd)
        $db = New-Object System.Windows.Media.DrawingBrush
        $db.Drawing = $dg
        $db.Viewbox = (New-Object System.Windows.Rect(0, 0, $w, $h))
        $db.ViewboxUnits = [System.Windows.Media.BrushMappingMode]::Absolute
        $db.Viewport = (New-Object System.Windows.Rect(0, 0, 1, 1))
        $db.ViewportUnits = [System.Windows.Media.BrushMappingMode]::RelativeToBoundingBox
        if ($fit -eq 'uniform') { $db.Stretch = [System.Windows.Media.Stretch]::UniformToFill }
        else { $db.Stretch = [System.Windows.Media.Stretch]::Fill }
        return $db
    }

    # 自定义壁纸：按档位做一张模糊版，缓存在内存
    $script:WallBmp = $null
    $script:WallKey = ''

    function Get-WallBmp {
        try {
            $path = [string]$script:Cfg.bgImage
            if ([string]::IsNullOrWhiteSpace($path)) { return $null }
            if (-not (Test-Path -LiteralPath $path)) { return $null }
            $g = [string]$script:Cfg.glass
            $key = $path + '|' + $g
            if ($null -ne $script:WallBmp -and $script:WallKey -eq $key) { return $script:WallBmp }

            $ratio = 1.0
            if ($g -ne 'solid') { $ratio = Get-BgRatio }

            $img = [System.Drawing.Image]::FromFile($path)
            $iw = [double]$img.Width
            $ih = [double]$img.Height
            $baseW = 480.0
            if ($iw -le 0 -or $ih -le 0) { $img.Dispose(); return $null }
            $baseH = $baseW * $ih / $iw
            if ($baseH -gt 760) { $baseH = 760; $baseW = $baseH * $iw / $ih }

            $smallW = [int][math]::Max(8, [math]::Round($baseW / $ratio))
            $smallH = [int][math]::Max(8, [math]::Round($baseH / $ratio))
            $tmp = New-Object System.Drawing.Bitmap($smallW, $smallH)
            $gt = [System.Drawing.Graphics]::FromImage($tmp)
            $gt.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $gt.DrawImage($img, 0, 0, $smallW, $smallH)
            $gt.Dispose()
            $img.Dispose()

            $big = New-Object System.Drawing.Bitmap([int]$baseW, [int]$baseH)
            $gbig = [System.Drawing.Graphics]::FromImage($big)
            $gbig.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
            $gbig.DrawImage($tmp, 0, 0, [int]$baseW, [int]$baseH)
            $gbig.Dispose()
            $tmp.Dispose()

            $ms = New-Object System.IO.MemoryStream
            $big.Save($ms, [System.Drawing.Imaging.ImageFormat]::Bmp)
            $ms.Position = 0
            $bi = New-Object System.Windows.Media.Imaging.BitmapImage
            $bi.BeginInit()
            $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
            $bi.StreamSource = $ms
            $bi.EndInit()
            $bi.Freeze()
            $big.Dispose()
            $ms.Dispose()
            $script:WallBmp = $bi
            $script:WallKey = $key
            return $bi
        } catch { return $null }
    }

    function Capture-Bg {
        try {
            $p0 = $script:Win.PointToScreen((New-Object System.Windows.Point(0, 0)))
            $p1 = $script:Win.PointToScreen((New-Object System.Windows.Point([double]$script:Win.ActualWidth, [double]$script:Win.ActualHeight)))
            $x = [int][math]::Round($p0.X)
            $y = [int][math]::Round($p0.Y)
            $w = [int][math]::Round($p1.X - $p0.X)
            $h = [int][math]::Round($p1.Y - $p0.Y)
            if ($w -lt 40 -or $h -lt 40) { return }

            # 外扩一圈抓，窗口自己那块不参与颜色统计
            $padWant = 90
            $vsx = 0; $vsy = 0; $vsw = 0; $vsh = 0
            try {
                $vsx = [GzBlurApi]::GetSystemMetrics(76)
                $vsy = [GzBlurApi]::GetSystemMetrics(77)
                $vsw = [GzBlurApi]::GetSystemMetrics(78)
                $vsh = [GzBlurApi]::GetSystemMetrics(79)
            } catch { }
            if ($vsw -le 0) { $vsw = 100000 }
            if ($vsh -le 0) { $vsh = 100000 }
            $padL = [math]::Min($padWant, [math]::Max(0, $x - $vsx))
            $padT = [math]::Min($padWant, [math]::Max(0, $y - $vsy))
            $padR = [math]::Min($padWant, [math]::Max(0, ($vsx + $vsw) - ($x + $w)))
            $padB = [math]::Min($padWant, [math]::Max(0, ($vsy + $vsh) - ($y + $h)))

            $gx = $x - $padL
            $gy = $y - $padT
            $gw = $w + $padL + $padR
            $gh = $h + $padT + $padB

            $ratio = Get-BgRatio
            $sw = [int][math]::Max(6, [math]::Round($gw / $ratio))
            $sh = [int][math]::Max(5, [math]::Round($gh / $ratio))

            $src = New-Object System.Drawing.Bitmap($gw, $gh)
            $gsrc = [System.Drawing.Graphics]::FromImage($src)
            $gsrc.CopyFromScreen($gx, $gy, 0, 0, (New-Object System.Drawing.Size($gw, $gh)))
            $gsrc.Dispose()

            $small = New-Object System.Drawing.Bitmap($sw, $sh)
            $gs = [System.Drawing.Graphics]::FromImage($small)
            $gs.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $gs.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $gs.DrawImage($src, 0, 0, $sw, $sh)
            $gs.Dispose()
            $src.Dispose()

            # 窗口自身在缩小图里占的格子，用四周颜色插值盖掉，避免把自己糊进去
            $cx0 = [int][math]::Floor($padL / [double]$gw * $sw)
            $cy0 = [int][math]::Floor($padT / [double]$gh * $sh)
            $cx1 = [int][math]::Ceiling(($padL + $w) / [double]$gw * $sw) - 1
            $cy1 = [int][math]::Ceiling(($padT + $h) / [double]$gh * $sh) - 1
            if ($cx0 -lt 0) { $cx0 = 0 }
            if ($cy0 -lt 0) { $cy0 = 0 }
            if ($cx1 -gt $sw - 1) { $cx1 = $sw - 1 }
            if ($cy1 -gt $sh - 1) { $cy1 = $sh - 1 }
            $mx = [int][math]::Floor(($cx0 + $cx1) / 2)
            $my = [int][math]::Floor(($cy0 + $cy1) / 2)
            $cT = $small.GetPixel($mx, [math]::Max(0, $cy0 - 1))
            $cB = $small.GetPixel($mx, [math]::Min($sh - 1, $cy1 + 1))
            $cL = $small.GetPixel([math]::Max(0, $cx0 - 1), $my)
            $cR = $small.GetPixel([math]::Min($sw - 1, $cx1 + 1), $my)
            $cw = [math]::Max(1, ($cx1 - $cx0))
            $ch = [math]::Max(1, ($cy1 - $cy0))
            for ($yy = $cy0; $yy -le $cy1; $yy++) {
                $ty = ($yy - $cy0) / [double]$ch
                for ($xx = $cx0; $xx -le $cx1; $xx++) {
                    $tx = ($xx - $cx0) / [double]$cw
                    $rr = (($cL.R * (1 - $tx) + $cR.R * $tx) * (1 - $ty) + ($cT.R * (1 - $tx) + $cB.R * $tx) * $ty)
                    $gg = (($cL.G * (1 - $tx) + $cR.G * $tx) * (1 - $ty) + ($cT.G * (1 - $tx) + $cB.G * $tx) * $ty)
                    $bb = (($cL.B * (1 - $tx) + $cR.B * $tx) * (1 - $ty) + ($cT.B * (1 - $tx) + $cB.B * $tx) * $ty)
                    $small.SetPixel($xx, $yy, [System.Drawing.Color]::FromArgb([int]$rr, [int]$gg, [int]$bb))
                }
            }

            $big = New-Object System.Drawing.Bitmap($w, $h)
            $gb = [System.Drawing.Graphics]::FromImage($big)
            $gb.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBilinear
            $gb.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $gb.DrawImage($small, (New-Object System.Drawing.Rectangle(0, 0, $w, $h)), (New-Object System.Drawing.Rectangle($cx0, $cy0, ($cx1 - $cx0 + 1), ($cy1 - $cy0 + 1))), [System.Drawing.GraphicsUnit]::Pixel)
            $gb.Dispose()
            $small.Dispose()

            $ms = New-Object System.IO.MemoryStream
            try { $big.Save('C:\Users\Administrator\AppData\Local\Temp\captured.png', [System.Drawing.Imaging.ImageFormat]::Png) } catch { }
            $big.Save($ms, [System.Drawing.Imaging.ImageFormat]::Bmp)
            $ms.Position = 0
            $bi = New-Object System.Windows.Media.Imaging.BitmapImage
            $bi.BeginInit()
            $bi.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
            $bi.StreamSource = $ms
            $bi.EndInit()
            $bi.Freeze()
            $big.Dispose()
            $ms.Dispose()
            $script:BgBmp = $bi
        } catch { }
    }

    # 先让窗口对截图隐身，下一拍再抓，抓完立刻恢复
    function Update-BgBlur {
        try {
            if ($script:BgBusy) { return }
            if (-not [string]::IsNullOrWhiteSpace([string]$script:Cfg.bgImage)) { $script:BgBmp = $null; return }
            if (-not [bool]$script:Cfg.blurBg) { $script:BgBmp = $null; return }
            if ([string]$script:Cfg.glass -eq 'solid') { $script:BgBmp = $null; return }
            $script:BgHwnd = (New-Object System.Windows.Interop.WindowInteropHelper($script:Win)).Handle
            $script:BgBusy = $true
            $script:BgArmed = $false
            if ($null -eq $script:BgDelayed) {
                $script:BgDelayed = New-Object System.Windows.Threading.DispatcherTimer
                $script:BgDelayed.Add_Tick({
                    $script:BgDelayed.Stop()
                    try {
                        if (-not $script:BgArmed) {
                            $null = [GzBlurApi]::SetWindowDisplayAffinity($script:BgHwnd, 0x11)
                            $script:BgArmed = $true
                            $script:BgDelayed.Interval = [TimeSpan]::FromMilliseconds(80)
                            $script:BgDelayed.Start()
                            return
                        }
                        Capture-Bg
                        $null = [GzBlurApi]::SetWindowDisplayAffinity($script:BgHwnd, 0x00)
                        $script:BgArmed = $false
                        $script:BgBusy = $false
                        Apply-Glass
                    } catch {
                        $script:BgBusy = $false
                        $script:BgArmed = $false
                        try { [System.IO.File]::AppendAllText($script:LogPath, ('bgTick: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
                        try { $null = [GzBlurApi]::SetWindowDisplayAffinity($script:BgHwnd, 0x00) } catch { }
                    }
                })
            }
            $script:BgDelayed.Interval = [TimeSpan]::FromMilliseconds(1)
            $script:BgDelayed.Start()
        } catch {
            $script:BgBusy = $false
            try { [System.IO.File]::AppendAllText($script:LogPath, ('bgUpdate: ' + $_.Exception.Message + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    # 质感只有两档：实色 / 玻璃
    function Apply-Glass {
        try {
            $g = [string]$script:Cfg.glass
            if ($g -ne 'frost') { $g = 'solid' }
            $glassOn = ($g -eq 'frost')
            $a = [double]$script:Cfg.cardOpacity
            if ($a -gt 1) { $a = 1 }
            if ($a -lt 0.45) { $a = 0.45 }
            $b1 = 'FFFCF8'; $b2 = 'FFF6EC'
            if ($glassOn) { $b1 = 'F8FBFF'; $b2 = 'EBF3FB' }
            $ah = '{0:X2}' -f [int]([math]::Round(255 * $a))

            $wall = Get-WallBmp
            $useWall = ($null -ne $wall)
            $useShot = (-not $useWall) -and $glassOn -and ([bool]$script:Cfg.blurBg) -and ($null -ne $script:BgBmp)

            if ($useWall -or $useShot) {
                $base = $script:BgBmp
                $fit = 'fill'
                if ($useWall) { $base = $wall; $fit = 'uniform' }
                $ta = 0.30
                if ($glassOn -and $script:Cfg.blurBg) { $ta = 0.56 }
                $ta = $ta - (1.0 - $a) * 0.26
                if ($ta -lt 0.10) { $ta = 0.10 }
                if ($ta -gt 0.72) { $ta = 0.72 }
                $th = '{0:X2}' -f [int]([math]::Round(255 * $ta))
                $tb = $ta - 0.10
                if ($tb -lt 0.06) { $tb = 0.06 }
                $tl = '{0:X2}' -f [int]([math]::Round(255 * $tb))
                $brush = New-BgBrush $base ('#' + $th + 'FFFFFF') ('#' + $tl + 'FFFFFF') $fit
                $miniBrush = New-BgBrush $base ('#' + $th + 'FFFFFF') ('#' + $tl + 'FFFFFF') $fit
            } else {
                $brush = New-GradBrushA ('#' + $ah + $b1) ('#' + $ah + $b2) 0 0 1 1
                $miniBrush = New-GradBrushA ('#' + $ah + $b1) ('#' + $ah + $b2) 0.1 0 0.9 1
            }
            if ($null -ne $script:Card) { $script:Card.Background = $brush }
            if ($null -ne $script:MiniCard) { $script:MiniCard.Background = $miniBrush }

            $rimA = 1.0
            if ($glassOn) { $rimA = 0.9 }
            if ($a -lt 0.9) { $rimA = 0.75 }
            if ($null -ne $script:Card) { $script:Card.BorderBrush = (New-WhiteBrush $rimA) }
            if ($null -ne $script:MiniCard) { $script:MiniCard.BorderBrush = (New-WhiteBrush $rimA) }

            $vis = { param($el, $b) if ($null -ne $el) { $el.Visibility = if ($b) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed } } }
            & $vis $script:GlassTop $glassOn
            & $vis $script:GlassBand $false
            & $vis $script:GlassFoot $false
            & $vis $script:MiniGlassTop $glassOn
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('glass: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    function Set-GlassButtons {
        try {
            $map = @{ solid = $script:BtnGlassSolid; frost = $script:BtnGlassFrost }
            $cur = [string]$script:Cfg.glass
            if ($cur -ne 'frost') { $cur = 'solid' }
            foreach ($k in $map.Keys) {
                $bd = $map[$k]
                if ($null -eq $bd) { continue }
                if ($k -eq $cur) {
                    $bd.Background = $script:AccentBrush
                    $bd.BorderThickness = (New-Object System.Windows.Thickness(0))
                } else {
                    $bd.Background = (New-SolidBrush '#F4EAE0')
                    $bd.BorderThickness = (New-Object System.Windows.Thickness(0))
                }
                $tb = $bd.Child
                if ($null -ne $tb) {
                    $tb.Foreground = if ($k -eq $cur) { (New-SolidBrush '#FFFFFF') } else { (New-SolidBrush '#8A7A6E') }
                }
            }
        } catch { }
    }

    function Set-WindowBox([double]$w, [double]$h, [bool]$animate) {
        $script:NoShake = $true
        if ($null -ne $script:ShakeGuard) { $script:ShakeGuard.Stop(); $script:ShakeGuard.Start() } else { $script:NoShake = $false }
        $right = $script:Win.Left + $script:Win.Width
        $bottom = $script:Win.Top + $script:Win.Height
        $wa = [System.Windows.SystemParameters]::WorkArea
        $l = $right - $w
        $t = $bottom - $h
        if ($l + $w -gt $wa.Right) { $l = $wa.Right - $w - 8 }
        if ($t + $h -gt $wa.Bottom) { $t = $wa.Bottom - $h - 8 }
        if ($l -lt $wa.Left) { $l = $wa.Left + 8 }
        if ($t -lt $wa.Top) { $t = $wa.Top + 8 }

        $script:Win.Width = $w
        $script:Win.Height = $h
        $script:Win.Left = $l
        $script:Win.Top = $t
    }

    function Apply-Size([string]$mode, [bool]$persist, [bool]$animate) {
        if ($mode -ne 'mini' -and $mode -ne 'mid' -and $mode -ne 'large') { $mode = 'mid' }
        if ($persist) { $script:Cfg.size = $mode }
        $s = $script:Sizes[$mode]
        Set-WindowBox ([double]$s.w) ([double]$s.h) $false
        # 卡片尺寸锁死在本档位，避免窗口尺寸异常时被拉长
        $cw = [math]::Max(200.0, [double]$s.w - 24.0)
        $ch = [math]::Max(100.0, [double]$s.h - 24.0)
        try {
            $script:Card.Width = $cw
            $script:Card.Height = $ch
            $script:Card.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
            $script:Card.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
            $script:MiniCard.Width = $cw
            $script:MiniCard.Height = $ch
            $script:MiniCard.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
            $script:MiniCard.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        } catch { }
        if ($mode -eq 'mini') {
            $script:Card.Visibility = [System.Windows.Visibility]::Collapsed
            $script:MiniCard.Visibility = [System.Windows.Visibility]::Visible
        } else {
            $script:Card.Visibility = [System.Windows.Visibility]::Visible
            $script:MiniCard.Visibility = [System.Windows.Visibility]::Collapsed
        }
        $delta = 0.0
        if ($mode -eq 'large') { $delta = 2.0 }
        foreach ($f in $script:FontBase) {
            $el = $script:Win.FindName([string]$f.el)
            if ($null -ne $el) { $el.FontSize = [double]$f.size + $delta }
        }
        Set-SizeButtons
        Update-BgBlur
    }

    # 晃一下切迷你，再晃一下切回来
    function Toggle-Mini {
        if ($script:SettingsPanel.Visibility -eq [System.Windows.Visibility]::Visible) { Close-Settings }
        if ([string]$script:Cfg.size -eq 'mini') {
            $back = [string]$script:Cfg.sizePrev
            if ($back -ne 'mid' -and $back -ne 'large') { $back = 'mid' }
            Apply-Size $back $true $true
            Save-Cfg
            Show-Toast ('切回' + (Get-SizeName $back))
        } else {
            $script:Cfg.sizePrev = [string]$script:Cfg.size
            Apply-Size 'mini' $true $true
            Save-Cfg
            Show-Toast '收起来了，晃一下再打开'
        }
        Set-SizeButtons
    }

    function Get-SizeName([string]$m) {
        if ($m -eq 'mini') { return '迷你' }
        if ($m -eq 'large') { return '大号' }
        return '中号'
    }

    # ---------------- 刷新 ----------------
    function Update-UI {
        $now = Get-Date
        $c = $script:Cfg
        $p = $script:Plan

        # 日期 / 天气
        $weekMap = @('周日', '周一', '周二', '周三', '周四', '周五', '周六')
        $script:TxtDate.Text = $now.ToString('M月d日') + ' ' + $weekMap[[int]$now.DayOfWeek]

        $isWeekend = ($now.DayOfWeek -eq [System.DayOfWeek]::Saturday -or $now.DayOfWeek -eq [System.DayOfWeek]::Sunday)
        $isRest = ($isWeekend -and (-not $c.weekendPay)) -or (Test-RestDay $now.Date)

        if ($isRest) { $workedH = 0.0 } else { $workedH = Get-WorkedHours -plan $p -now $now -c $c }
        $amount = $workedH * $p.hourPay
        $pct = 0.0
        if ($p.hours -gt 0) { $pct = $workedH / $p.hours }
        if ($pct -lt 0) { $pct = 0 }
        if ($pct -gt 1) { $pct = 1 }

        # 累计（从入职日算起） / 本月
        $acc = Get-Accrued
        $totalAll = [double]$acc.past + $amount
        $monthTotal = [double]$acc.pastMonth + $amount
        if ($monthTotal -gt [double]$c.monthSalary) { $monthTotal = [double]$c.monthSalary }
        if ([string]::IsNullOrWhiteSpace([string]$c.hireDate)) {
            $script:TxtHire.Text = ''
        } else {
            $script:TxtHire.Text = '· 入职第 ' + $acc.hireDays + ' 天'
        }

        $script:TxtToday.Text = Fmt $amount 3
        $script:TxtHour.Text = '¥' + (Fmt $p.hourPay 2)
        $script:TxtMin.Text = '¥' + (Fmt $p.minPay 3)
        $script:TxtSec.Text = '¥' + (Fmt $p.secPay 4)

        $script:TxtMonth.Text = '本月 ¥' + (FmtMoney $monthTotal)
        $script:TxtTotal.Text = '累计 ¥' + (FmtMoney $totalAll)

        # 进度条
        $leftRatio = $pct
        if ($leftRatio -lt 0.0001) { $leftRatio = 0.0001 }
        if ($leftRatio -gt 0.9999) { $leftRatio = 0.9999 }
        $rightRatio = 1 - $leftRatio
        $script:BarTrack.ColumnDefinitions[0].Width = New-Object -TypeName 'System.Windows.GridLength' -ArgumentList @([double]$leftRatio, [System.Windows.GridUnitType]::Star)
        $script:BarTrack.ColumnDefinitions[1].Width = New-Object -TypeName 'System.Windows.GridLength' -ArgumentList @([double]$rightRatio, [System.Windows.GridUnitType]::Star)
        $script:MiniBarTrack.ColumnDefinitions[0].Width = New-Object -TypeName 'System.Windows.GridLength' -ArgumentList @([double]$leftRatio, [System.Windows.GridUnitType]::Star)
        $script:MiniBarTrack.ColumnDefinitions[1].Width = New-Object -TypeName 'System.Windows.GridLength' -ArgumentList @([double]$rightRatio, [System.Windows.GridUnitType]::Star)
        $script:TxtPct.Text = '共 ' + (Fmt $p.hours 1).TrimEnd('.0') + ' 小时'
        $script:TxtStart.Text = ([string]$c.workStart) + ' 上班'
        $script:TxtEnd.Text = ([string]$c.workEnd) + ' 下班'

        # 倒计时
        $cdText = '00:00:00'
        $miniLabel = '距离下班'
        if ($isRest) {
            $script:TxtCdLabel.Text = '今天休息'
            $cdText = '00:00:00'
            $script:TxtCdHint.Text = '不用上班，好好玩'
            $miniLabel = '今天休息'
        } elseif ($now.TimeOfDay -ge $p.we) {
            $script:TxtCdLabel.Text = '下班啦'
            $cdText = '00:00:00'
            $script:TxtCdHint.Text = '今天的钱已到账'
            $miniLabel = '已下班'
        } elseif ($now.TimeOfDay -lt $p.ws) {
            $script:TxtCdLabel.Text = '距离上班'
            $cdText = FmtSpan ($p.ws - $now.TimeOfDay)
            $script:TxtCdHint.Text = '今天能赚 ¥' + (Fmt $p.dayPay 0)
            $miniLabel = '距离上班'
        } else {
            $script:TxtCdLabel.Text = '距离下班'
            $cdText = FmtSpan ($p.we - $now.TimeOfDay)
            $script:TxtCdHint.Text = '今日进度 ' + ([int][math]::Round($pct * 100)).ToString() + '%'
            $miniLabel = '距离下班'
        }
        $script:TxtCountdown.Text = $cdText
        $script:MiniCd.Text = $cdText
        $script:MiniCdLabel.Text = $miniLabel
        $script:MiniToday.Text = '¥' + (Fmt $amount 3)

        # 成就
        $count = 0
        $lastName = ''
        $lastPrice = 0.0
        $nextName = ''
        $nextPrice = 0.0
        $hasNext = $false
        foreach ($k in $script:Perks) {
            if ($amount -ge ([double]$k.p - 0.0001)) {
                $count++
                $lastName = $k.n
                $lastPrice = [double]$k.p
            } elseif (-not $hasNext) {
                $nextName = $k.n
                $nextPrice = [double]$k.p
                $hasNext = $true
            }
        }
        if ($count -eq 0) {
            $script:TxtPerk.Text = if ($isRest) { '休息日，不赚钱' } else { '还没开张，再等等…' }
        } else {
            $script:TxtPerk.Text = $lastName
        }
        $script:TxtPerkCount.Text = ('{0} / {1}' -f $count, $script:Perks.Count)
        if ($hasNext) {
            $script:TxtNext.Text = '再赚 ¥' + (Fmt ($nextPrice - $amount) 2) + ' 解锁 ' + $nextName
        } else {
            $script:TxtNext.Text = '今日成就全部解锁，太猛了'
        }

        # 新解锁提示
        if (-not $isRest) {
            if ($script:LastPerkCount -ge 0 -and $count -gt $script:LastPerkCount) {
                Show-Toast ('又赚到 ' + $lastName + ' · ¥' + (Fmt $lastPrice 0))
                Invoke-Bounce
            }
        }
        $script:LastPerkCount = $count
    }

    function Get-SettingsHeight {
        $n = @($script:Cfg.reminders).Count
        if ($n -lt 2) { $n = 2 }
        return [double](930 + ($n - 2) * 30)
    }

    # 把界面上改过的值收回配置
    function Sync-RemindList {
        try {
            $kid = @($script:RemindList.Children)
            if ($kid.Count -eq 0) { return }
            $out = @()
            foreach ($row in $kid) {
                $c = @($row.Children)
                if ($c.Count -lt 6) { continue }
                $on = [bool]$c[0].IsChecked
                $nm = [string]$c[1].Text
                if ([string]::IsNullOrWhiteSpace($nm)) { $nm = '休息一下' }
                if ($nm.Length -gt 6) { $nm = $nm.Substring(0, 6) }
                $mv = 30.0
                if (-not [double]::TryParse([string]$c[3].Text, [ref]$mv)) { $mv = 30.0 }
                if ($mv -lt 1) { $mv = 1 }
                if ($mv -gt 600) { $mv = 600 }
                $out += [pscustomobject]@{ name = $nm; min = $mv; on = $on }
            }
            if ($out.Count -gt 0) { $script:Cfg.reminders = $out }
        } catch { }
    }

    function Refresh-RemindList {
        try {
            if ($null -eq $script:RemindList) { return }
            $script:RemindList.Children.Clear()
            $fld = $null
            try { $fld = $script:Win.FindResource('FieldBox') } catch { }
            $chk = $null
            try { $chk = $script:Win.FindResource('Chk') } catch { }
            $gray = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(156, 139, 125))
            $brown = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(138, 122, 110))

            $i = 0
            foreach ($r in @($script:Cfg.reminders)) {
                $g = New-Object System.Windows.Controls.Grid
                $g.Margin = New-Object System.Windows.Thickness(0, 0, 0, 7)
                foreach ($w in @('Auto', 'Auto', 'Auto', 'Auto', 'Auto', '*')) {
                    $cd = New-Object System.Windows.Controls.ColumnDefinition
                    if ($w -eq '*') { $cd.Width = New-Object System.Windows.GridLength(1, [System.Windows.GridUnitType]::Star) }
                    else { $cd.Width = New-Object System.Windows.GridLength(0, [System.Windows.GridUnitType]::Auto) }
                    [void]$g.ColumnDefinitions.Add($cd)
                }

                $cb = New-Object System.Windows.Controls.CheckBox
                if ($null -ne $chk) { $cb.Style = $chk }
                $cb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $cb.IsChecked = [bool]$r.on
                $cb.Margin = New-Object System.Windows.Thickness(0)
                [System.Windows.Controls.Grid]::SetColumn($cb, 0)
                [void]$g.Children.Add($cb)

                $tb = New-Object System.Windows.Controls.TextBox
                if ($null -ne $fld) { $tb.Style = $fld }
                $tb.Width = 84
                $tb.Height = 25
                $tb.FontSize = 11.5
                $tb.Padding = New-Object System.Windows.Thickness(6, 0, 6, 0)
                $tb.VerticalContentAlignment = [System.Windows.VerticalAlignment]::Center
                $tb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $tb.Text = [string]$r.name
                $tb.Margin = New-Object System.Windows.Thickness(7, 0, 0, 0)
                [System.Windows.Controls.Grid]::SetColumn($tb, 1)
                [void]$g.Children.Add($tb)

                $l1 = New-Object System.Windows.Controls.TextBlock
                $l1.Text = '每'
                $l1.FontSize = 10.5
                $l1.Foreground = $gray
                $l1.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $l1.Margin = New-Object System.Windows.Thickness(6, 0, 4, 0)
                [System.Windows.Controls.Grid]::SetColumn($l1, 2)
                [void]$g.Children.Add($l1)

                $mb = New-Object System.Windows.Controls.TextBox
                if ($null -ne $fld) { $mb.Style = $fld }
                $mb.Width = 38
                $mb.Height = 25
                $mb.FontSize = 11.5
                $mb.Padding = New-Object System.Windows.Thickness(0, 0, 0, 0)
                $mb.TextAlignment = [System.Windows.TextAlignment]::Center
                $mb.VerticalContentAlignment = [System.Windows.VerticalAlignment]::Center
                $mb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $mb.Text = ([double]$r.min).ToString('0', [System.Globalization.CultureInfo]::InvariantCulture)
                [System.Windows.Controls.Grid]::SetColumn($mb, 3)
                [void]$g.Children.Add($mb)

                $l2 = New-Object System.Windows.Controls.TextBlock
                $l2.Text = '分钟'
                $l2.FontSize = 10.5
                $l2.Foreground = $gray
                $l2.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $l2.Margin = New-Object System.Windows.Thickness(4, 0, 0, 0)
                [System.Windows.Controls.Grid]::SetColumn($l2, 4)
                [void]$g.Children.Add($l2)

                $del = New-Object System.Windows.Controls.Border
                $del.Width = 18
                $del.Height = 18
                $del.CornerRadius = New-Object System.Windows.CornerRadius(9)
                $del.Background = New-Object System.Windows.Media.SolidColorBrush([System.Windows.Media.Color]::FromRgb(246, 238, 230))
                $del.Cursor = [System.Windows.Input.Cursors]::Hand
                $del.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Right
                $del.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $del.Tag = $i
                $dt = New-Object System.Windows.Controls.TextBlock
                $dt.Text = '✕'
                $dt.FontSize = 8.5
                $dt.Foreground = $brown
                $dt.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
                $dt.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
                $del.Child = $dt
                $del.Add_MouseLeftButtonUp({
                    try {
                        $k = [int]$this.Tag
                        Sync-RemindList
                        $lst = @($script:Cfg.reminders)
                        if ($lst.Count -le 1) { return }
                        $new = @()
                        for ($q = 0; $q -lt $lst.Count; $q++) { if ($q -ne $k) { $new += $lst[$q] } }
                        $script:Cfg.reminders = $new
                        Refresh-RemindList
                        Set-WindowBox ([double]$script:SettingsBox.w) (Get-SettingsHeight) $false
                    } catch { }
                })
                [System.Windows.Controls.Grid]::SetColumn($del, 5)
                [void]$g.Children.Add($del)

                [void]$script:RemindList.Children.Add($g)
                $i++
            }

            if ($null -ne $script:BtnAddRemind) {
                $script:BtnAddRemind.Visibility = if ($i -ge 6) { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible }
            }
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('remindlist: ' + $_.Exception.Message + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    function Set-WallText {
        try {
            $p = [string]$script:Cfg.bgImage
            if ([string]::IsNullOrWhiteSpace($p)) { $script:TxtWall.Text = '选图片'; return }
            $n = [System.IO.Path]::GetFileNameWithoutExtension($p)
            if ([string]::IsNullOrWhiteSpace($n)) { $n = '已选' }
            if ($n.Length -gt 8) { $n = $n.Substring(0, 8) + '…' }
            $script:TxtWall.Text = $n
        } catch { }
    }

    function Fill-Settings {
        $script:TSalary.Text = ([double]$script:Cfg.monthSalary).ToString('0.##', [System.Globalization.CultureInfo]::InvariantCulture)
        $script:TDays.Text = ([double]$script:Cfg.workDays).ToString('0.##', [System.Globalization.CultureInfo]::InvariantCulture)
        $script:TStart.Text = [string]$script:Cfg.workStart
        $script:TEnd.Text = [string]$script:Cfg.workEnd
        $script:TLunchS.Text = [string]$script:Cfg.lunchStart
        $script:TLunchE.Text = [string]$script:Cfg.lunchEnd
        $script:THire.Text = [string]$script:Cfg.hireDate
        $script:CbLunch.IsChecked = [bool]$script:Cfg.deductLunch
        $script:CbWeekend.IsChecked = [bool]$script:Cfg.weekendPay
        $script:CbTop.IsChecked = [bool]$script:Cfg.topMost
        $script:CbAuto.IsChecked = [bool]$script:Cfg.autoStart
        $script:CbBlurBg.IsChecked = [bool]$script:Cfg.blurBg
        Set-WallText
        $op = [double]$script:Cfg.cardOpacity
        if ($op -le 0) { $op = 1 }
        if ($op -gt 1) { $op = 1 }
        $script:SlOpacity.Value = [math]::Round($op * 100)
        $script:TxtOpacity.Text = ('{0}%' -f [int][math]::Round($op * 100))
        Set-GlassButtons
        Refresh-RemindList
        $script:TxtErr.Text = ''
        $script:DpRest.SelectedDate = (Get-Date).Date
        Refresh-RestChips
        Set-SizeButtons
        Set-ThemeButtons
    }

    function Open-Settings {
        try {
            if ($script:SettingsPanel.Visibility -eq [System.Windows.Visibility]::Visible) { return }
            $script:SettingsTemp = $true
            Fill-Settings
            $script:SettingsPanel.Visibility = [System.Windows.Visibility]::Visible
            Set-WindowBox ([double]$script:SettingsBox.w) (Get-SettingsHeight) $false
            # 首次显示时 WPF 布局可能把尺寸覆盖回去，补一次
            if ($null -eq $script:SizeFix) {
                $script:SizeFix = New-Object System.Windows.Threading.DispatcherTimer
                $script:SizeFix.Interval = [TimeSpan]::FromMilliseconds(70)
                $script:SizeFix.Add_Tick({
                    $script:SizeFix.Stop()
                    try {
                        if ($script:SettingsPanel.Visibility -eq [System.Windows.Visibility]::Visible) {
                            Set-WindowBox ([double]$script:SettingsBox.w) (Get-SettingsHeight) $false
                        }
                    } catch { }
                })
            }
            $script:SizeFix.Stop()
            $script:SizeFix.Start()
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('openSettings: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    function Close-Settings {
        try {
            if ($script:SettingsPanel.Visibility -ne [System.Windows.Visibility]::Visible) { return }
            $script:SettingsTemp = $false
            $script:SettingsPanel.Visibility = [System.Windows.Visibility]::Collapsed
            $script:SettingsPanel.Opacity = 1.0
            Apply-Size ([string]$script:Cfg.size) $false $false
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('closeSettings: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    # ---------------- 拖动 ----------------
    $script:DragPoint = $null
    $dragDown = {
        param($s, $e)
        $script:DragPoint = $e.GetPosition($script:Win)
        $script:PendingToggle = $false
    }
    $dragMove = {
        param($s, $e)
        if ($null -ne $script:DragPoint -and $e.LeftButton -eq [System.Windows.Input.MouseButtonState]::Pressed) {
            $pos = $e.GetPosition($script:Win)
            if ([math]::Abs($pos.X - $script:DragPoint.X) -gt 4 -or [math]::Abs($pos.Y - $script:DragPoint.Y) -gt 4) {
                $script:DragPoint = $null
                # 模态拖动期间改窗口尺寸会被系统覆盖，所以晃完松手再切档
                $script:DragBusy = $true
                try { $script:Win.DragMove() } catch { }
                $script:DragBusy = $false
                if ($script:PendingToggle) {
                    $script:PendingToggle = $false
                    Toggle-Mini
                }
            }
        }
    }
    $script:DragArea.Add_MouseLeftButtonDown($dragDown)
    $script:DragArea.Add_MouseMove($dragMove)
    $script:MiniDrag.Add_MouseLeftButtonDown($dragDown)
    $script:MiniDrag.Add_MouseMove($dragMove)

    # ---------------- 晃动切换 ----------------
    $script:ShakeX = [double]$script:Win.Left
    $script:ShakeAnchor = [double]$script:Win.Left
    $script:ShakeDir = 0
    $script:ShakeCount = 0
    $script:ShakeLast = [DateTime]::MinValue
    $script:NoShake = $false
    $script:DragBusy = $false
    $script:PendingToggle = $false
    $script:ShakeGuard = New-Object System.Windows.Threading.DispatcherTimer
    $script:ShakeGuard.Interval = [TimeSpan]::FromMilliseconds(1300)
    $script:ShakeGuard.Add_Tick({
        $script:NoShake = $false
        $script:ShakeX = [double]$script:Win.Left
        $script:ShakeAnchor = [double]$script:Win.Left
        $script:ShakeCount = 0
        $script:ShakeDir = 0
        $script:ShakeGuard.Stop()
    })

    # 窗口挪停后重抓一次背景
    $script:BgMove = New-Object System.Windows.Threading.DispatcherTimer
    $script:BgMove.Interval = [TimeSpan]::FromMilliseconds(450)
    $script:BgMove.Add_Tick({ $script:BgMove.Stop(); Update-BgBlur })

    $script:Win.Add_LocationChanged({
        try {
            if ($null -ne $script:BgMove) { $script:BgMove.Stop(); $script:BgMove.Start() }
            if ($script:NoShake) { $script:ShakeX = [double]$script:Win.Left; $script:ShakeAnchor = [double]$script:Win.Left; return }
            # 只有人手按住窗口拖动时才算晃，程序自己改位置/尺寸一律不算
            if ([System.Windows.Input.Mouse]::LeftButton -ne [System.Windows.Input.MouseButtonState]::Pressed) {
                $script:ShakeX = [double]$script:Win.Left
                $script:ShakeAnchor = [double]$script:Win.Left
                $script:ShakeCount = 0
                $script:ShakeDir = 0
                return
            }
            $now = [DateTime]::Now
            $dx = [double]$script:Win.Left - [double]$script:ShakeX
            $script:ShakeX = [double]$script:Win.Left
            if ([math]::Abs($dx) -lt 3) { return }
            $dir = 1
            if ($dx -lt 0) { $dir = -1 }
            if (($now - $script:ShakeLast).TotalMilliseconds -gt 1000) {
                $script:ShakeCount = 0
                $script:ShakeDir = 0
                $script:ShakeAnchor = [double]$script:Win.Left
            }
            if ($dir -ne $script:ShakeDir) {
                if ($script:ShakeDir -ne 0) {
                    $amp = [math]::Abs([double]$script:Win.Left - $script:ShakeAnchor)
                    if ($amp -ge 18) { $script:ShakeCount = $script:ShakeCount + 1 }
                    $script:ShakeAnchor = [double]$script:Win.Left
                }
                $script:ShakeDir = $dir
            }
            $script:ShakeLast = $now
            if ($script:ShakeCount -ge 2) {
                $script:ShakeCount = 0
                $script:ShakeDir = 0
                $script:NoShake = $true
                $script:ShakeGuard.Stop()
                $script:ShakeGuard.Start()
                if ($script:DragBusy) { $script:PendingToggle = $true } else { Toggle-Mini }
            }
        } catch { }
    })

    $script:MascotHost.Add_MouseLeftButtonUp({
        $script:QuoteIdx = ($script:QuoteIdx + 1) % $script:Quotes.Count
        $script:TxtSub.Text = $script:Quotes[$script:QuoteIdx]
        Invoke-Bounce
    })

    $script:BtnClose.Add_MouseLeftButtonUp({ $script:Win.Close() })
    $script:MiniClose.Add_MouseLeftButtonUp({ $script:Win.Close() })
    $script:BtnSettings.Add_MouseLeftButtonUp({ Open-Settings })
    $script:MiniSettings.Add_MouseLeftButtonUp({ Open-Settings })
    $script:BtnSettingsClose.Add_MouseLeftButtonUp({ Close-Settings })
    $script:BtnCancel.Add_MouseLeftButtonUp({ Close-Settings })
    $script:BtnQuit.Add_MouseLeftButtonUp({ $script:Win.Close() })

    $script:BtnSizeMini.Add_MouseLeftButtonUp({
        $script:Cfg.size = 'mini'
        Set-SizeButtons
        Save-Cfg
    })
    $script:BtnSizeMid.Add_MouseLeftButtonUp({
        $script:Cfg.size = 'mid'
        Set-SizeButtons
        Save-Cfg
    })
    $script:BtnSizeLarge.Add_MouseLeftButtonUp({
        $script:Cfg.size = 'large'
        Set-SizeButtons
        Save-Cfg
    })

    $script:BtnAddRest.Add_MouseLeftButtonUp({
        try {
            $d = $script:DpRest.SelectedDate
            if ($null -eq $d) { $d = (Get-Date).Date }
            $k = ([datetime]$d).ToString('yyyy-MM-dd')
            $list = @($script:Cfg.restDays)
            if (@($list | Where-Object { [string]$_ -eq $k }).Count -gt 0) {
                Show-Toast (([datetime]$d).ToString('M月d日') + ' 已经是休息日')
            } else {
                $script:Cfg.restDays = @(@($list) + $k | Sort-Object)
                Show-Toast (([datetime]$d).ToString('M月d日') + ' 记为休息')
            }
            $script:AccCache = $null
            Save-Cfg
            Refresh-RestChips
            Update-UI
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('restadd: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    })

    $script:BtnAddRemind.Add_MouseLeftButtonUp({
        try {
            Sync-RemindList
            $lst = @($script:Cfg.reminders)
            if ($lst.Count -ge 6) { return }
            $script:Cfg.reminders = @(@($lst) + [pscustomobject]@{ name = '新提醒'; min = 60.0; on = $true })
            Refresh-RemindList
            Set-WindowBox ([double]$script:SettingsBox.w) (Get-SettingsHeight) $false
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('remindadd: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    })

    $script:BtnWall.Add_MouseLeftButtonUp({
        try {
            $dlg = New-Object Microsoft.Win32.OpenFileDialog
            $dlg.Title = '选一张背景图'
            $dlg.Filter = '图片|*.jpg;*.jpeg;*.png;*.bmp;*.gif'
            if ($dlg.ShowDialog() -eq $true) {
                $script:Cfg.bgImage = [string]$dlg.FileName
                $script:WallBmp = $null
                $script:WallKey = ''
                $script:BgBmp = $null
                Set-WallText
                Apply-Glass
                Save-Cfg
            }
        } catch { }
    })
    $script:BtnWallClear.Add_MouseLeftButtonUp({
        try {
            $script:Cfg.bgImage = ''
            $script:WallBmp = $null
            $script:WallKey = ''
            Set-WallText
            Apply-Glass
            Save-Cfg
            Update-BgBlur
        } catch { }
    })

    $script:BtnGlassSolid.Add_MouseLeftButtonUp({
        try {
            $script:Cfg.glass = 'solid'
            Apply-Glass
            Set-GlassButtons
            Save-Cfg
            Update-BgBlur
        } catch { }
    })
    $script:BtnGlassFrost.Add_MouseLeftButtonUp({
        try {
            $script:Cfg.glass = 'frost'
            Apply-Glass
            Set-GlassButtons
            Save-Cfg
            Update-BgBlur
        } catch { }
    })

    $script:SlOpacity.Add_ValueChanged({
        try {
            $v = [double]$script:SlOpacity.Value
            $script:TxtOpacity.Text = ('{0}%' -f [int][math]::Round($v))
            $script:Cfg.cardOpacity = $v / 100.0
            Apply-Glass
        } catch { }
    })
    $script:SlOpacity.Add_LostMouseCapture({
        try { Save-Cfg } catch { }
    })

    $script:BtnThemeOrange.Add_MouseLeftButtonUp({
        $script:Cfg.theme = 'orange'
        Apply-Theme 'orange'
        Set-ThemeButtons
        Save-Cfg
    })
    $script:BtnThemeGreen.Add_MouseLeftButtonUp({
        try {
            $script:Cfg.theme = 'green'
            Apply-Theme 'green'
            Set-ThemeButtons
            Save-Cfg
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('theme: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    })
    $script:BtnThemeBlue.Add_MouseLeftButtonUp({
        $script:Cfg.theme = 'blue'
        Apply-Theme 'blue'
        Set-ThemeButtons
        Save-Cfg
    })

    # 自定义色块
    $script:SwatchColors = @('#FF9AAE', '#E7B04F', '#A8C25D', '#79BFA2', '#68B2C8', '#6E9BD6', '#8A8CDF', '#B389D9', '#CF8F9E', '#9C8C7E')
    foreach ($hex in $script:SwatchColors) {
        $sw = New-Object System.Windows.Controls.Border
        $sw.Width = 20
        $sw.Height = 20
        $sw.CornerRadius = (New-Object System.Windows.CornerRadius(10))
        $sw.Background = (New-SolidBrush $hex)
        $sw.Cursor = [System.Windows.Input.Cursors]::Hand
        $sw.HorizontalAlignment = [System.Windows.HorizontalAlignment]::Center
        $sw.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $sw.BorderThickness = (New-Object System.Windows.Thickness(0))
        $sw.Tag = $hex
        $sw.Add_MouseLeftButtonUp({
            try {
                $hx = [string]$this.Tag
                $script:Cfg.theme = 'custom'
                $script:Cfg.themeCustom = $hx
                Apply-Theme 'custom'
                Set-ThemeButtons
                Save-Cfg
            } catch {
                try { [System.IO.File]::AppendAllText($script:LogPath, ('swatch: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
            }
        })
        $null = $script:CustomHost.Children.Add($sw)
    }

    $script:BtnSave.Add_MouseLeftButtonUp({
        $err = ''
        $salary = 0.0
        $days = 0.0
        $ts = [TimeSpan]::Zero
        $te = [TimeSpan]::Zero
        $ls2 = [TimeSpan]::Zero
        $le2 = [TimeSpan]::Zero

        if (-not [double]::TryParse($script:TSalary.Text.Trim(), [ref]$salary) -or $salary -le 0) { $err = '月薪要填大于 0 的数字' }
        elseif (-not [double]::TryParse($script:TDays.Text.Trim(), [ref]$days) -or $days -le 0 -or $days -gt 31) { $err = '每月工作日填 1 ~ 31 之间的数字' }
        elseif (-not [TimeSpan]::TryParse($script:TStart.Text.Trim(), [ref]$ts)) { $err = '上班时间格式像 09:00' }
        elseif (-not [TimeSpan]::TryParse($script:TEnd.Text.Trim(), [ref]$te)) { $err = '下班时间格式像 18:00' }
        elseif ($te -le $ts) { $err = '下班时间要晚于上班时间' }
        elseif (-not [TimeSpan]::TryParse($script:TLunchS.Text.Trim(), [ref]$ls2)) { $err = '午休开始格式像 12:00' }
        elseif (-not [TimeSpan]::TryParse($script:TLunchE.Text.Trim(), [ref]$le2)) { $err = '午休结束格式像 13:00' }

        $hire = [datetime]::MinValue
        $hireParsed = $false
        $hireText = $script:THire.Text.Trim().Replace('/', '-').Replace('.', '-')
        if ($hireText -ne '') {
            if ([datetime]::TryParse($hireText, [ref]$hire)) {
                $hireParsed = $true
                if ($hire.Date -gt (Get-Date).Date) { $err = '入职日期不能晚于今天' }
            } else {
                $err = '入职日期格式像 2026-12-11'
            }
        }

        if ($err -ne '') { $script:TxtErr.Text = $err; return }

        $script:Cfg.monthSalary = $salary
        $script:Cfg.workDays = $days
        $script:Cfg.workStart = $script:TStart.Text.Trim()
        $script:Cfg.workEnd = $script:TEnd.Text.Trim()
        $script:Cfg.lunchStart = $script:TLunchS.Text.Trim()
        $script:Cfg.lunchEnd = $script:TLunchE.Text.Trim()
        $script:Cfg.deductLunch = [bool]$script:CbLunch.IsChecked
        $script:Cfg.weekendPay = [bool]$script:CbWeekend.IsChecked
        $script:Cfg.topMost = [bool]$script:CbTop.IsChecked

        if ($hireParsed) { $script:Cfg.hireDate = $hire.ToString('yyyy-MM-dd') }

        $wasAuto = [bool]$script:Cfg.autoStart
        $script:Cfg.autoStart = [bool]$script:CbAuto.IsChecked
        if ($wasAuto -ne $script:Cfg.autoStart) { $null = Set-AutoStart $script:Cfg.autoStart }

        Sync-RemindList
        Sync-RemindClock
        $script:Cfg.cardOpacity = [double]$script:SlOpacity.Value / 100.0
        $script:Cfg.blurBg = [bool]$script:CbBlurBg.IsChecked
        if (-not $script:Cfg.blurBg) { $script:BgBmp = $null }
        Apply-Glass
        Set-GlassButtons

        $script:Win.Topmost = [bool]$script:Cfg.topMost
        $script:Plan = Get-Plan $script:Cfg
        $script:AccCache = $null
        Save-Cfg
        $script:LastPerkCount = -1
        Update-UI
        Close-Settings
    })

    $script:Win.Add_Closing({
        $script:Cfg.x = [double]$script:Win.Left
        $script:Cfg.y = [double]$script:Win.Top
        Save-Cfg
    })

    # ---------------- 灵动岛提醒（在悬浮面板内部展开） ----------------
    $script:IslandKind = ''

    function Get-IslandSet {
        try {
            if ($script:MiniCard.Visibility -eq [System.Windows.Visibility]::Visible) {
                $mw = 194.0
                try { if ($script:MiniDrag.ActualWidth -gt 40) { $mw = [double]$script:MiniDrag.ActualWidth } } catch { }
                return @{
                    box = $script:MiniIsland; inner = $script:MiniIslandInner
                    text = $script:MiniIslandText; btnTxt = $script:MiniIslandBtnText
                    glyph = $null; glyphHost = $null; maxw = $mw; h = 22.0; w0 = 26.0; h0 = 10.0
                }
            }
            $cw = 272.0
            try { if ($script:DragArea.ActualWidth -gt 60) { $cw = [double]$script:DragArea.ActualWidth } } catch { }
            return @{
                box = $script:Island; inner = $script:IslandInner
                text = $script:IslandText; btnTxt = $script:IslandBtnText
                glyph = $script:IslandGlyph; glyphHost = $script:IslandGlyphHost
                maxw = $cw; h = 34.0; w0 = 30.0; h0 = 12.0
            }
        } catch { return $null }
    }

    function Show-Island([string]$glyph, [string]$text, [string]$btn, [string]$hex, [string]$kind) {
        try {
            $s = Get-IslandSet
            if ($null -eq $s) { return }
            $script:IslandKind = $kind
            if ($null -ne $s.glyph) {
                $s.glyph.Text = $glyph
                $s.glyphHost.Background = (New-SolidBrush $hex)
            }
            $s.text.Text = $text
            $s.btnTxt.Text = $btn

            $s.box.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $null)
            $s.box.BeginAnimation([System.Windows.FrameworkElement]::HeightProperty, $null)
            $s.inner.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
            $s.box.Visibility = [System.Windows.Visibility]::Visible
            $s.box.Width = $s.w0
            $s.box.Height = $s.h0
            $s.inner.Opacity = 0.0

            # 撑满整行，文字才显示得全
            $tw = [double]$s.maxw
            $s.box.Width = $s.w0
            $s.inner.Opacity = 0.0

            $back = New-Object System.Windows.Media.Animation.BackEase
            $back.Amplitude = 0.3
            $back.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseOut
            $dur = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(420))
            $a1 = New-Object System.Windows.Media.Animation.DoubleAnimation
            $a1.To = $tw; $a1.Duration = $dur; $a1.EasingFunction = $back
            $s.box.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $a1)
            $a2 = New-Object System.Windows.Media.Animation.DoubleAnimation
            $a2.To = $s.h; $a2.Duration = $dur; $a2.EasingFunction = $back
            $s.box.BeginAnimation([System.Windows.FrameworkElement]::HeightProperty, $a2)
            $a3 = New-Object System.Windows.Media.Animation.DoubleAnimation
            $a3.To = 1.0
            $a3.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(220))
            $a3.BeginTime = [TimeSpan]::FromMilliseconds(110)
            $s.inner.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $a3)

            if ($null -eq $script:IslandTimer) {
                $script:IslandTimer = New-Object System.Windows.Threading.DispatcherTimer
                $script:IslandTimer.Add_Tick({ Hide-Island })
            }
            $script:IslandTimer.Interval = [TimeSpan]::FromMilliseconds(7000)
            $script:IslandTimer.Stop()
            $script:IslandTimer.Start()
        } catch {
            try { [System.IO.File]::AppendAllText($script:LogPath, ('island: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace + "`r`n"), [System.Text.Encoding]::UTF8) } catch { }
        }
    }

    function Hide-Island {
        try {
            if ($null -ne $script:IslandTimer) { $script:IslandTimer.Stop() }
            $s = Get-IslandSet
            if ($null -eq $s) { return }
            if ($s.box.Visibility -ne [System.Windows.Visibility]::Visible) { return }
            $e = New-Object System.Windows.Media.Animation.CubicEase
            $e.EasingMode = [System.Windows.Media.Animation.EasingMode]::EaseIn
            $dur = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(230))
            $o = New-Object System.Windows.Media.Animation.DoubleAnimation
            $o.To = 0.0
            $o.Duration = New-Object System.Windows.Duration([TimeSpan]::FromMilliseconds(120))
            $s.inner.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $o)
            $w = New-Object System.Windows.Media.Animation.DoubleAnimation
            $w.To = $s.w0; $w.Duration = $dur; $w.EasingFunction = $e
            $w.BeginTime = [TimeSpan]::FromMilliseconds(50)
            $s.box.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $w)
            $h = New-Object System.Windows.Media.Animation.DoubleAnimation
            $h.To = $s.h0; $h.Duration = $dur; $h.EasingFunction = $e
            $h.BeginTime = [TimeSpan]::FromMilliseconds(50)
            $s.box.BeginAnimation([System.Windows.FrameworkElement]::HeightProperty, $h)

            if ($null -eq $script:HideTimer) {
                $script:HideTimer = New-Object System.Windows.Threading.DispatcherTimer
                $script:HideTimer.Interval = [TimeSpan]::FromMilliseconds(330)
                $script:HideTimer.Add_Tick({
                    $script:HideTimer.Stop()
                    try {
                        $q = Get-IslandSet
                        if ($null -eq $q) { return }
                        $q.box.BeginAnimation([System.Windows.FrameworkElement]::WidthProperty, $null)
                        $q.box.BeginAnimation([System.Windows.FrameworkElement]::HeightProperty, $null)
                        $q.inner.BeginAnimation([System.Windows.UIElement]::OpacityProperty, $null)
                        $q.box.Width = $q.w0
                        $q.box.Height = $q.h0
                        $q.inner.Opacity = 0.0
                        $q.box.Visibility = [System.Windows.Visibility]::Collapsed
                    } catch { }
                })
            }
            $script:HideTimer.Stop()
            $script:HideTimer.Start()
        } catch { }
    }

    # 点一下就当作已经照做了
    $script:IslandBtn.Add_MouseLeftButtonUp({
        try {
            if ($script:IslandKind -eq 'remind') {
                $k = [int]$script:IslandIdx
                $a = @($script:RemindLast)
                if ($k -ge 0 -and $k -lt $a.Count) { $a[$k] = Get-Date; $script:RemindLast = $a }
            }
            Hide-Island
        } catch { }
    })

    $script:MiniIslandBtn.Add_MouseLeftButtonUp({
        try {
            if ($script:IslandKind -eq 'remind') {
                $k = [int]$script:IslandIdx
                $a = @($script:RemindLast)
                if ($k -ge 0 -and $k -lt $a.Count) { $a[$k] = Get-Date; $script:RemindLast = $a }
            }
            Hide-Island
        } catch { }
    })

    $script:RemindLast = @()
    $script:IslandIdx = -1
    $script:IslandKind = ''

    function Sync-RemindClock {
        try {
            $n = @($script:Cfg.reminders).Count
            $a = @($script:RemindLast)
            $now = Get-Date
            $out = @()
            for ($i = 0; $i -lt $n; $i++) {
                if ($i -lt $a.Count) { $out += $a[$i] } else { $out += $now }
            }
            $script:RemindLast = $out
        } catch { }
    }

    $script:RemindColors = @('#6FA8C7', '#E1A46B', '#8FB98A', '#B389D9', '#D98F9E', '#7FA6D9')

    $script:RemindTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:RemindTimer.Interval = [TimeSpan]::FromMilliseconds(20000)
    $script:RemindTimer.Add_Tick({
        try {
            $c = $script:Cfg
            $now = Get-Date
            $p = $script:Plan
            $isWeekend = ($now.DayOfWeek -eq [System.DayOfWeek]::Saturday -or $now.DayOfWeek -eq [System.DayOfWeek]::Sunday)
            if (($isWeekend -and (-not $c.weekendPay)) -or (Test-RestDay $now.Date)) { return }
            if ($now.TimeOfDay -lt $p.ws -or $now.TimeOfDay -ge $p.we) { return }
            $q = Get-IslandSet
            if ($null -ne $q -and $q.box.Visibility -eq [System.Windows.Visibility]::Visible) { return }
            if ($script:SettingsTemp) { return }
            $list = @($c.reminders)
            Sync-RemindClock
            $last = @($script:RemindLast)
            for ($i = 0; $i -lt $list.Count; $i++) {
                $r = $list[$i]
                if (-not [bool]$r.on) { continue }
                $gap = [double]$r.min
                if ($gap -lt 1) { $gap = 1 }
                if ($i -ge $last.Count) { continue }
                if (($now - [datetime]$last[$i]).TotalMinutes -lt $gap) { continue }
                $nm = [string]$r.name
                if ([string]::IsNullOrWhiteSpace($nm)) { $nm = '休息一下' }
                $g = $nm.Substring(0, 1)
                $col = $script:RemindColors[$i % $script:RemindColors.Count]
                $a = @($script:RemindLast)
                $a[$i] = $now
                $script:RemindLast = $a
                $script:IslandIdx = $i
                Show-Island $g ('该' + $nm + '了') '好啦' $col 'remind'
                return
            }
        } catch { }
    })

    # ---------------- 计时器 ----------------
    $script:Timer = New-Object System.Windows.Threading.DispatcherTimer
    $script:Timer.Interval = [TimeSpan]::FromMilliseconds(150)
    $script:Timer.Add_Tick({ try { Update-UI } catch { } })

    $script:BlinkTimer = New-Object System.Windows.Threading.DispatcherTimer
    $script:BlinkTimer.Interval = [TimeSpan]::FromMilliseconds(3400)
    $script:BlinkTimer.Add_Tick({
        if ((Get-Random -Minimum 0 -Maximum 10) -lt 6) { Invoke-Blink }
    })

    # ---------------- 启动 ----------------
    $script:Win.Topmost = [bool]$script:Cfg.topMost

    $wa = [System.Windows.SystemParameters]::WorkArea
    $x = [double]$script:Cfg.x
    $y = [double]$script:Cfg.y
    $w0 = [double]$script:Win.Width
    $h0 = [double]$script:Win.Height
    if ($x -lt 0 -or $y -lt 0) {
        $x = $wa.Right - $w0 - 24
        $y = $wa.Bottom - $h0 - 24
    }
    if ($x + $w0 -gt $wa.Right) { $x = $wa.Right - $w0 - 8 }
    if ($y + $h0 -gt $wa.Bottom) { $y = $wa.Bottom - $h0 - 8 }
    if ($x -lt $wa.Left) { $x = $wa.Left + 8 }
    if ($y -lt $wa.Top) { $y = $wa.Top + 8 }
    $script:Win.Left = $x
    $script:Win.Top = $y

    $script:Win.Add_Loaded({
        try {
            Apply-Theme ([string]$script:Cfg.theme)
            Apply-Glass
            Set-GlassButtons
            Apply-Size ([string]$script:Cfg.size) $false $false
            Update-UI
            $script:Timer.Start()
            $script:BlinkTimer.Start()
            Sync-RemindClock
            $script:RemindTimer.Start()
            # 背景磨砂：隔一会儿重抓一次，桌面变了也能跟上
            $script:BgTimer = New-Object System.Windows.Threading.DispatcherTimer
            $script:BgTimer.Interval = [TimeSpan]::FromMilliseconds(2600)
            $script:BgTimer.Add_Tick({ Update-BgBlur })
            $script:BgTimer.Start()
            # 第一次用（没有配置文件）就先把设置摊开，让人知道要填工资
            if ($script:FirstRun) {
                $script:FirstTimer = New-Object System.Windows.Threading.DispatcherTimer
                $script:FirstTimer.Interval = [TimeSpan]::FromMilliseconds(600)
                $script:FirstTimer.Add_Tick({
                    $script:FirstTimer.Stop()
                    try { Open-Settings } catch { }
                })
                $script:FirstTimer.Start()
            }
        } catch {
            $m = 'Loaded: ' + $_.Exception.Message + "`r`n" + $_.ScriptStackTrace
            try { [System.IO.File]::WriteAllText($script:LogPath, $m, [System.Text.Encoding]::UTF8) } catch { }
        }
    })

    $null = $script:Win.ShowDialog()
}
catch {
    $msg = $_.Exception.Message + "`r`n" + $_.ScriptStackTrace
    try { [System.IO.File]::WriteAllText($script:LogPath, $msg, [System.Text.Encoding]::UTF8) } catch { }
}