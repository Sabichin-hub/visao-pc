\xef\xbb\xbf# Visão PC v1.2.0 - Menu compacto (todas as funções, botões sempre acessíveis)
# Copyright (c) 2026 Wagner Guimaraes Cilento Junior (GitHub: Sabichin-hub)
param([switch]$IniciarServicosArranque)
$script:PackageRoot = Split-Path $PSScriptRoot -Parent

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Visão PC v1.2.0" Width="776" Height="686" MinWidth="656" MinHeight="526" WindowStartupLocation="CenterScreen"
 FontFamily="Segoe UI" FontSize="12" Foreground="#17242B" Background="#F4F7F8">
 <Window.Resources>
  <Style x:Key="Card" TargetType="Border"><Setter Property="Background" Value="White"/><Setter Property="BorderBrush" Value="#D7E1E5"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="10"/><Setter Property="Padding" Value="12,10"/><Setter Property="Margin" Value="0,0,0,10"/></Style>
  <Style x:Key="H2" TargetType="TextBlock"><Setter Property="FontSize" Value="11"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#52707B"/><Setter Property="Margin" Value="0,0,0,8"/></Style>
  <Style x:Key="Small" TargetType="TextBlock"><Setter Property="FontSize" Value="11"/><Setter Property="Foreground" Value="#6B7D85"/></Style>
  <Style x:Key="State" TargetType="TextBlock"><Setter Property="FontSize" Value="11"/><Setter Property="Foreground" Value="#15803D"/><Setter Property="VerticalAlignment" Value="Center"/><Setter Property="HorizontalAlignment" Value="Right"/></Style>
  <Style TargetType="CheckBox">
   <Setter Property="VerticalAlignment" Value="Center"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="CheckBox">
    <Grid Background="Transparent"><Grid.ColumnDefinitions><ColumnDefinition Width="16"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
     <Border x:Name="Box" Width="16" Height="16" CornerRadius="4" Background="White" BorderBrush="#9FB3BA" BorderThickness="1" VerticalAlignment="Center">
      <Path x:Name="Tick" Data="M3,8 L6.5,11.5 L13,4" Stroke="White" StrokeThickness="2" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed"/>
     </Border>
     <ContentPresenter Grid.Column="2" VerticalAlignment="Center"/>
    </Grid>
    <ControlTemplate.Triggers>
     <Trigger Property="IsChecked" Value="True"><Setter TargetName="Box" Property="Background" Value="#0F766E"/><Setter TargetName="Box" Property="BorderBrush" Value="#0F766E"/><Setter TargetName="Tick" Property="Visibility" Value="Visible"/></Trigger>
    </ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="TextBox">
   <Setter Property="FontSize" Value="12"/><Setter Property="Padding" Value="0"/><Setter Property="VerticalContentAlignment" Value="Center"/><Setter Property="BorderBrush" Value="#BCCBD1"/><Setter Property="Background" Value="White"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
    <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6">
     <ScrollViewer x:Name="PART_ContentHost" Margin="7,0,7,0" VerticalAlignment="Stretch"/>
    </Border></ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="Btn" TargetType="Button">
   <Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#17242B"/><Setter Property="Background" Value="White"/><Setter Property="BorderBrush" Value="#AEBFC6"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="6,0"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="#AEBFC6" BorderThickness="1" CornerRadius="7">
     <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
    </Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#EEF6F5"/></Trigger><Trigger Property="IsPressed" Value="True"><Setter TargetName="B" Property="Background" Value="#DDEBE8"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="MiniBtn" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Width" Value="25"/><Setter Property="Height" Value="24"/><Setter Property="FontSize" Value="11"/><Setter Property="Padding" Value="0"/><Setter Property="Margin" Value="4,0,0,0"/><Setter Property="VerticalAlignment" Value="Center"/></Style>
  <Style x:Key="MainBtn" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Background" Value="#0F766E"/><Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/></Style>
  <Style x:Key="Chip" TargetType="ToggleButton">
   <Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#17242B"/><Setter Property="Background" Value="White"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="10,5"/><Setter Property="Margin" Value="0,0,6,0"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ToggleButton">
    <Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="#B9C8CE" BorderThickness="1" CornerRadius="14">
     <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
    </Border>
    <ControlTemplate.Triggers><Trigger Property="IsChecked" Value="True"><Setter TargetName="B" Property="Background" Value="#EEF6F5"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style TargetType="TabItem">
   <Setter Property="FontSize" Value="12"/><Setter Property="Padding" Value="14,5"/><Setter Property="Cursor" Value="Hand"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TabItem">
    <Border x:Name="B" Background="#E4ECEE" BorderBrush="#D7E1E5" BorderThickness="1,1,1,0" CornerRadius="8,8,0,0" Margin="0,0,6,0">
     <ContentPresenter ContentSource="Header" Margin="{TemplateBinding Padding}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
    </Border>
    <ControlTemplate.Triggers><Trigger Property="IsSelected" Value="True"><Setter TargetName="B" Property="Background" Value="White"/><Setter Property="Foreground" Value="#0F766E"/><Setter Property="FontWeight" Value="SemiBold"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <Grid>
  <Grid.RowDefinitions><RowDefinition Height="52"/><RowDefinition Height="*"/><RowDefinition Height="104"/></Grid.RowDefinitions>
  <Border Grid.Row="0" Background="White" BorderBrush="#D7E1E5" BorderThickness="0,0,0,1" Padding="14,0">
   <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="30"/><ColumnDefinition Width="10"/><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="14"/><ColumnDefinition Width="104"/></Grid.ColumnDefinitions>
    <Border Width="30" Height="30" CornerRadius="8" Background="#0F766E" VerticalAlignment="Center"><TextBlock Text="V" Foreground="White" FontWeight="Bold" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <StackPanel Grid.Column="2" VerticalAlignment="Center">
     <TextBlock x:Name="Titulo" Text="Visão PC v1.2.0" FontSize="16" FontWeight="Bold" LineHeight="19"/>
     <TextBlock x:Name="Subtitulo" Text="Dar acesso ao assistente · rede privada Tailscale" FontSize="11" Foreground="#63757D" LineHeight="14"/>
    </StackPanel>
    <StackPanel Grid.Column="3" Orientation="Horizontal" VerticalAlignment="Center">
     <Ellipse Width="8" Height="8" Fill="#16A34A" Margin="0,0,5,0"/><TextBlock x:Name="EstadoLigacao" Text="Ligado" FontSize="12"/>
    </StackPanel>
    <ComboBox x:Name="Lang" Grid.Column="5" Width="104" Height="29" Padding="7,2" FontSize="12" VerticalAlignment="Center" SelectedIndex="0">
     <ComboBoxItem Content="Português"/><ComboBoxItem Content="English"/>
    </ComboBox>
   </Grid>
  </Border>
  <TabControl Grid.Row="1" Margin="12,8,12,0" Background="Transparent" BorderThickness="0" Padding="0">
   <TabItem x:Name="TabPrincipal" Header="Principal">
   <Grid Margin="0,10,0,2">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <Border Grid.Row="0" Style="{StaticResource Card}">
     <StackPanel>
      <TextBlock x:Name="HServicos" Text="SERVIÇOS LOCAIS DE IA" Style="{StaticResource H2}"/>
      <StackPanel Orientation="Horizontal">
       <ToggleButton x:Name="Chip0" Style="{StaticResource Chip}" IsChecked="True" Content="● Ollama"/>
       <ToggleButton x:Name="Chip1" Style="{StaticResource Chip}" IsChecked="True" Content="● ComfyUI"/>
       <ToggleButton x:Name="Chip2" Style="{StaticResource Chip}" IsChecked="True" Content="○ OpenJarvis"/>
       <ToggleButton x:Name="Chip3" Style="{StaticResource Chip}" IsChecked="True" Content="● Unsloth"/>
      </StackPanel>
      <Grid Margin="0,6,0,0">
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
       <CheckBox x:Name="ChkArranqueSistema" Grid.Column="0" IsChecked="True"><TextBlock x:Name="TxtArranqueSistema" Text="Iniciar com o Windows" FontSize="12"/></CheckBox>
       <CheckBox x:Name="ChkArranqueServicos" Grid.Column="2" IsChecked="True"><TextBlock x:Name="TxtArranqueServicos" Text="Iniciar todos os serviços com o Windows" FontSize="12"/></CheckBox>
      </Grid>
      <StackPanel Orientation="Horizontal" Margin="0,8,0,0">
       <Button x:Name="BtnLigarUiTarsRelogio" Style="{StaticResource Btn}" Height="34" Padding="14,0" Content="▶ Ligar UI-TARS relógio" ToolTip="Inicia manualmente o UI-TARS escondido, só com ícone junto ao relógio"/>
       <Button x:Name="BtnFecharUiTarsRelogio" Style="{StaticResource Btn}" Height="34" Padding="14,0" Margin="8,0,0,0" Content="■ Fechar UI-TARS relógio" ToolTip="Fecha o ícone junto ao relógio e todas as janelas do UI-TARS"/>
       <TextBlock x:Name="EstadoUiTarsRelogio" Text="" Style="{StaticResource State}" Margin="10,0,0,0"/>
      </StackPanel>
      <CheckBox x:Name="ChkUiTarsJunto" IsChecked="True" Margin="0,7,0,0"><TextBlock x:Name="TxtUiTarsJunto" Text="Iniciar UI-TARS junto com o Visão PC (escondido, só no relógio)" FontSize="12"/></CheckBox>
      <TextBlock x:Name="NotaServicos" Text="Sem janelas abertas: fechado sem matar, sempre disponível junto ao relógio." Style="{StaticResource Small}" Margin="0,3,0,0"/>
     </StackPanel>
    </Border>
    <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0">
     <Grid>
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <TextBlock x:Name="HRegisto" Text="REGISTO" Style="{StaticResource H2}"/>
      <Border Grid.Row="1" Background="#102027" CornerRadius="8" Padding="8">
       <TextBox x:Name="LogBox" MinHeight="80" Background="Transparent" BorderThickness="0" Foreground="#C8E6DF" FontFamily="Consolas" FontSize="12" IsReadOnly="True" VerticalContentAlignment="Top" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Text="Tailscale ligado · SSH a responder · VNC só local por túnel&#x0a;Verificação concluída"/>
      </Border>
     </Grid>
    </Border>
   </Grid>
   </TabItem>
   <TabItem x:Name="TabInstalar" Header="Instalar">
   <Grid Margin="0,10,0,2">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
    <Border Grid.Row="0" Style="{StaticResource Card}">
     <StackPanel>
      <TextBlock x:Name="HInstalar" Text="INSTALAR" Style="{StaticResource H2}"/>
      <Grid>
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="16"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
       <Grid.RowDefinitions><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/><RowDefinition Height="32"/></Grid.RowDefinitions>
       <Grid Grid.Row="0" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk0" IsChecked="True"><StackPanel><TextBlock x:Name="Nome0" Text="Tailscale" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc0" Text="rede privada" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado0" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst0" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart0" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop0" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="0" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk1" IsChecked="True"><StackPanel><TextBlock x:Name="Nome1" Text="OpenSSH Server" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc1" Text="comandos remotos" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado1" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst1" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart1" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop1" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="1" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk2" IsChecked="True"><StackPanel><TextBlock x:Name="Nome2" Text="UltraVNC" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc2" Text="ecrã, rato e teclado" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado2" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst2" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart2" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop2" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="1" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk3" IsChecked="True"><StackPanel><TextBlock x:Name="Nome3" Text="Gemini CLI" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc3" Text="agente local · Node.js" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado3" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst3" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart3" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop3" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="2" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk4" IsChecked="True"><StackPanel><TextBlock x:Name="Nome4" Text="Proxy Gemini local" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc4" Text="modelo Unsloth" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado4" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst4" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart4" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop4" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="2" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk5" IsChecked="True"><StackPanel><TextBlock x:Name="Nome5" Text="Scripts ativar/desativar" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc5" Text="ambiente de trabalho" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado5" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst5" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart5" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop5" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="3" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk6" IsChecked="True"><StackPanel><TextBlock x:Name="Nome6" Text="UI-TARS Desktop" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc6" Text="agente gráfico local" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado6" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst6" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart6" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop6" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="3" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk7" IsChecked="True"><StackPanel><TextBlock x:Name="Nome7" Text="Unsloth Studio" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc7" Text="modelos locais" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado7" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst7" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart7" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop7" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="4" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk8" IsChecked="True"><StackPanel><TextBlock x:Name="Nome8" Text="Ollama" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc8" Text="modelos locais · porta 11434" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado8" Grid.Column="1" Text="● pronto" Style="{StaticResource State}"/><Button x:Name="BtnInst8" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart8" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop8" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
       <Grid Grid.Row="4" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk9" IsChecked="True"><StackPanel><TextBlock x:Name="Nome9" Text="OpenJarvis" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc9" Text="assistente local" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado9" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst9" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart9" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop9" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid>
      <Grid Grid.Row="5" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk10" IsChecked="True"><StackPanel><TextBlock x:Name="Nome10" Text="Olhos e Mãos" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc10" Text="visão e controlo local · 18765" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado10" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst10" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart10" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop10" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="5" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk11" IsChecked="True"><StackPanel><TextBlock x:Name="Nome11" Text="Parar Agente" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc11" Text="botão flutuante · Ctrl+Alt+P" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado11" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst11" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart11" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop11" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="6" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk12" IsChecked="True"><StackPanel><TextBlock x:Name="Nome12" Text="Conexões do PC" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc12" Text="alerta de conexão nova" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado12" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst12" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart12" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop12" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="6" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk13" IsChecked="True"><StackPanel><TextBlock x:Name="Nome13" Text="ffmpeg + yt-dlp" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc13" Text="vídeo local" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado13" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst13" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart13" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop13" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="7" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk14" IsChecked="True"><StackPanel><TextBlock x:Name="Nome14" Text="FilmCraft / ArtCraft" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc14" Text="edição local · GUI" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado14" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst14" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart14" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop14" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="7" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk15" IsChecked="True"><StackPanel><TextBlock x:Name="Nome15" Text="Shotcut portable" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc15" Text="edição local · complemento" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado15" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst15" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart15" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop15" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="8" Grid.Column="0"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk16" IsChecked="True"><StackPanel><TextBlock x:Name="Nome16" Text="Agentes de vídeo" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc16" Text="fila local · rato único" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado16" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst16" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart16" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop16" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid><Grid Grid.Row="8" Grid.Column="2"><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions><CheckBox x:Name="Chk17" IsChecked="True"><StackPanel><TextBlock x:Name="Nome17" Text="Voz v1" FontSize="12" LineHeight="15"/><TextBlock x:Name="Desc17" Text="voz local · dicionário" Style="{StaticResource Small}" LineHeight="13"/></StackPanel></CheckBox><TextBlock x:Name="Estado17" Grid.Column="1" Text="○ fechado" Style="{StaticResource State}"/><Button x:Name="BtnInst17" Grid.Column="2" Style="{StaticResource MiniBtn}" Content="↓" ToolTip="Instalar"/><Button x:Name="BtnStart17" Grid.Column="3" Style="{StaticResource MiniBtn}" Content="▶" ToolTip="Iniciar"/><Button x:Name="BtnStop17" Grid.Column="4" Style="{StaticResource MiniBtn}" Content="■" ToolTip="Parar"/></Grid></Grid>
     </StackPanel>
    </Border>
    <Border Grid.Row="1" Style="{StaticResource Card}" Margin="0">
     <Grid>
      <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <TextBlock x:Name="HRegistoInstalar" Text="REGISTO" Style="{StaticResource H2}"/>
      <Border Grid.Row="1" Background="#102027" CornerRadius="8" Padding="8">
       <TextBox x:Name="LogBoxInstalar" MinHeight="80" Background="Transparent" BorderThickness="0" Foreground="#C8E6DF" FontFamily="Consolas" FontSize="12" IsReadOnly="True" VerticalContentAlignment="Top" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" Text="Registo de instalação"/>
      </Border>
     </Grid>
    </Border>
   </Grid>
   </TabItem>
   <TabItem x:Name="TabDefinicoes" Header="Definições">
   <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
   <StackPanel Margin="0,10,0,2">
    <Border Style="{StaticResource Card}">
     <StackPanel>
      <TextBlock x:Name="HModelos" Text="MODELOS LOCAIS" Style="{StaticResource H2}" Margin="0,0,0,6"/>
      <Grid>
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
       <Grid.RowDefinitions><RowDefinition Height="42"/><RowDefinition Height="6"/><RowDefinition Height="42"/></Grid.RowDefinitions>
       <StackPanel Grid.Row="0" Grid.Column="0"><TextBlock Text="Unsloth URL" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="Txt0" Height="25" Text="http://127.0.0.1:8888/v1"/></StackPanel>
       <StackPanel Grid.Row="0" Grid.Column="2"><TextBlock Text="Ollama URL" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="Txt1" Height="25" Text="http://127.0.0.1:11434/v1"/></StackPanel>
       <StackPanel Grid.Row="2" Grid.Column="0"><TextBlock x:Name="LblModeloLocal" Text="Modelo local" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="Txt2" Height="25" Text="fast-chat"/></StackPanel>
       <StackPanel Grid.Row="2" Grid.Column="2"><TextBlock x:Name="LblModeloGemini" Text="Modelo Gemini" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="Txt3" Height="25" Text="gemini-3.5-flash-lite"/></StackPanel>
      </Grid>
     </StackPanel>
    </Border>
    <Border Style="{StaticResource Card}" Margin="0,10,0,0">
     <StackPanel>
      <TextBlock x:Name="HOlhos" Text="OLHOS E MÃOS (UI-TARS) — MODELOS LOCAIS" Style="{StaticResource H2}" Margin="0,0,0,6"/>
      <TextBlock x:Name="NotaOlhos" Text="Vê o ecrã e controla rato e teclado. Escolhe o modelo local, testa a ligação e aplica ao UI-TARS. A chave nunca aparece no registo." Style="{StaticResource Small}" TextWrapping="Wrap" Margin="0,0,0,6"/>
      <Grid>
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="12"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
       <Grid.RowDefinitions><RowDefinition Height="42"/><RowDefinition Height="6"/><RowDefinition Height="42"/><RowDefinition Height="6"/><RowDefinition Height="42"/></Grid.RowDefinitions>
       <StackPanel Grid.Row="0" Grid.Column="0"><TextBlock x:Name="LblOlhosFornecedor" Text="Fornecedor" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><ComboBox x:Name="ComboOlhosFornecedor" Height="25" FontSize="12" IsEditable="True" Text="Hugging Face for UI-TARS-1.5"><ComboBoxItem Content="Hugging Face for UI-TARS-1.5"/><ComboBoxItem Content="Hugging Face for UI-TARS-1.0"/></ComboBox></StackPanel>
       <StackPanel Grid.Row="0" Grid.Column="2"><TextBlock x:Name="LblOlhosModelo" Text="Modelo (visão)" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="TxtOlhosModelo" Height="25" Text="fast-chat"/></StackPanel>
       <StackPanel Grid.Row="2" Grid.Column="0"><TextBlock x:Name="LblOlhosUrl" Text="URL base (OpenAI compatível)" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><TextBox x:Name="TxtOlhosUrl" Height="25" Text="http://127.0.0.1:8888/v1"/></StackPanel>
       <StackPanel Grid.Row="2" Grid.Column="2"><TextBlock x:Name="LblOlhosChave" Text="Chave API (vazio mantém a atual)" FontSize="11" Foreground="#52707B" Margin="0,0,0,2"/><PasswordBox x:Name="PwdOlhosChave" Height="25"/></StackPanel>
       <StackPanel Grid.Row="4" Grid.Column="0" VerticalAlignment="Center"><CheckBox x:Name="ChkOlhosResponses"><TextBlock x:Name="TxtOlhosResponses" Text="Usar Responses API" FontSize="12"/></CheckBox></StackPanel>
       <TextBlock x:Name="EstadoOlhosChave" Grid.Row="4" Grid.Column="2" Text="" Style="{StaticResource Small}" VerticalAlignment="Center" TextWrapping="Wrap"/>
      </Grid>
      <Grid Margin="0,8,0,0">
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
       <Button x:Name="BtnOlhosUnsloth" Grid.Column="0" Style="{StaticResource Btn}" Height="30" Content="Usar Unsloth"/>
       <Button x:Name="BtnOlhosOllama" Grid.Column="2" Style="{StaticResource Btn}" Height="30" Content="Usar Ollama"/>
       <Button x:Name="BtnOlhosTestar" Grid.Column="4" Style="{StaticResource Btn}" Height="30" Content="Testar ligação"/>
       <Button x:Name="BtnOlhosAplicar" Grid.Column="6" Style="{StaticResource MainBtn}" Height="30" Content="Aplicar ao UI-TARS"/>
      </Grid>
      <TextBox x:Name="TxtResultadoOlhos" Margin="0,8,0,0" MinHeight="40" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontFamily="Consolas" FontSize="12" Text="Valores atuais do UI-TARS carregados ao abrir. Testa antes de aplicar."/>
     </StackPanel>
    </Border>
    <Border Style="{StaticResource Card}" Margin="0,10,0,0">
     <StackPanel>
      <TextBlock Text="GEMINI CLI — IA" Style="{StaticResource H2}" Margin="0,0,0,6"/>
      <TextBlock Text="Local usa Unsloth http://127.0.0.1:8888/v1 · modelo fast-chat (proxy local 127.0.0.1:4000). Outra IA usa a conta Google." Style="{StaticResource Small}" TextWrapping="Wrap" Margin="0,0,0,6"/>
      <Grid>
       <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
       <ComboBox x:Name="ComboModoIA" Grid.Column="0" Height="30" FontSize="12" SelectedIndex="0">
        <ComboBoxItem Content="Local (Unsloth · fast-chat)"/><ComboBoxItem Content="Outra IA (Google)"/>
       </ComboBox>
       <Button x:Name="BtnTestarGemini" Grid.Column="2" Style="{StaticResource Btn}" Height="30" Padding="12,0" Content="Testar comando Gemini CLI local (Unsloth)"/>
      </Grid>
      <TextBox x:Name="TxtResultadoGemini" Margin="0,8,0,0" MinHeight="54" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontFamily="Consolas" FontSize="12" Text="Resultado do teste aparece aqui e no registo."/>
     </StackPanel>
    </Border>
   </StackPanel>
   </ScrollViewer>
   </TabItem>
  </TabControl>
  <Border Grid.Row="2" Background="White" BorderBrush="#D7E1E5" BorderThickness="0,1,0,0" Padding="12,10">
   <Grid>
    <Grid.RowDefinitions><RowDefinition Height="38"/><RowDefinition Height="8"/><RowDefinition Height="34"/></Grid.RowDefinitions>
    <Grid Grid.Row="0">
     <Grid.ColumnDefinitions><ColumnDefinition Width="1.3*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="1*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="1*"/></Grid.ColumnDefinitions>
     <Button x:Name="BtnInstalar" Grid.Column="0" Style="{StaticResource MainBtn}" Content="Instalar selecionados"/>
     <Button x:Name="BtnLigar" Grid.Column="2" Style="{StaticResource Btn}" Content="Ativar acesso"/>
     <Button x:Name="BtnDesligar" Grid.Column="4" Style="{StaticResource Btn}" Content="Desativar acesso"/>
    </Grid>
    <Grid Grid.Row="2">
     <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
     <Button x:Name="BtnIniciar" Grid.Column="0" Style="{StaticResource Btn}" Content="Iniciar tudo"/>
     <Button x:Name="BtnVerificar" Grid.Column="2" Style="{StaticResource Btn}" Content="Verificar tudo"/>
     <Button x:Name="BtnParar" Grid.Column="4" Style="{StaticResource Btn}" Content="Parar tudo"/>
     <Button x:Name="BtnGuardar" Grid.Column="6" Style="{StaticResource Btn}" Content="Guardar definições"/>
     <Button x:Name="BtnTestar" Grid.Column="8" Style="{StaticResource Btn}" Content="Testar modelos"/>
     <Button x:Name="BtnLigacao" Grid.Column="10" Style="{StaticResource Btn}" Content="Ligação do assistente"/>
    </Grid>
   </Grid>
  </Border>
 </Grid>
</Window>
"@
# Fix accidental spaces in hex colours from the template above
$xamlText = $xaml.OuterXml -replace '#AEBFC6','#AEBFC6'
$reader = New-Object System.Xml.XmlNodeReader $xaml
$form = [System.Windows.Markup.XamlReader]::Load($reader)
function Ctl($n){ return $form.FindName($n) }
$lang = Ctl 'Lang'; $log = Ctl 'LogBox'; $logInstalar = Ctl 'LogBoxInstalar'
$checks = @(); for ($i=0; $i -lt 18; $i++) { $checks += Ctl ("Chk$i") }
$txtDef = @(); for ($i=0; $i -lt 4; $i++) { $txtDef += Ctl ("Txt$i") }
$checksIA = @(); for ($i=0; $i -lt 4; $i++) { $checksIA += Ctl ("Chip$i") }
$servicosIA = @('Ollama','ComfyUI','OpenJarvis','Unsloth')
$btnInstalar = Ctl 'BtnInstalar'; $btnLigar = Ctl 'BtnLigar'; $btnDesligar = Ctl 'BtnDesligar'
$btnIniciar = Ctl 'BtnIniciar'; $btnVerificar = Ctl 'BtnVerificar'; $btnParar = Ctl 'BtnParar'
$btnGuardar = Ctl 'BtnGuardar'; $btnTestar = Ctl 'BtnTestar'; $btnLigacao = Ctl 'BtnLigacao'
$chkArranqueSistema = Ctl 'ChkArranqueSistema'; $chkArranqueServicos = Ctl 'ChkArranqueServicos'
function Registar($m){ $log.AppendText("`r`n" + $m); $log.ScrollToEnd(); if ($logInstalar) { $logInstalar.AppendText("`r`n" + $m); $logInstalar.ScrollToEnd() }; $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background); if ($IniciarServicosArranque) { try { Add-Content (Join-Path $script:PackageRoot 'visao-pc-startup.log') ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss') + ' ' + $m) -Encoding UTF8 } catch {} } }

function AtualizarPathProcesso {
  $partes = @([Environment]::GetEnvironmentVariable('Path','Machine'), [Environment]::GetEnvironmentVariable('Path','User'), 'C:\Program Files\nodejs', (Join-Path $env:APPDATA 'npm'))
  $env:Path = ($partes | Where-Object { $_ }) -join ';'
}
function CaminhoGemini {
  AtualizarPathProcesso
  $c = Join-Path $env:APPDATA 'npm\gemini.cmd'
  if (Test-Path $c) { return $c }
  $g = Get-Command gemini -ErrorAction SilentlyContinue
  if ($g) { return $g.Source }
  return $null
}
function InstalarGeminiCli {
  AtualizarPathProcesso
  $nodeExe = 'C:\Program Files\nodejs\node.exe'
  $npmCmd = 'C:\Program Files\nodejs\npm.cmd'
  if (-not (Test-Path $nodeExe) -and -not (Get-Command node -ErrorAction SilentlyContinue)) {
    Registar 'Node.js não encontrado. A instalar Node.js LTS oficial (winget OpenJS.NodeJS.LTS)...'
    $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    winget install --id OpenJS.NodeJS.LTS --exact --silent --accept-package-agreements --accept-source-agreements
    Registar "winget Node.js terminou (exit $LASTEXITCODE)."
    AtualizarPathProcesso
  }
  if (-not (Test-Path $nodeExe) -and -not (Get-Command node -ErrorAction SilentlyContinue)) {
    Registar 'ERRO: Node.js continua em falta depois do winget. Fecha e reabre o menu, ou instala Node 20+ de nodejs.org e prime Instalar outra vez.'
    return
  }
  if (-not (Test-Path $npmCmd)) { $npmCmd = (Get-Command npm -ErrorAction SilentlyContinue).Source }
  # Garantir %APPDATA%\npm no PATH do utilizador (onde o npm -g poe o gemini.cmd)
  $npmUser = Join-Path $env:APPDATA 'npm'
  $pathUser = [Environment]::GetEnvironmentVariable('Path','User')
  if ($pathUser -notlike "*$npmUser*") {
    [Environment]::SetEnvironmentVariable('Path', (($pathUser.TrimEnd(';')) + ';' + $npmUser), 'User')
    Registar "PATH do utilizador atualizado com $npmUser"
  }
  AtualizarPathProcesso
  Registar ('Node: ' + (& $nodeExe --version) + '  npm: ' + (& $npmCmd --version))
  if (-not (CaminhoGemini)) {
    Registar 'A instalar Gemini CLI oficial: npm install -g @google/gemini-cli ...'
    $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    & $npmCmd install -g '@google/gemini-cli'
    Registar "npm install terminou (exit $LASTEXITCODE)."
    AtualizarPathProcesso
  }
  $gem = CaminhoGemini
  if ($gem) { Registar ('Gemini CLI: ' + (& $gem --version) + "  ($gem)") }
  else { Registar 'ERRO: gemini.cmd não encontrado em %APPDATA%\npm depois da instalação. Vê as linhas acima.' }
}

function IniciarDestacado([string]$nome, [string]$comando) {
  # NUNCA dentro de um prompt fechavel (26 dez 2026, Wagner): servico a correr
  # dentro de cmd/powershell morre quando ele fecha esse prompt e o icone some
  # do tray. CreateNoWindow = sem consola e sem prompt para fechar; a saida
  # vai para visao-local\logs\<nome>.log. Fechar prompts dele nao toca aqui.
  $logs = Join-Path $env:USERPROFILE 'visao-local\logs'
  New-Item -ItemType Directory -Force $logs | Out-Null
  $logFicheiro = Join-Path $logs ($nome + '.log')
  $psi = New-Object Diagnostics.ProcessStartInfo
  $psi.FileName = 'cmd.exe'
  $psi.Arguments = '/c "' + $comando + ' >> "' + $logFicheiro + '" 2>&1"'
  $psi.CreateNoWindow = $true
  $psi.UseShellExecute = $false
  $proc = [Diagnostics.Process]::Start($psi)
  Registar "$nome iniciado destacado, sem prompt (log: $logFicheiro)."
  return $proc
}
function ConfigurarGeminiLocal {
  # Chave existente do Unsloth (UI-TARS) reutilizada sem mostrar
  $key = [Environment]::GetEnvironmentVariable('UNSLOTH_API_KEY','User')
  if (-not $key) {
    try { $key = (Get-Content "$env:APPDATA\ui-tars-desktop\ui_tars.setting.json" -Raw | ConvertFrom-Json).vlmApiKey } catch {}
  }
  if ($key) { [Environment]::SetEnvironmentVariable('UNSLOTH_API_KEY',$key,'User'); $env:UNSLOTH_API_KEY=$key }
  [Environment]::SetEnvironmentVariable('GOOGLE_GEMINI_BASE_URL','http://127.0.0.1:4000','User')
  [Environment]::SetEnvironmentVariable('GEMINI_API_KEY','local-unsloth','User')
  $env:GOOGLE_GEMINI_BASE_URL='http://127.0.0.1:4000'; $env:GEMINI_API_KEY='local-unsloth'
  $dirGem = Join-Path $env:USERPROFILE '.gemini'; New-Item -ItemType Directory -Force $dirGem | Out-Null
  [IO.File]::WriteAllText((Join-Path $dirGem 'settings.json'),'{"model":{"name":"gemini-3.5-flash-lite"},"security":{"auth":{"selectedType":"gemini-api-key"}}}',(New-Object Text.UTF8Encoding $false))
  if (-not (Get-NetTCPConnection -LocalPort 4000 -State Listen -ErrorAction SilentlyContinue)) {
    $proxy = Join-Path $env:USERPROFILE 'gemini-unsloth-proxy.py'
    if (-not (Test-Path $proxy)) { Copy-Item (Join-Path $PSScriptRoot 'gemini-unsloth-proxy.py') $proxy -Force -ErrorAction SilentlyContinue }
    $pyw = Join-Path $env:LOCALAPPDATA 'Programs\Python\Python312\pythonw.exe'; if (-not (Test-Path $pyw)) { $pyw='pythonw.exe' }
    IniciarDestacado 'proxy-gemini' ('"' + $pyw + '" "' + $proxy + '"') | Out-Null
    Start-Sleep -Seconds 3
  }
  Registar 'Gemini CLI local: Unsloth http://127.0.0.1:8888/v1 modelo fast-chat via proxy 127.0.0.1:4000.'
}
function ConfigurarGeminiOutra {
  [Environment]::SetEnvironmentVariable('GOOGLE_GEMINI_BASE_URL',$null,'User')
  [Environment]::SetEnvironmentVariable('GEMINI_API_KEY',$null,'User')
  Remove-Item Env:GOOGLE_GEMINI_BASE_URL -ErrorAction SilentlyContinue
  Registar 'Gemini CLI: outra IA (Google). Fecha e reabre o terminal para aplicar.'
}
function TestarGeminiLocal {
  $res = Ctl 'TxtResultadoGemini'
  $gem = CaminhoGemini
  if (-not $gem) { $res.Text='Gemini CLI não instalado. Guia Instalar > Gemini CLI > Instalar.'; Registar $res.Text; return }
  ConfigurarGeminiLocal
  $res.Text='A correr: gemini -p "Responde apenas OK local" -m gemini-3.5-flash-lite --skip-trust (modelo local CPU, pode demorar)...'
  Registar $res.Text
  $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
  $out = Join-Path $env:TEMP 'gemini-teste.txt'; $err = Join-Path $env:TEMP 'gemini-teste-err.txt'
  $sw=[Diagnostics.Stopwatch]::StartNew()
  $proc = Start-Process -FilePath $gem -ArgumentList '-p "Responde apenas OK local" -m gemini-3.5-flash-lite --skip-trust' -NoNewWindow -Wait -PassThru -RedirectStandardOutput $out -RedirectStandardError $err
  $txt = (Get-Content $out -Raw -ErrorAction SilentlyContinue)
  if (-not $txt) { $txt = (Get-Content $err -Tail 6 -ErrorAction SilentlyContinue) -join "`r`n" }
  $res.Text = "exit=$($proc.ExitCode) tempo=$([int]$sw.Elapsed.TotalSeconds)s`r`n$txt"
  Registar ("Teste Gemini CLI local: " + $res.Text)
}


function EncontrarFilmCraft {
  $candidatos = @(
    'D:\ARTCRAFT\filmcraft\filmcraft.exe',
    'C:\Program Files\ArtCraft\FilmCraft\filmcraft.exe',
    'C:\Program Files\FilmCraft\filmcraft.exe',
    (Join-Path $env:LOCALAPPDATA 'Programs\FilmCraft\filmcraft.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\ArtCraft\FilmCraft\filmcraft.exe'),
    (Join-Path $env:USERPROFILE 'ARTCRAFT\filmcraft\filmcraft.exe'),
    (Join-Path $script:PackageRoot 'filmcraft\filmcraft.exe')
  )
  foreach ($c in $candidatos) { if ($c -and (Test-Path $c)) { return $c } }
  foreach ($raiz in @('D:\ARTCRAFT','C:\Program Files\ArtCraft')) {
    if (Test-Path $raiz) {
      $achado = Get-ChildItem $raiz -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -ieq 'filmcraft' } | ForEach-Object { Join-Path $_.FullName 'filmcraft.exe' } | Where-Object { Test-Path $_ } | Select-Object -First 1
      if ($achado) { return $achado }
    }
  }
  return $null
}
function EncontrarShotcut {
  $candidatos = @(
    'C:\Program Files\Shotcut\shotcut.exe',
    'C:\Program Files (x86)\Shotcut\shotcut.exe',
    'D:\Shotcut\shotcut.exe'
  )
  if ($env:LOCALAPPDATA) { $candidatos += Join-Path $env:LOCALAPPDATA 'Programs\Shotcut\shotcut.exe' }
  if ($env:USERPROFILE) {
    $candidatos += Join-Path $env:USERPROFILE 'ShotcutPortable\Shotcut\shotcut.exe'
    $candidatos += Join-Path $env:USERPROFILE 'Shotcut\shotcut.exe'
    $candidatos += Join-Path $env:USERPROFILE 'AppData\Local\Programs\Shotcut\shotcut.exe'
  }
  if ($PSScriptRoot) { $candidatos += Join-Path $script:PackageRoot 'shotcut\shotcut.exe' }
  foreach ($c in $candidatos) { if ($c -and (Test-Path $c)) { return $c } }
  foreach ($k in @('HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*')) {
    $reg = Get-ItemProperty $k -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like 'Shotcut*' -and $_.InstallLocation } | Select-Object -First 1
    if ($reg) { $exe = Join-Path $reg.InstallLocation 'shotcut.exe'; if (Test-Path $exe) { return $exe } }
  }
  $cmd = Get-Command shotcut -ErrorAction SilentlyContinue
  if ($cmd) { return $cmd.Source }
  return $null
}
function InstalarFilmCraft {
  $fc = EncontrarFilmCraft
  if ($fc) { Registar "FilmCraft ja existe e ficou ligado sem reinstalar: $fc"; return }
  Registar 'FilmCraft não encontrado; a descarregar o instalador oficial (GitHub storytold/filmcraft, windows-x64.msi)...'
  try {
    $rel = Invoke-RestMethod 'https://api.github.com/repos/storytold/filmcraft/releases/latest' -Headers @{ 'User-Agent'='Visao-PC' }
    $asset = $rel.assets | Where-Object { $_.name -like '*windows-x64.msi' } | Select-Object -First 1
    if (-not $asset) { throw 'asset windows-x64.msi não encontrado na release oficial' }
    $msi = Join-Path $env:TEMP $asset.name
    Invoke-WebRequest $asset.browser_download_url -OutFile $msi
    Registar "A instalar $($asset.name) (pode pedir permissão de administrador)..."
    $proc = Start-Process msiexec.exe -ArgumentList '/i',('"' + $msi + '"'),'/passive','/norestart' -Wait -PassThru
    $fc = EncontrarFilmCraft
    if ($fc) { Registar "FilmCraft instalado: $fc" } else { Registar "FilmCraft: instalador terminou com código $($proc.ExitCode) mas o executável nao foi encontrado; abre https://getartcraft.com/apps/filmcraft" }
  } catch { Registar ('FilmCraft não instalou: ' + $_.Exception.Message + ' | Oficial: https://getartcraft.com/apps/filmcraft') }
}
function InstalarShotcut {
  $sc = EncontrarShotcut
  if ($sc) { Registar "Shotcut ja existe e ficou ligado sem reinstalar: $sc"; return }
  Registar 'Shotcut não encontrado; a instalar pelo winget (Meltytech.Shotcut)...'
  winget install --id Meltytech.Shotcut --exact --silent --accept-package-agreements --accept-source-agreements
  AtualizarPathProcesso
  $sc = EncontrarShotcut
  if ($sc) { Registar "Shotcut instalado: $sc" } else { Registar 'Shotcut não instalou pelo winget; verifica a ligação e prime Instalar outra vez.' }
}
function Instalar {
  Registar 'Installing selected...'
  if ($checks[0].IsChecked) {
    if (-not (Test-Path 'C:\Program Files\Tailscale\tailscale.exe')) {
      winget install --id Tailscale.Tailscale --exact --silent --accept-package-agreements --accept-source-agreements
    }
    Registar 'Tailscale installed. Opening sign-in in the browser...'
    $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
    Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
    $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
    if (Wait-Job $job -Timeout 20) { Receive-Job $job | Out-Null; Registar 'Tailscale connected.' }
    else { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser. Finish sign-in, then press Check everything is OK. Continuing install...' }
    Remove-Job $job -Force -ErrorAction SilentlyContinue
  }
  if ($checks[1].IsChecked) {
    $cap = Get-WindowsCapability -Online -Name 'OpenSSH.Server*' | Select-Object -First 1
    if ($cap.State -ne 'Installed') { Add-WindowsCapability -Online -Name $cap.Name }
    Set-Service sshd -StartupType Automatic; Start-Service sshd
    Registar 'SSH running.'
  }
  if ($checks[2].IsChecked) {
    if (-not (Test-Path 'C:\Program Files\uvnc\UltraVNC\winvnc.exe')) {
      winget install --id uvncbvba.UltraVNC --exact --silent --accept-package-agreements --accept-source-agreements
    }
    & 'C:\Program Files\uvnc\UltraVNC\winvnc.exe' -install
    Start-Sleep -Seconds 3
    Get-NetFirewallRule -DisplayName 'UltraVNC Server*' -ErrorAction SilentlyContinue | ForEach-Object {
      $_ | Get-NetFirewallAddressFilter | Set-NetFirewallAddressFilter -RemoteAddress '100.64.0.0/10'
    }
    Get-NetFirewallRule -DisplayName 'UltraVNC Viewer*' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
    Registar 'UltraVNC running, firewall Tailscale only. Set the VNC password in settings.'
  }
  if ($checks[3].IsChecked) { InstalarGeminiCli }
  if ($checks[4].IsChecked) {
    Copy-Item (Join-Path $PSScriptRoot 'gemini-unsloth-proxy.py') $env:USERPROFILE -Force -ErrorAction SilentlyContinue
    Registar 'Local Gemini proxy copied to your folder.'
  }
  if ($checks[5].IsChecked) {
    $desktop = [Environment]::GetFolderPath('Desktop')
    foreach ($f in 'enable-access.ps1','disable-access.ps1') {
      Copy-Item (Join-Path $PSScriptRoot $f) $desktop -Force -ErrorAction SilentlyContinue
    }
    $ws = New-Object -ComObject WScript.Shell
    foreach ($pair in @(@('VISAO-ENABLE-ACCESS.lnk','enable-access.ps1'),@('VISAO-DISABLE-ACCESS.lnk','disable-access.ps1'))) {
      $sc = $ws.CreateShortcut((Join-Path $desktop $pair[0]))
      $sc.TargetPath = 'powershell.exe'
      $sc.Arguments = '-NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $desktop $pair[1]) + '"'
      $sc.WorkingDirectory = $desktop
      $sc.Save()
    }
    Registar 'Enable/disable shortcuts on desktop.'
  }
  if ($checks[6].IsChecked) {
    $uitars = Join-Path $env:LOCALAPPDATA 'UiTars\UI-TARS.exe'
    if (-not (Test-Path $uitars)) {
      Registar 'Installing UI-TARS Desktop...'
      $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
      winget install --id ByteDance.UI-TARS --exact --silent --accept-package-agreements --accept-source-agreements
    }
    if (Test-Path $uitars) { Registar 'UI-TARS installed.' } else { Registar 'UI-TARS install did not finish. Check winget and try again.' }
  }
  if ($checks[7].IsChecked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running on port 8888.' }
    else {
      $unslothLog = Join-Path $PSScriptRoot 'unsloth-install.log'
      Registar 'Installing Unsloth Studio in a separate visible window (official installer, this can take a while)...'
      Registar "Unsloth install log: $unslothLog"
      $log.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background)
      $runUnsloth = Join-Path $PSScriptRoot 'unsloth-install-run.ps1'
      @"
Start-Transcript -Path '$unslothLog' -Force
try { irm https://unsloth.ai/install.ps1 | iex } catch { Write-Host ('ERROR: ' + `$_.Exception.Message) }
Write-Host ''
Write-Host 'Unsloth installer finished. You can close this window.'
Stop-Transcript
pause
"@ | Set-Content $runUnsloth -Encoding UTF8
      $procUnsloth = Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',$runUnsloth -PassThru
      while (-not $procUnsloth.HasExited) {
        Start-Sleep -Seconds 5
        [System.Windows.Forms.Application]::DoEvents()
        if (PortaAberta 8888) { break }
      }
      Start-Sleep -Seconds 3
      $unslothExe = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Programs') -Recurse -Filter '*unsloth*.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
      if (PortaAberta 8888) { Registar 'Unsloth Studio installed and running on port 8888. Open it and load a model.' }
      elseif ($unslothExe) { Registar "Unsloth Studio installed ($($unslothExe.FullName)). Open it and load a model." }
      else { Registar "Unsloth Studio did NOT install. Open the log $unslothLog and send the last lines to the assistant." }
      if (Test-Path $unslothLog) { Get-Content $unslothLog -Tail 5 -ErrorAction SilentlyContinue | ForEach-Object { Registar "  log: $_" } }
    }
  }
  if ($checks[8].IsChecked) {
    if (PortaAberta 11434) { Registar 'Ollama already running on port 11434.' }
    elseif (-not (Test-Path (Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe'))) { winget install --id Ollama.Ollama --exact --silent --accept-package-agreements --accept-source-agreements; Registar 'Ollama installed.' }
    else { Registar 'Ollama installed.' }
  }
  if ($checks[9].IsChecked) {
    $jarvisCmd = Join-Path $env:LOCALAPPDATA 'OpenJarvis\bin\jarvis.cmd'
    if (Test-Path $jarvisCmd) { Registar 'OpenJarvis installed (jarvis.cmd found).' }
    else { Registar 'OpenJarvis not found. Install it from its official source, then press Install again.' }
  }
  if ($checks[10].IsChecked) { $inst=Join-Path $script:PackageRoot 'modules\eyes-hands\INSTALL-EYES-HANDS.ps1'; if (Test-Path $inst) { & $inst; Registar 'Olhos e Maos instalado (tarefa OlhosEMaos, porta 18765).' } else { Registar 'Olhos e Maos: pasta olhos-maos em falta.' } }
  if ($checks[11].IsChecked) { $inst=Join-Path $script:PackageRoot 'modules\eyes-hands\INSTALL-STOP-AGENT.ps1'; if (Test-Path $inst) { & $inst; Registar 'Parar Agente instalado (botao flutuante, Ctrl+Alt+P).' } else { Registar 'Parar Agente: instalador em falta.' } }
  if ($checks[12].IsChecked) { $vbs=Join-Path $script:PackageRoot 'modules\connections\Connections.vbs'; if (Test-Path $vbs) { Registar 'Conexoes do PC pronto (alerta so em conexao nova).' } else { Registar 'Conexoes do PC: pasta conexoes-pc em falta.' } }
  if ($checks[13].IsChecked) { if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) { winget install --id Gyan.FFmpeg --exact --silent --accept-package-agreements --accept-source-agreements }; if (-not (Get-Command yt-dlp -ErrorAction SilentlyContinue)) { winget install --id yt-dlp.yt-dlp --exact --silent --accept-package-agreements --accept-source-agreements }; Registar 'ffmpeg + yt-dlp verificados.' }
  if ($checks[14].IsChecked) { InstalarFilmCraft }
  if ($checks[15].IsChecked) { InstalarShotcut }
  if ($checks[16].IsChecked) { if (Test-Path (Join-Path $script:PackageRoot 'modules\agents\queue.py')) { Registar 'Agentes de vídeo prontos (fila local, rato unico).' } else { Registar 'Agentes de vídeo: pasta agentes em falta.' } }
  if ($checks[17].IsChecked) { if (Test-Path (Join-Path $script:PackageRoot 'modules\voice\generate-voice.py')) { Registar 'Voz v1 pronta (gerador + dicionario de pronuncia).' } else { Registar 'Voz v1: pasta voz em falta.' } }
  Registar '=== DONE === Now read docs\CONNECT-TO-AI.md.'
}

$btnInstalar.Add_Click({ Instalar })
(Ctl 'BtnTestarGemini').Add_Click({ if ((Ctl 'ComboModoIA').SelectedIndex -eq 1) { ConfigurarGeminiOutra; (Ctl 'TxtResultadoGemini').Text='Modo Outra IA (Google) aplicado. O teste local so corre no modo Local.'; Registar (Ctl 'TxtResultadoGemini').Text } else { TestarGeminiLocal } })
(Ctl 'ComboModoIA').Add_SelectionChanged({ if ((Ctl 'ComboModoIA').SelectedIndex -eq 1) { ConfigurarGeminiOutra } else { ConfigurarGeminiLocal } })
$nomesInstalar = @('Tailscale','OpenSSH Server','UltraVNC','Gemini CLI','Proxy Gemini local','Scripts ativar/desativar','UI-TARS Desktop','Unsloth Studio','Ollama','OpenJarvis','Olhos e Maos','Parar Agente','Conexoes do PC','ffmpeg + yt-dlp','FilmCraft / ArtCraft','Shotcut portable','Agentes de vídeo','Voz v1')
function InstalarItem($i) {
  $antes = @($checks | ForEach-Object { $_.IsChecked })
  for ($j=0; $j -lt $checks.Count; $j++) { $checks[$j].IsChecked = ($j -eq $i) }
  Registar "=== INSTALAR $($nomesInstalar[$i]) ==="
  try { Instalar } finally { for ($j=0; $j -lt $checks.Count; $j++) { $checks[$j].IsChecked = $antes[$j] } }
  AtualizarEstados
}
function LigarUiTarsRelogio([string]$motivo = 'manual') {
  $jaTray = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*UITARS-TRAY.ps1*' -and $_.ProcessId -ne $PID })
  $jaProcs = @(Get-Process 'UI-TARS' -ErrorAction SilentlyContinue).Count
  if ($jaTray.Count -gt 0 -and $jaProcs -gt 0) {
    (Ctl 'EstadoUiTarsRelogio').Text = '● junto ao relógio'
    Registar "UI-TARS já estava junto ao relógio (processos: $jaProcs), sem duplicar."
    return
  }
  Registar "=== LIGAR UI-TARS RELOGIO ($motivo) =="
  $tray = Join-Path $PSScriptRoot 'UITARS-TRAY.ps1'
  if (-not (Test-Path $tray)) { Registar "Lancador não encontrado: $tray"; return }
  try {
    if (-not (Get-ScheduledTask -TaskName 'VisaoUiTarsManual' -ErrorAction SilentlyContinue)) {
      $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$tray`""
      $principal = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Limited
      $settings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -MultipleInstances IgnoreNew -ExecutionTimeLimit (New-TimeSpan -Hours 0)
      Register-ScheduledTask -TaskName 'VisaoUiTarsManual' -Action $action -Principal $principal -Settings $settings -Description 'Ligar manualmente UI-TARS junto ao relógio, sem janela' -Force | Out-Null
      Registar 'Tarefa manual VisaoUiTarsManual criada.'
    }
    Start-ScheduledTask -TaskName 'VisaoUiTarsManual'
    Start-Sleep -Seconds 3
    $procs = @(Get-Process 'UI-TARS' -ErrorAction SilentlyContinue).Count
    (Ctl 'EstadoUiTarsRelogio').Text = if ($procs -gt 0) { '● junto ao relógio' } else { '○ a iniciar…' }
    Registar "UI-TARS ligado junto ao relógio, sem janela (processos: $procs). Mostrar/esconder no ícone junto ao relógio."
  } catch { Registar "ERRO a ligar UI-TARS relógio: $($_.Exception.Message)" }
  AtualizarEstados
}
function FecharUiTarsRelogio {
  Registar '=== FECHAR UI-TARS RELOGIO ==='
  # Fecha primeiro o lancador (icone junto ao relógio), para nao voltar a esconder/reabrir,
  # depois todas as janelas/processos UI-TARS, incluindo duplicadas.
  $lancadores = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*UITARS-TRAY.ps1*' -and $_.ProcessId -ne $PID })
  foreach ($l in $lancadores) { Stop-Process -Id $l.ProcessId -Force -ErrorAction SilentlyContinue }
  Stop-Process -Name 'UI-TARS' -Force -ErrorAction SilentlyContinue
  Start-Sleep -Milliseconds 800
  $restam = @(Get-Process 'UI-TARS' -ErrorAction SilentlyContinue).Count
  $restamTray = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*UITARS-TRAY.ps1*' -and $_.ProcessId -ne $PID }).Count
  (Ctl 'EstadoUiTarsRelogio').Text = if ($restam -eq 0 -and $restamTray -eq 0) { '○ fechado' } else { '● ainda aberto' }
  Registar "UI-TARS relógio fechado: ícone=$restamTray processos=$restam."
  AtualizarEstados
}
(Ctl 'BtnLigarUiTarsRelogio').Add_Click({ LigarUiTarsRelogio })
(Ctl 'BtnFecharUiTarsRelogio').Add_Click({ FecharUiTarsRelogio })
function IniciarItem($i) {
  Registar "=== INICIAR $($nomesInstalar[$i]) ==="
  switch ($i) {
    0 { Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue; $job=Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Registar 'Tailscale sign-in pending.' }; Remove-Job $job -Force -ErrorAction SilentlyContinue }
    1 { try { Start-Service sshd -ErrorAction Stop; Registar 'sshd a correr.' } catch { Registar 'sshd ja corria ou precisa de administrador.' } }
    2 { try { Start-Service uvnc_service -ErrorAction Stop; Registar 'UltraVNC a correr.' } catch { Registar 'UltraVNC ja corria ou precisa de administrador.' } }
    3 { $gem=CaminhoGemini; if ($gem) { ConfigurarGeminiLocal; Start-Process powershell.exe -ArgumentList '-NoExit','-Command',("& '$gem'"); Registar 'Gemini CLI iniciado (local Unsloth fast-chat).' } else { Registar 'Gemini CLI não instalado; prime Instalar primeiro (instala Node.js LTS + @google/gemini-cli).' } }
    4 { $proxy=Join-Path $env:USERPROFILE 'gemini-unsloth-proxy.py'; if (Test-Path $proxy) { IniciarDestacado 'proxy-gemini' ('python.exe "' + $proxy + '"') | Out-Null; Registar 'Proxy Gemini iniciado.' } else { Registar 'Proxy Gemini não encontrado; instala primeiro.' } }
    5 { Registar 'Scripts ativar/desativar prontos na area de trabalho.' }
    6 { LigarUiTarsRelogio }
    7 { $checksIA[3].IsChecked=$true; IniciarServicosIA }
    8 { $checksIA[0].IsChecked=$true; IniciarServicosIA }
    9 { $jarvisCmd=Join-Path $env:LOCALAPPDATA 'OpenJarvis\bin\jarvis.cmd'; $jarvisBat=Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat'; if (Test-Path $jarvisBat) { IniciarDestacado 'openjarvis' ('call "' + $jarvisBat + '"') | Out-Null; Registar 'OpenJarvis iniciado.' } elseif (Test-Path $jarvisCmd) { IniciarDestacado 'openjarvis' ('call "' + $jarvisCmd + '" chat') | Out-Null; Registar 'OpenJarvis iniciado (jarvis chat, destacado).' } else { Registar 'OpenJarvis não encontrado; instala primeiro.' } }
    10 { $parar=Join-Path $script:PackageRoot 'modules\eyes-hands\parar_agente.py'; if (Test-Path $parar) { & python.exe $parar ligar | Out-Null; Registar 'Olhos e Maos ligado explicitamente pelo menu (trava removida, 127.0.0.1:18765).' } else { Registar 'Olhos e Maos: instala primeiro (cria a tarefa OlhosEMaos).' } }
    11 { try { Start-ScheduledTask -TaskName 'OlhosEMaosParar' -ErrorAction Stop; Registar 'Parar Agente visivel (X vermelho, Ctrl+Alt+P).' } catch { Registar 'Parar Agente: instala primeiro.' } }
    12 { $vbs=Join-Path $script:PackageRoot 'modules\connections\Connections.vbs'; if (Test-Path $vbs) { Start-Process wscript.exe -ArgumentList ('"'+$vbs+'"'); Registar 'Conexoes do PC iniciado (so alerta conexao nova).' } else { Registar 'Conexoes do PC em falta.' } }
    13 { Registar ('ffmpeg: ' + [bool](Get-Command ffmpeg -ErrorAction SilentlyContinue) + ' yt-dlp: ' + [bool](Get-Command yt-dlp -ErrorAction SilentlyContinue)) }
    14 { $fc=EncontrarFilmCraft; if ($fc) { Start-Process $fc; Registar "FilmCraft aberto: $fc" } else { Registar 'FilmCraft não encontrado; prime Instalar.' } }
    15 { $sc=EncontrarShotcut; if ($sc) { Start-Process $sc; Registar "Shotcut aberto: $sc" } else { Registar 'Shotcut não encontrado; prime Instalar.' } }
    16 { Registar 'Agentes de vídeo: fila local pronta (modules\agents\queue.py), corre por tarefa.' }
    17 { Registar 'Voz v1: gerador pronto (modules\voice\generate-voice.py), corre por tarefa.' }
  }
  AtualizarEstados
}
function PararItem($i) {
  Registar "=== PARAR $($nomesInstalar[$i]) ==="
  switch ($i) {
    0 { & 'C:\Program Files\Tailscale\tailscale.exe' down 2>$null; Registar 'Tailscale desligado.' }
    1 { try { Stop-Service sshd -Force -ErrorAction Stop; Registar 'sshd parado.' } catch { Registar 'sshd ja parado ou precisa de administrador.' } }
    2 { try { Stop-Service uvnc_service -Force -ErrorAction Stop } catch {}; Stop-Process -Name winvnc -Force -ErrorAction SilentlyContinue; Registar 'UltraVNC parado (winvnc fechado).' }
    3 { PararPorPadrao 'Gemini CLI' @('*gemini*') }
    4 { PararPorPadrao 'Proxy Gemini' @('*proxy-gemini*') }
    5 { Registar 'Scripts não são um serviço em execução.' }
    6 { FecharUiTarsRelogio }
    7 { PararPorPorta 'Unsloth' 8888; PararPorPadrao 'Unsloth' @('*unsloth*','*llama-server*') }
    8 { Stop-Process -Name 'ollama','ollama app' -Force -ErrorAction SilentlyContinue; PararPorPorta 'Ollama' 11434; Registar 'Ollama parado.' }
    9 { PararPorPadrao 'OpenJarvis' @('*openjarvis*','*jarvis.cmd*','*jarvis chat*') }
    10 { $parar=Join-Path $script:PackageRoot 'modules\eyes-hands\parar_agente.py'; if (Test-Path $parar) { & python.exe $parar parar | Out-Null; Registar 'Olhos e Maos parado com trava persistente (so Ligar explicito o volta a ativar).' } else { PararPorPadrao 'Olhos e Maos' @('*olhos_maos.py*') } }
    11 { PararPorPadrao 'Parar Agente' @('*parar_agente.py*') }
    12 { PararPorPadrao 'Conexoes do PC' @('*Connections.ps1*') }
    13 { Registar 'ffmpeg/yt-dlp são ferramentas, não serviço.' }
    14 { Stop-Process -Name filmcraft -Force -ErrorAction SilentlyContinue; Registar 'FilmCraft fechado.' }
    15 { Stop-Process -Name shotcut -Force -ErrorAction SilentlyContinue; Registar 'Shotcut fechado.' }
    16 { Registar 'Agentes de vídeo correm por tarefa, sem serviço.' }
    17 { Registar 'Voz v1 corre por tarefa, sem serviço.' }
  }
  AtualizarEstados
}
function AtualizarEstados {
  $estados = @()
  $estados += $(if (Get-Service Tailscale -ErrorAction SilentlyContinue | Where-Object Status -eq 'Running') {'● pronto'} else {'○ parado'})
  $estados += $(if (Get-Service sshd -ErrorAction SilentlyContinue | Where-Object Status -eq 'Running') {'● pronto'} else {'○ parado'})
  $estados += $(if (Get-Service uvnc_service -ErrorAction SilentlyContinue | Where-Object Status -eq 'Running') {'● pronto'} else {'○ parado'})
  $estados += $(if (CaminhoGemini) {'● pronto'} else {'○ em falta'})
  $estados += $(if (Test-Path (Join-Path $env:USERPROFILE 'gemini-unsloth-proxy.py')) {'● pronto'} else {'○ em falta'})
  $estados += '● pronto'
  $estados += $(if (Get-Process 'UI-TARS' -ErrorAction SilentlyContinue) {'● pronto'} else {'○ fechado'})
  $estados += $(if (PortaAberta 8888) {'● pronto'} else {'○ parado'})
  $estados += $(if (PortaAberta 11434) {'● pronto'} else {'○ parado'})
  $pJarvis = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*openjarvis*' -or $_.CommandLine -like '*jarvis chat*' }
  $estados += $(if ($pJarvis) {'● pronto'} elseif (Test-Path (Join-Path $env:LOCALAPPDATA 'OpenJarvis\bin\jarvis.cmd')) {'○ fechado'} else {'○ em falta'})
  $estados += $(if (PortaAberta 18765) {'● pronto'} elseif (Test-Path (Join-Path $script:PackageRoot 'modules\eyes-hands\app\olhos_maos.py')) {'○ fechado'} else {'○ em falta'})
  $pParar = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*parar_agente.py*' }
  $estados += $(if ($pParar) {'● pronto'} elseif (Test-Path (Join-Path $script:PackageRoot 'modules\eyes-hands\parar_agente.py')) {'○ fechado'} else {'○ em falta'})
  $pConex = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*Connections.ps1*' }
  $estados += $(if ($pConex) {'● pronto'} elseif (Test-Path (Join-Path $script:PackageRoot 'modules\connections\Connections.ps1')) {'○ fechado'} else {'○ em falta'})
  $estados += $(if ((Get-Command ffmpeg -ErrorAction SilentlyContinue) -and (Get-Command yt-dlp -ErrorAction SilentlyContinue)) {'● pronto'} else {'○ em falta'})
  $estados += $(if (Get-Process filmcraft -ErrorAction SilentlyContinue) {'● pronto'} elseif (EncontrarFilmCraft) {'○ fechado'} else {'○ em falta'})
  $scExe=EncontrarShotcut
  $estados += $(if (Get-Process shotcut -ErrorAction SilentlyContinue) {'● pronto'} elseif ($scExe) {'○ fechado'} else {'○ em falta'})
  $estados += $(if (Test-Path (Join-Path $script:PackageRoot 'modules\agents\queue.py')) {'● pronto'} else {'○ em falta'})
  $estados += $(if (Test-Path (Join-Path $script:PackageRoot 'modules\voice\generate-voice.py')) {'● pronto'} else {'○ em falta'})
  for ($i=0; $i -lt 18; $i++) { $tb=Ctl ("Estado$i"); if ($tb) { $tb.Text=$estados[$i]; $tb.Foreground=if ($estados[$i] -like '●*') {'#15803D'} else {'#B45309'} } }
}
for ($i=0; $i -lt 18; $i++) {
  $idx=$i
  (Ctl ("BtnInst$idx")).Add_Click({ InstalarItem $idx }.GetNewClosure())
  (Ctl ("BtnStart$idx")).Add_Click({ IniciarItem $idx }.GetNewClosure())
  (Ctl ("BtnStop$idx")).Add_Click({ PararItem $idx }.GetNewClosure())
}

function SouAdmin { $id=[Security.Principal.WindowsIdentity]::GetCurrent(); return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
function ServicosAcesso($acao) {
  # Sem .bat externo, sem pause e sem prompt a bloquear: uma so elevacao escondida, espera e verifica.
  if ($acao -eq 'parar') {
    $cmd = "Stop-Service uvnc_service -Force -ErrorAction SilentlyContinue; Stop-Process -Name winvnc -Force -ErrorAction SilentlyContinue; Stop-Service sshd -Force -ErrorAction SilentlyContinue"
  } else {
    $cmd = "Start-Service sshd -ErrorAction SilentlyContinue; Start-Service uvnc_service -ErrorAction SilentlyContinue"
  }
  if (SouAdmin) { Invoke-Expression $cmd }
  else {
    $enc = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    try {
      $p = Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -Wait -PassThru -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-EncodedCommand',$enc
      Registar "Administrador: codigo $($p.ExitCode)."
    } catch { Registar "Sem permissão de administrador: $($_.Exception.Message)" }
  }
  Start-Sleep -Milliseconds 800
}
function EstadoAcesso {
  foreach ($s in 'sshd','uvnc_service') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Registar "$s : $($svc.Status)" } else { Registar "$s : NAO INSTALADO" }
  }
  if (Get-Process winvnc -ErrorAction SilentlyContinue) { Registar 'winvnc : open' } else { Registar 'winvnc : closed' }
}
function LigarAcesso {
  Registar '=== ATIVAR ACESSO ==='
  $ts = 'C:\Program Files\Tailscale\tailscale.exe'
  if (Test-Path $ts) {
    $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
    if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser.' } else { Registar 'Tailscale ligado.' }
    Remove-Job $job -Force -ErrorAction SilentlyContinue
    Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
  }
  ServicosAcesso 'iniciar'
  EstadoAcesso
  Registar 'Acesso ativado.'
  AtualizarEstados
}
function DesligarAcesso {
  Registar '=== DESATIVAR ACESSO ==='
  ServicosAcesso 'parar'
  $ts = 'C:\Program Files\Tailscale\tailscale.exe'
  if (Test-Path $ts) { & $ts down 2>$null; Registar 'Tailscale desligado.' }
  EstadoAcesso
  Registar 'Acesso desativado: SSH e VNC fechados.'
  AtualizarEstados
}
$btnLigar.Add_Click({ LigarAcesso })
$btnDesligar.Add_Click({ DesligarAcesso })

function IniciarTudo {
  Registar '=== INICIAR TUDO ==='
  $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }; if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job; Registar 'Tailscale sign-in pending in the browser.' }; Remove-Job $job -Force -ErrorAction SilentlyContinue
  Start-Process 'C:\Program Files\Tailscale\tailscale-ipn.exe' -ErrorAction SilentlyContinue
  Registar 'Tailscale open.'
  foreach ($s in 'sshd','uvnc_service') { try { Start-Service $s -ErrorAction Stop; Registar "$s a correr." } catch { Registar "$s já estava a correr ou precisa de administrador." } }
  # UI-TARS sempre pelo lancador junto ao relógio (escondido, sem janela solta)
  LigarUiTarsRelogio 'iniciar tudo'
  try { $vbsTray = Join-Path $PSScriptRoot 'VISAO-PC-TRAY.vbs'; if (Test-Path $vbsTray) { Start-Process wscript.exe -ArgumentList ('"' + $vbsTray + '"') } else { IniciarDestacado 'visao-pc-tray' ('powershell.exe -NoProfile -ExecutionPolicy Bypass -File "' + (Join-Path $PSScriptRoot 'VISAO-PC-TRAY.ps1') + '"') | Out-Null }; Registar 'Tray icon started (destacado, sem prompt).' } catch { Registar "Tray icon FAILED to start: $($_.Exception.Message)" }
  IniciarServicosIA
  Registar 'Everything enabled.'
}
function PararPorPadrao($nome, $padroes) {
  $achou = $false
  Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
    Where-Object { $proc = $_; $proc.ProcessId -ne $PID -and $proc.CommandLine -notlike '*MENU-VISAO-PC*' -and $proc.CommandLine -notlike '*VISAO-PC-TRAY*' -and (@($padroes | Where-Object { $proc.CommandLine -like $_ -or $proc.ExecutablePath -like $_ }).Count -gt 0) } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (PID $($_.ProcessId))." }
  if (-not $achou) { Registar "$nome was not running." }
}
function PararPorPorta($nome, $porta) {
  $achou = $false
  Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue |
    Select-Object -ExpandProperty OwningProcess -Unique |
    Where-Object { $_ -ne $PID } |
    ForEach-Object { $achou = $true; Stop-Process -Id $_ -Force -ErrorAction SilentlyContinue; Registar "$nome stopped (port $porta, PID $_)." }
  if (-not $achou) { Registar "$nome was not listening on port $porta." }
}
function PararTudo {
  $pt = ($lang.SelectedIndex -eq 0)
  if ($pt) { $msg = 'Parar tudo descarrega/para o Unsloth, ComfyUI, Ollama/OpenJarvis e OpenCode, fecha o UI-TARS e o ícone do relógio e para UltraVNC, SSH e Tailscale. Liberta RAM e VRAM para jogar. O assistente perde o acesso a este PC até carregares em Iniciar tudo. Continuar?' ; $tit = 'Parar tudo' }
  else { $msg = 'Stop everything unloads/stops Unsloth, ComfyUI, Ollama/OpenJarvis and OpenCode, closes UI-TARS and the tray icon and stops UltraVNC, SSH and Tailscale. It frees RAM and VRAM for gaming. The assistant loses access to this PC until you press Start everything. Continue?' ; $tit = 'Stop everything' }
  $r = [System.Windows.Forms.MessageBox]::Show($msg, $tit, 'YesNo', 'Warning')
  if ($r -ne 'Yes') { Registar 'Stop everything cancelled.'; return }
  Registar '=== STOP EVERYTHING ==='
  # 1. Unsloth (only if selected): try to unload the model via API, then stop the server (frees VRAM)
  if ($checksIA[3].IsChecked) {
  $unloaded = $false
  foreach ($u in 'http://127.0.0.1:8888/models/unload','http://127.0.0.1:8888/v1/models/unload','http://127.0.0.1:8888/unload') {
    try {
      $h = @{}; if ($env:UNSLOTH_API_KEY) { $h['Authorization'] = 'Bearer ' + $env:UNSLOTH_API_KEY }
      Invoke-WebRequest $u -Method Post -Headers $h -TimeoutSec 5 -UseBasicParsing | Out-Null
      Registar "Unsloth model unloaded via $u"; $unloaded = $true; break
    } catch { }
  }
  if (-not $unloaded) { Registar 'Unsloth unload endpoint not available; stopping the server instead.' }
  PararPorPorta 'Unsloth' 8888
  PararPorPadrao 'Unsloth' @('*unsloth*','*llama-server*')
  } else { Registar 'Unsloth not selected; left running.' }
  # 2. ComfyUI (only if selected, frees VRAM)
  if ($checksIA[1].IsChecked) {
    PararPorPorta 'ComfyUI' 8188
    PararPorPadrao 'ComfyUI' @('*ComfyUI*main.py*','*ComfyUI_windows_portable*')
  } else { Registar 'ComfyUI not selected; left running.' }
  # 3. Ollama and OpenJarvis (only if selected)
  if ($checksIA[2].IsChecked) { PararPorPadrao 'OpenJarvis' @('*openjarvis*','*jarvis.cmd*','*jarvis chat*') }
  else { Registar 'OpenJarvis not selected; left running.' }
  if ($checksIA[0].IsChecked) {
    Stop-Process -Name 'ollama','ollama app' -Force -ErrorAction SilentlyContinue
    PararPorPorta 'Ollama' 11434
    Registar 'Ollama stopped.'
  } else { Registar 'Ollama not selected; left running.' }
  # 4. OpenCode local
  Stop-Process -Name 'opencode' -Force -ErrorAction SilentlyContinue
  PararPorPadrao 'OpenCode' @('*opencode*')
  # 5. UI-TARS and tray icon
  Stop-Process -Name 'UI-TARS' -Force -ErrorAction SilentlyContinue
  Registar 'UI-TARS closed.'
  Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like '*VISAO-PC-TRAY*' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
  Registar 'Tray icon closed.'
  # 6. Access services last, so the log above completes before access is cut
  foreach ($s in 'uvnc_service','sshd') { try { Stop-Service $s -Force -ErrorAction Stop; Registar "$s stopped." } catch { Registar "$s already stopped or needs administrator." } }
  Stop-Process -Name winvnc -Force -ErrorAction SilentlyContinue; Registar 'winvnc closed.'
  & 'C:\Program Files\Tailscale\tailscale.exe' down 2>$null
  Registar 'Tailscale disconnected. Everything stopped. RAM and VRAM freed for gaming.'
}
function Verificar {
  Registar '=== VERIFICAR ==='
  foreach ($s in 'Tailscale','sshd','uvnc_service') {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Registar "$s : $($svc.Status)" } else { Registar "$s : NAO INSTALADO" }
  }
  foreach ($proc in 'tailscale-ipn','UI-TARS','winvnc') {
    if (Get-Process $proc -ErrorAction SilentlyContinue) { Registar "$proc : open" } else { Registar "$proc : closed" }
  }
  $portasIA = @(11434,8188,0,8888)
  for ($i = 0; $i -lt 4; $i++) {
    if (-not $checksIA[$i].IsChecked) { Registar "$($servicosIA[$i]) : not selected"; continue }
    if ($portasIA[$i] -gt 0) {
      if (PortaAberta $portasIA[$i]) { Registar "$($servicosIA[$i]) : running (port $($portasIA[$i]))" }
      else { Registar "$($servicosIA[$i]) : NOT running (port $($portasIA[$i]))" }
    } else {
      $pJarvis = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*openjarvis*' -or $_.CommandLine -like '*jarvis chat*' }
      if ($pJarvis) { Registar 'OpenJarvis : open' } else { Registar 'OpenJarvis : closed' }
    }
  }
  Registar 'Check finished.'
}
$btnIniciar.Add_Click({ IniciarTudo })
$btnVerificar.Add_Click({ Verificar })
$btnParar.Add_Click({ PararTudo })

# Olhos e mãos (UI-TARS): campos de configuração para modelos locais
$script:caminhoUiTarsSetting = Join-Path $env:APPDATA 'ui-tars-desktop\ui_tars.setting.json'
function LerSettingUiTars {
  if (Test-Path $script:caminhoUiTarsSetting) {
    try { return (Get-Content $script:caminhoUiTarsSetting -Raw | ConvertFrom-Json) } catch { return $null }
  }
  return $null
}
function CarregarOlhos {
  $j = LerSettingUiTars
  if ($j) {
    if ($j.vlmProvider) { (Ctl 'ComboOlhosFornecedor').Text = [string]$j.vlmProvider }
    if ($j.vlmBaseUrl) { (Ctl 'TxtOlhosUrl').Text = [string]$j.vlmBaseUrl }
    if ($j.vlmModelName) { (Ctl 'TxtOlhosModelo').Text = [string]$j.vlmModelName }
    (Ctl 'ChkOlhosResponses').IsChecked = [bool]$j.useResponsesApi
    $n = ([string]$j.vlmApiKey).Length
    if ($n -gt 0) { (Ctl 'EstadoOlhosChave').Text = "Chave atual presente ($n caracteres). Vazio mantem." }
    else { (Ctl 'EstadoOlhosChave').Text = 'Sem chave guardada no UI-TARS.' }
  } else {
    (Ctl 'EstadoOlhosChave').Text = 'UI-TARS ainda sem definições guardadas.'
  }
}
function ChaveOlhosAtual {
  $nova = (Ctl 'PwdOlhosChave').Password
  if ($nova) { return $nova }
  $j = LerSettingUiTars
  if ($j) { return [string]$j.vlmApiKey }
  return ''
}
function TestarOlhos {
  $res = Ctl 'TxtResultadoOlhos'
  $url = (Ctl 'TxtOlhosUrl').Text.Trim().TrimEnd('/')
  $modelo = (Ctl 'TxtOlhosModelo').Text.Trim()
  if (-not $url) { $res.Text = 'URL base vazia.'; Registar $res.Text; return }
  try {
    $headers = @{}
    $chave = ChaveOlhosAtual
    # Ollama local nao precisa de chave; nao enviar a do Unsloth para la
    if ($chave -and $url -notmatch ':11434') { $headers['Authorization'] = 'Bearer ' + $chave }
    $r = Invoke-RestMethod ($url + '/models') -Headers $headers -TimeoutSec 20
    $ids = @($r.data | ForEach-Object { $_.id })
    $tem = if ($ids -contains $modelo) { 'modelo presente na lista' } else { 'modelo NAO aparece na lista (pode ser alias)' }
    $res.Text = "OK $($url)/models respondeu. Modelos: $($ids.Count). '$modelo': $tem."
  } catch {
    $res.Text = "Sem resposta de $url/models : $($_.Exception.Message)"
  }
  Registar ('Olhos e mãos (UI-TARS): ' + $res.Text)
}
function AplicarOlhos {
  $res = Ctl 'TxtResultadoOlhos'
  try {
    $j = LerSettingUiTars
    if (-not $j) { $j = [pscustomobject]@{ language='en'; operator='Local Computer Operator'; maxLoopCount=100; loopIntervalInMs=1000; searchEngineForBrowser='google'; reportStorageBaseUrl=''; utioBaseUrl='' } }
    $dir = Split-Path $script:caminhoUiTarsSetting -Parent
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    if (Test-Path $script:caminhoUiTarsSetting) {
      $bak = $script:caminhoUiTarsSetting + '.bak-antes-olhos-' + (Get-Date -Format 'yyyyMMdd-HHmmss')
      Copy-Item $script:caminhoUiTarsSetting $bak -Force
    }
    $j | Add-Member -NotePropertyName vlmProvider -NotePropertyValue (Ctl 'ComboOlhosFornecedor').Text.Trim() -Force
    $j | Add-Member -NotePropertyName vlmBaseUrl -NotePropertyValue (Ctl 'TxtOlhosUrl').Text.Trim() -Force
    $j | Add-Member -NotePropertyName vlmModelName -NotePropertyValue (Ctl 'TxtOlhosModelo').Text.Trim() -Force
    $j | Add-Member -NotePropertyName useResponsesApi -NotePropertyValue ([bool](Ctl 'ChkOlhosResponses').IsChecked) -Force
    $nova = (Ctl 'PwdOlhosChave').Password
    if ($nova) { $j | Add-Member -NotePropertyName vlmApiKey -NotePropertyValue $nova -Force }
    $json = $j | ConvertTo-Json -Depth 5
    [IO.File]::WriteAllText($script:caminhoUiTarsSetting, $json, (New-Object Text.UTF8Encoding($false)))
    (Ctl 'PwdOlhosChave').Clear()
    CarregarOlhos
    $res.Text = "Aplicado ao UI-TARS: $((Ctl 'ComboOlhosFornecedor').Text) | $((Ctl 'TxtOlhosUrl').Text) | modelo $((Ctl 'TxtOlhosModelo').Text). Fecha e volta a ligar o UI-TARS (botoes na guia Principal) para ele reler."
    Registar ('Olhos e mãos (UI-TARS): ' + $res.Text)
  } catch {
    $res.Text = "ERRO a aplicar ao UI-TARS: $($_.Exception.Message)"
    Registar $res.Text
  }
}
(Ctl 'BtnOlhosUnsloth').Add_Click({
  (Ctl 'ComboOlhosFornecedor').Text = 'Hugging Face for UI-TARS-1.5'
  (Ctl 'TxtOlhosUrl').Text = $txtDef[0].Text
  (Ctl 'TxtOlhosModelo').Text = $txtDef[2].Text
  (Ctl 'TxtResultadoOlhos').Text = 'Predefinição Unsloth: URL e modelo dos Modelos locais. Testa a ligação e aplica.'
})
(Ctl 'BtnOlhosOllama').Add_Click({
  (Ctl 'ComboOlhosFornecedor').Text = 'Hugging Face for UI-TARS-1.5'
  (Ctl 'TxtOlhosUrl').Text = $txtDef[1].Text
  (Ctl 'TxtOlhosModelo').Text = 'qwen3.5:2b'
  (Ctl 'TxtResultadoOlhos').Text = 'Predefinição Ollama: modelo de visão qwen3.5:2b (edita se tiveres outro). Sem chave. Testa a ligação e aplica.'
})
(Ctl 'BtnOlhosTestar').Add_Click({ TestarOlhos })
(Ctl 'BtnOlhosAplicar').Add_Click({ AplicarOlhos })
CarregarOlhos

# Restore saved choices if present
try {
  $cfgPath = Join-Path $script:PackageRoot 'visao-pc-config.json'
  if (Test-Path $cfgPath) {
    $cfgSaved = Get-Content $cfgPath -Raw | ConvertFrom-Json
    if ($null -ne $cfgSaved.ollama) { $checksIA[0].IsChecked = [bool]$cfgSaved.ollama }
    if ($null -ne $cfgSaved.comfyui) { $checksIA[1].IsChecked = [bool]$cfgSaved.comfyui }
    if ($null -ne $cfgSaved.openjarvis) { $checksIA[2].IsChecked = [bool]$cfgSaved.openjarvis }
    if ($null -ne $cfgSaved.unsloth) { $checksIA[3].IsChecked = [bool]$cfgSaved.unsloth }
    if ($cfgSaved.olhos_fornecedor) { (Ctl 'ComboOlhosFornecedor').Text = [string]$cfgSaved.olhos_fornecedor }
    if ($cfgSaved.olhos_url) { (Ctl 'TxtOlhosUrl').Text = [string]$cfgSaved.olhos_url }
    if ($cfgSaved.olhos_modelo) { (Ctl 'TxtOlhosModelo').Text = [string]$cfgSaved.olhos_modelo }
    if ($null -ne $cfgSaved.olhos_responses) { (Ctl 'ChkOlhosResponses').IsChecked = [bool]$cfgSaved.olhos_responses }
    if ($null -ne $cfgSaved.olhos_arranque_junto) { (Ctl 'ChkUiTarsJunto').IsChecked = [bool]$cfgSaved.olhos_arranque_junto }
  }
} catch { }
function PortaAberta($porta) {
  return [bool](Get-NetTCPConnection -LocalPort $porta -State Listen -ErrorAction SilentlyContinue)
}
function IniciarServicosIA {
  if ($checksIA[0].IsChecked) {
    if (PortaAberta 11434) { Registar 'Ollama already running.' }
    else {
      $ollamaExe = (Get-Command ollama -ErrorAction SilentlyContinue).Source
      if (-not $ollamaExe) { $ollamaExe = Join-Path $env:LOCALAPPDATA 'Programs\Ollama\ollama.exe' }
      if (Test-Path $ollamaExe) { IniciarDestacado 'ollama' ('"' + $ollamaExe + '" serve') | Out-Null; Registar 'Ollama started.' }
      else { Registar 'Ollama not found.' }
    }
  }
  if ($checksIA[1].IsChecked) {
    if (PortaAberta 8188) { Registar 'ComfyUI already running.' }
    elseif (Test-Path (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat')) { IniciarDestacado 'comfyui' ('call "' + (Join-Path $env:USERPROFILE 'visao-local\ComfyUI.bat') + '"') | Out-Null; Registar 'ComfyUI started.' }
    else { Registar 'ComfyUI.bat not found.' }
  }
  if ($checksIA[2].IsChecked) {
    if (Test-Path (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat')) { IniciarDestacado 'openjarvis' ('call "' + (Join-Path $env:USERPROFILE 'visao-local\OpenJarvis.bat') + '"') | Out-Null; Registar 'OpenJarvis started.' }
    else { Registar 'OpenJarvis.bat not found.' }
  }
  if ($checksIA[3].IsChecked) {
    if (PortaAberta 8888) { Registar 'Unsloth already running.' }
    else {
      $task = Get-ScheduledTask -TaskName 'VisaoUnslothStart' -ErrorAction SilentlyContinue
      if ($task) { Start-ScheduledTask -TaskName 'VisaoUnslothStart'; Registar 'Unsloth started (scheduled task).' }
      else { Registar 'Unsloth start task not found; open Unsloth Studio manually.' }
    }
  }
}
# Start with Windows (tray) + start all services with Windows
$atalhoArranque = Join-Path ([Environment]::GetFolderPath('Startup')) 'Visao PC Tray.lnk'
$chkArranqueSistema.IsChecked = (Test-Path $atalhoArranque)
$chkArranqueSistema.Add_Checked({ AtualizarArranqueSistema }); $chkArranqueSistema.Add_Unchecked({ AtualizarArranqueSistema })
function AtualizarArranqueSistema {
  try {
    if ($chkArranqueSistema.IsChecked) {
      $wsh = New-Object -ComObject WScript.Shell
      $atalho = $wsh.CreateShortcut($atalhoArranque)
      $atalho.TargetPath = Join-Path $env:SystemRoot 'System32\wscript.exe'
      $atalho.Arguments = '"' + (Join-Path $PSScriptRoot 'VISAO-PC-TRAY.vbs') + '"'
      $atalho.WorkingDirectory = $script:PackageRoot
      $atalho.Description = 'Visao PC tray (start with Windows)'
      $atalho.Save()
      Registar "Start with Windows: ON ($atalhoArranque)"
    } else {
      Remove-Item $atalhoArranque -Force -ErrorAction SilentlyContinue
      Registar 'Start with Windows: OFF (startup shortcut removed)'
    }
  } catch {
    Registar "Start with Windows FAILED: $($_.Exception.Message)"
  }
}
function IniciarTodosServicos {
  Registar '=== START ALL SERVICES ==='
  foreach ($cIA in $checksIA) { $cIA.IsChecked = $true }
  IniciarTudo
}
$atalhoArranqueServicos = Join-Path ([Environment]::GetFolderPath('Startup')) 'Visao PC Servicos.lnk'
$chkArranqueServicos.IsChecked = (Test-Path $atalhoArranqueServicos)
$chkArranqueServicos.Add_Checked({ AtualizarArranqueServicos }); $chkArranqueServicos.Add_Unchecked({ AtualizarArranqueServicos })
function AtualizarArranqueServicos {
  try {
    if ($chkArranqueServicos.IsChecked) {
      $wsh = New-Object -ComObject WScript.Shell
      $atalho = $wsh.CreateShortcut($atalhoArranqueServicos)
      $atalho.TargetPath = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
      $atalho.Arguments = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + (Join-Path $PSScriptRoot 'MENU-VISAO-PC.ps1') + '" -IniciarServicosArranque'
      $atalho.WorkingDirectory = $script:PackageRoot
      $atalho.Description = 'Visao PC: start all services with Windows'
      $atalho.Save()
      Registar "Start all services with Windows: ON ($atalhoArranqueServicos)"
    } else {
      Remove-Item $atalhoArranqueServicos -Force -ErrorAction SilentlyContinue
      Registar 'Start all services with Windows: OFF (startup shortcut removed)'
    }
  } catch {
    Registar "Start all services with Windows FAILED: $($_.Exception.Message)"
  }
}


function GuardarDefinicoes {
  $cfg = @{ unsloth_url=$txtDef[0].Text; ollama_url=$txtDef[1].Text; modelo_local=$txtDef[2].Text; modelo_gemini=$txtDef[3].Text; ollama=$checksIA[0].IsChecked; comfyui=$checksIA[1].IsChecked; openjarvis=$checksIA[2].IsChecked; unsloth=$checksIA[3].IsChecked; olhos_fornecedor=(Ctl 'ComboOlhosFornecedor').Text; olhos_url=(Ctl 'TxtOlhosUrl').Text; olhos_modelo=(Ctl 'TxtOlhosModelo').Text; olhos_responses=[bool](Ctl 'ChkOlhosResponses').IsChecked; olhos_arranque_junto=[bool](Ctl 'ChkUiTarsJunto').IsChecked }
  $cfg | ConvertTo-Json | Set-Content (Join-Path $script:PackageRoot 'visao-pc-config.json') -Encoding UTF8
  Registar 'Definicoes guardadas em visao-pc-config.json'
}
function TestarModelos {
  foreach ($u in $txtDef[0].Text,$txtDef[1].Text) {
    try { $r = Invoke-WebRequest ($u.TrimEnd('/') + '/models') -TimeoutSec 5 -UseBasicParsing; Registar "$u : OK ($($r.StatusCode))" }
    catch { Registar "$u : sem resposta" }
  }
}
$btnGuardar.Add_Click({ GuardarDefinicoes })
$btnTestar.Add_Click({ TestarModelos })


# Assistant connection module: autonomous check + summary to send the assistant
$script:resumoAssistente = ''
function EhAdmin {
  # Conta administradora, mesmo sem elevacao: o sshd le administrators_authorized_keys
  # para contas do grupo Administradores (S-1-5-32-544), nao so com token elevado.
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  if ((New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { return $true }
  if ($id.Groups | Where-Object { $_.Value -eq 'S-1-5-32-544' }) { return $true }
  try {
    $membros = @(Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction Stop | ForEach-Object { $_.Name })
    return ($membros -contains "$env:COMPUTERNAME\$env:USERNAME" -or $membros -contains $env:USERNAME)
  } catch { return $false }
}
function CaminhoChave {
  if (EhAdmin) { return 'C:\ProgramData\ssh\administrators_authorized_keys' }
  return (Join-Path $env:USERPROFILE '.ssh\authorized_keys')
}
function MostrarLigacaoAssistente {
  $pt = ($lang.SelectedIndex -eq 0)
  [xml]$x2 = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
 Title="Ligação do assistente" Width="776" Height="686" MinWidth="656" MinHeight="560" WindowStartupLocation="CenterScreen"
 FontFamily="Segoe UI" FontSize="12" Foreground="#17242B" Background="#F4F7F8">
 <Window.Resources>
  <Style x:Key="Card" TargetType="Border"><Setter Property="Background" Value="White"/><Setter Property="BorderBrush" Value="#D7E1E5"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="10"/><Setter Property="Padding" Value="12,10"/></Style>
  <Style x:Key="H2" TargetType="TextBlock"><Setter Property="FontSize" Value="11"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#52707B"/><Setter Property="Margin" Value="0,0,0,8"/></Style>
  <Style x:Key="Btn" TargetType="Button">
   <Setter Property="FontSize" Value="12"/><Setter Property="Foreground" Value="#17242B"/><Setter Property="Background" Value="White"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Padding" Value="10,0"/><Setter Property="Height" Value="38"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
    <Border x:Name="B" Background="{TemplateBinding Background}" BorderBrush="#AEBFC6" BorderThickness="1" CornerRadius="7">
     <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
    </Border>
    <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="B" Property="Background" Value="#EEF6F5"/></Trigger><Trigger Property="IsEnabled" Value="False"><Setter TargetName="B" Property="Opacity" Value="0.55"/></Trigger></ControlTemplate.Triggers>
   </ControlTemplate></Setter.Value></Setter>
  </Style>
  <Style x:Key="MainBtn" TargetType="Button" BasedOn="{StaticResource Btn}"><Setter Property="Background" Value="#0F766E"/><Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/></Style>
  <Style TargetType="TextBox">
   <Setter Property="FontSize" Value="12"/><Setter Property="BorderBrush" Value="#BCCBD1"/><Setter Property="Background" Value="White"/>
   <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
    <Border Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="6">
     <ScrollViewer x:Name="PART_ContentHost" Margin="7,4,7,4"/>
    </Border></ControlTemplate></Setter.Value></Setter>
  </Style>
 </Window.Resources>
 <Grid>
  <Grid.RowDefinitions><RowDefinition Height="52"/><RowDefinition Height="*"/><RowDefinition Height="66"/></Grid.RowDefinitions>
  <Border Grid.Row="0" Background="White" BorderBrush="#D7E1E5" BorderThickness="0,0,0,1" Padding="14,0">
   <Grid><Grid.ColumnDefinitions><ColumnDefinition Width="30"/><ColumnDefinition Width="10"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Border Width="30" Height="30" CornerRadius="8" Background="#0F766E" VerticalAlignment="Center"><TextBlock Text="V" Foreground="White" FontWeight="Bold" FontSize="15" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
    <StackPanel Grid.Column="2" VerticalAlignment="Center">
     <TextBlock x:Name="Titulo2" Text="Ligação do assistente" FontSize="16" FontWeight="Bold" LineHeight="19"/>
     <TextBlock x:Name="Subtitulo2" Text="Resumo e QR sem palavras-passe · rede privada Tailscale" FontSize="11" Foreground="#63757D" LineHeight="14"/>
    </StackPanel>
   </Grid>
  </Border>
  <Grid Grid.Row="1" Margin="12,10,12,10">
   <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="10"/><ColumnDefinition Width="252"/></Grid.ColumnDefinitions>
   <Grid Grid.Column="0">
    <Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="10"/><RowDefinition Height="Auto"/><RowDefinition Height="10"/><RowDefinition Height="104"/></Grid.RowDefinitions>
    <Border Grid.Row="0" Style="{StaticResource Card}">
     <Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <TextBlock x:Name="HEstado" Text="ESTADO" Style="{StaticResource H2}"/>
      <TextBox x:Name="InfoBox" Grid.Row="1" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontFamily="Consolas"/>
     </Grid>
    </Border>
    <Border Grid.Row="2" Style="{StaticResource Card}">
     <StackPanel>
      <TextBlock x:Name="HChave" Text="CHAVE PÚBLICA DO ASSISTENTE (COLA AQUI)" Style="{StaticResource H2}"/>
      <TextBox x:Name="TxtChave" Height="52" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontFamily="Consolas" FontSize="11"/>
     </StackPanel>
    </Border>
    <Border Grid.Row="4" Style="{StaticResource Card}">
     <Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
      <TextBlock x:Name="HResumo" Text="RESUMO PARA ENVIAR" Style="{StaticResource H2}"/>
      <TextBox x:Name="ResumoBox" Grid.Row="1" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontFamily="Consolas" FontSize="11"/>
     </Grid>
    </Border>
   </Grid>
   <Border Grid.Column="2" Style="{StaticResource Card}">
    <StackPanel>
     <TextBlock x:Name="HQr" Text="QR PARA O ASSISTENTE" Style="{StaticResource H2}"/>
     <Border Background="White" BorderBrush="#D7E1E5" BorderThickness="1" CornerRadius="8" Padding="6">
      <Image x:Name="PicQr" Width="214" Height="214" Stretch="Uniform"/>
     </Border>
     <TextBlock x:Name="NotaQr" Text="Sem palavras-passe. Mostra ao assistente ou fotografa com o telemóvel." FontSize="11" Foreground="#63757D" TextWrapping="Wrap" Margin="0,8,0,0"/>
     <Button x:Name="BtnQr" Style="{StaticResource Btn}" Content="Atualizar QR" Margin="0,10,0,0"/>
    </StackPanel>
   </Border>
  </Grid>
  <Border Grid.Row="2" Background="White" BorderBrush="#D7E1E5" BorderThickness="0,1,0,0" Padding="12,10">
   <Grid>
    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/><ColumnDefinition Width="8"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
    <Button x:Name="BtnVer2" Grid.Column="0" Style="{StaticResource MainBtn}" Content="Verificar"/>
    <Button x:Name="BtnChave2" Grid.Column="2" Style="{StaticResource Btn}" Content="Guardar chave"/>
    <Button x:Name="BtnCopiar2" Grid.Column="4" Style="{StaticResource Btn}" Content="Copiar resumo"/>
    <Button x:Name="BtnFechar2" Grid.Column="6" Style="{StaticResource Btn}" Content="Fechar"/>
   </Grid>
  </Border>
 </Grid>
</Window>
"@
  $f2 = [System.Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $x2))
  function C2($n){ return $f2.FindName($n) }
  if (-not $pt) {
    $f2.Title='Assistant connection'; (C2 'Titulo2').Text='Assistant connection'
    (C2 'Subtitulo2').Text='Summary and QR with no passwords · private Tailscale network'
    (C2 'HEstado').Text='STATUS'; (C2 'HChave').Text='ASSISTANT PUBLIC KEY (PASTE HERE)'; (C2 'HResumo').Text='SUMMARY TO SEND'
    (C2 'HQr').Text='QR FOR THE ASSISTANT'; (C2 'NotaQr').Text='No passwords. Show it to the assistant or photograph it with the phone.'
    (C2 'BtnQr').Content='Refresh QR'; (C2 'BtnVer2').Content='Check'; (C2 'BtnChave2').Content='Save key'
    (C2 'BtnCopiar2').Content='Copy summary'; (C2 'BtnFechar2').Content='Close'
  }
  $info = C2 'InfoBox'; $txtChave = C2 'TxtChave'; $resumo = C2 'ResumoBox'; $picQr = C2 'PicQr'; $btnQr = C2 'BtnQr'
  function Dizer($m){ $info.AppendText($m + "`r`n"); $info.ScrollToEnd(); $info.Dispatcher.Invoke([action]{}, [System.Windows.Threading.DispatcherPriority]::Background) }
  $script:qrBusy = $false
  function TestarPythonReal($exe, $argsExtra) {
    if (-not $exe) { return $null }
    if ($exe -like '*\Microsoft\WindowsApps\*') { return $null }
    if (-not (Test-Path $exe)) { return $null }
    try {
      $v = & $exe @argsExtra --version 2>$null
      if ($LASTEXITCODE -eq 0 -and "$v" -match 'Python 3') { return @{ Exe = $exe; Args = @($argsExtra); Versao = "$v".Trim() } }
    } catch { }
    return $null
  }
  function ObterPythonReal {
    $candidatos = @()
    foreach ($raiz in 'HKCU:\Software\Python\PythonCore','HKLM:\Software\Python\PythonCore','HKLM:\Software\WOW6432Node\Python\PythonCore') {
      try {
        foreach ($k in (Get-ChildItem $raiz -ErrorAction SilentlyContinue)) {
          $ip = (Get-ItemProperty (Join-Path $k.PSPath 'InstallPath') -ErrorAction SilentlyContinue).'(default)'
          if ($ip) { $candidatos += @{ Exe = (Join-Path $ip 'python.exe'); Args = @() } }
        }
      } catch { }
    }
    foreach ($v in '313','312','311','310','39') {
      $candidatos += @{ Exe = "$env:LOCALAPPDATA\Programs\Python\Python$v\python.exe"; Args = @() }
      $candidatos += @{ Exe = "C:\Program Files\Python$v\python.exe"; Args = @() }
    }
    foreach ($nome in 'python','python3') {
      foreach ($c in @(Get-Command $nome -All -ErrorAction SilentlyContinue)) { $candidatos += @{ Exe = $c.Source; Args = @() } }
    }
    foreach ($c in @(Get-Command py -All -ErrorAction SilentlyContinue)) { $candidatos += @{ Exe = $c.Source; Args = @('-3') } }
    $vistos = @{}
    foreach ($cand in $candidatos) {
      $chave = "$($cand.Exe)|$($cand.Args -join ' ')"
      if ($vistos.ContainsKey($chave)) { continue }
      $vistos[$chave] = $true
      $ok = TestarPythonReal $cand.Exe $cand.Args
      if ($ok) { return $ok }
    }
    return $null
  }
  function InstalarPythonQr($dirQr) {
    $winget = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $winget) {
      Dizer $(if ($pt) { 'QR: este PC não tem Python real nem winget. Usa Copiar resumo e envia ao assistente.' } else { 'QR: this PC has no real Python and no winget. Use Copy summary and send it to the assistant.' })
      return $null
    }
    Dizer $(if ($pt) { 'QR: a instalar o Python 3.12 oficial pelo winget, numa janela visível. Pode demorar alguns minutos, não feches essa janela.' } else { 'QR: installing official Python 3.12 with winget, in a visible window. It can take a few minutes, do not close that window.' })
    $logPy = Join-Path $dirQr 'python-install.log'
    $scriptPy = Join-Path $dirQr 'install-python.ps1'
    $msgPy = if ($pt) { 'A instalar Python 3.12 oficial (winget). Não feches esta janela.' } else { 'Installing official Python 3.12 (winget). Do not close this window.' }
    $conteudoPy = @"
`$Host.UI.RawUI.WindowTitle = 'Visao PC - Python'
Start-Transcript -Path '$logPy' -Force | Out-Null
Write-Host '$msgPy'
winget install --id Python.Python.3.12 --exact --silent --scope user --accept-package-agreements --accept-source-agreements
Write-Host "winget exit code: `$LASTEXITCODE"
Stop-Transcript | Out-Null
"@
    Set-Content -Path $scriptPy -Value $conteudoPy -Encoding ASCII
    try { Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',"`"$scriptPy`"" -Wait }
    catch {
      Dizer $(if ($pt) { 'QR: não consegui abrir a janela de instalação do Python. Usa Copiar resumo.' } else { 'QR: could not open the Python install window. Use Copy summary.' })
      return $null
    }
    try { $env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User') } catch { }
    $py = ObterPythonReal
    if ($py) { Dizer "$(if ($pt) { 'Python instalado e verificado' } else { 'Python installed and verified' }): $($py.Versao)"; return $py }
    Dizer "$(if ($pt) { 'QR: a instalação do Python não terminou bem. Detalhe em' } else { 'QR: Python installation did not finish well. Details in' }) $logPy"
    return $null
  }
  function AtualizarQr {
    if (-not $script:resumoAssistente) { return }
    if ($script:qrBusy) { return }
    $script:qrBusy = $true
    $btnQr.IsEnabled = $false
    try {
      $instrucoes = if ($pt) { 'Assistente: liga por SSH via Tailscale ao utilizador e endereço acima. Envia a tua chave pública ao dono para colar em Guardar chave. Nunca peças palavras-passe nem chaves privadas.' } else { 'Assistant: connect by SSH over Tailscale to the user and address above. Send your public key to the owner to paste in Save key. Never ask for passwords or private keys.' }
      $conteudo = $script:resumoAssistente + "`n" + $instrucoes
      $dirQr = Join-Path $env:TEMP 'visao-qr'
      if (-not (Test-Path $dirQr)) { New-Item -ItemType Directory -Path $dirQr -Force | Out-Null }
      $txtQr = Join-Path $dirQr 'qr.txt'; $pngQr = Join-Path $dirQr 'qr.png'; $pyQr = Join-Path $dirQr 'qr_gen.py'; $logQr = Join-Path $dirQr 'qr.log'
      Set-Content -Path $txtQr -Value $conteudo -Encoding UTF8
      $codigo = @'
import sys, subprocess
try:
    import segno
except ImportError:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "--quiet", "segno"])
    import segno
texto = open(sys.argv[1], encoding="utf-8-sig").read()
segno.make(texto, error="m").save(sys.argv[2], scale=8, border=2)
'@
      Set-Content -Path $pyQr -Value $codigo -Encoding ASCII
      if (Test-Path $pngQr) { Remove-Item $pngQr -Force -ErrorAction SilentlyContinue }
      $python = ObterPythonReal
      if (-not $python) { $python = InstalarPythonQr $dirQr }
      if (-not $python) { return }
      Dizer $(if ($pt) { 'A gerar QR localmente...' } else { 'Generating QR locally...' })
      $saida = & $python.Exe @($python.Args) $pyQr $txtQr $pngQr 2>&1
      $codigoSaida = $LASTEXITCODE
      Set-Content -Path $logQr -Value ($saida | Out-String) -Encoding UTF8
      if ($codigoSaida -eq 0 -and (Test-Path $pngQr) -and ((Get-Item $pngQr).Length -gt 0)) {
        $bytes = [System.IO.File]::ReadAllBytes($pngQr)
        $ms = New-Object System.IO.MemoryStream(,$bytes)
        $bmp = New-Object System.Windows.Media.Imaging.BitmapImage
        $bmp.BeginInit(); $bmp.CacheOption = 'OnLoad'; $bmp.StreamSource = $ms; $bmp.EndInit(); $bmp.Freeze()
        $picQr.Source = $bmp
        Dizer $(if ($pt) { 'QR pronto. Mostra ao assistente ou fotografa com o telemóvel.' } else { 'QR ready. Show it to the assistant or photograph it with the phone.' })
      } else {
        Dizer "$(if ($pt) { 'QR não foi gerado desta vez. Carrega Atualizar QR outra vez. Detalhe em' } else { 'QR was not generated this time. Press Refresh QR again. Details in' }) $logQr"
      }
    } catch {
      Dizer $(if ($pt) { 'QR não foi gerado desta vez. Carrega Atualizar QR outra vez, ou usa Copiar resumo.' } else { 'QR was not generated this time. Press Refresh QR again, or use Copy summary.' })
    } finally {
      $script:qrBusy = $false
      $btnQr.IsEnabled = $true
    }
  }
  $btnQr.Add_Click({ AtualizarQr })
  function VerificarLigacao {
    $info.Clear(); $resumo.Clear()
    $admin = EhAdmin
    $tipoUser = if ($admin) { if ($pt) {'administrador'} else {'administrator'} } else { if ($pt) {'normal'} else {'standard'} }
    Dizer "$(if ($pt) {'PC'} else {'PC name'}): $env:COMPUTERNAME"
    Dizer "$(if ($pt) {'Utilizador Windows'} else {'Windows user'}): $env:USERNAME ($tipoUser)"
    $tsExe = 'C:\Program Files\Tailscale\tailscale.exe'
    $tsIp = ''; $tsEstado = ''
    if (-not (Test-Path $tsExe)) {
      Dizer $(if ($pt) { 'Tailscale: NÃO INSTALADO. Guia Instalar > Tailscale > Instalar.' } else { 'Tailscale: NOT INSTALLED. Install tab > Tailscale > Install.' })
      $tsEstado = 'not installed'
    } else {
      try {
        $st = (& $tsExe status --json 2>$null | ConvertFrom-Json)
        $tsEstado = $st.BackendState
        if ($st.Self.TailscaleIPs) { $tsIp = $st.Self.TailscaleIPs[0] }
      } catch { $tsEstado = 'unknown' }
      Dizer "Tailscale: $tsEstado"
      if ($tsIp) { Dizer "$(if ($pt) {'Endereço Tailscale'} else {'Tailscale address'}): $tsIp" }
      if ($tsEstado -ne 'Running' -or -not $tsIp) {
        Dizer $(if ($pt) { 'A abrir o login/aprovação do Tailscale no navegador. Termina o login e aprova este aparelho, depois carrega Verificar outra vez.' } else { 'Opening Tailscale sign-in/approval in the browser. Finish sign-in and approve this device, then press Check again.' })
        Start-Process 'https://login.tailscale.com/admin/machines'
        $job = Start-Job { & 'C:\Program Files\Tailscale\tailscale.exe' up }
        if (-not (Wait-Job $job -Timeout 20)) { Stop-Job $job }
        Remove-Job $job -Force -ErrorAction SilentlyContinue
      }
    }
    $sshd = Get-Service sshd -ErrorAction SilentlyContinue
    if ($sshd) { Dizer "SSH (sshd): $($sshd.Status)" } else { Dizer $(if ($pt) { 'SSH: NÃO INSTALADO. Guia Instalar > OpenSSH Server > Instalar.' } else { 'SSH: NOT INSTALLED. Install tab > OpenSSH Server > Install.' }) }
    $kp = CaminhoChave
    Dizer "$(if ($pt) {'Ficheiro da chave'} else {'Key file'}): $kp"
    $temChave = $false
    if (Test-Path $kp) {
      $linhas = @(Get-Content $kp -ErrorAction SilentlyContinue | Where-Object { $_ -match '(ssh-|ecdsa-)' })
      $temChave = ($linhas.Count -gt 0)
      Dizer "$(if ($pt) {'Chaves públicas guardadas'} else {'Public keys saved'}): $($linhas.Count)"
    } else { Dizer $(if ($pt) { 'Chaves públicas guardadas: 0 (ficheiro ainda não existe)' } else { 'Public keys saved: 0 (file does not exist yet)' }) }
    $script:resumoAssistente = @"
$(if ($pt) {'Ligação do assistente'} else {'Assistant connection'})
PC: $env:COMPUTERNAME
$(if ($pt) {'Utilizador Windows'} else {'Windows user'}): $env:USERNAME ($tipoUser)
Tailscale: $tsEstado
$(if ($pt) {'Endereço Tailscale'} else {'Tailscale address'}): $(if ($tsIp) {$tsIp} else {'?'})
SSH: $(if ($sshd) {$sshd.Status} else {'not installed'})
$(if ($pt) {'Chave do assistente guardada'} else {'Assistant key saved'}): $(if ($temChave) {'yes'} else {'no'})
"@
    $resumo.Text = ($script:resumoAssistente -replace "`n","`r`n")
    Dizer $(if ($pt) { 'Resumo pronto abaixo. Carrega Copiar resumo e envia ao assistente. Nunca envies palavras-passe nem chaves privadas.' } else { 'Summary ready below. Press Copy summary and send it to the assistant. Never send passwords or private keys.' })
    AtualizarQr
  }
  function AdicionarChave {
    $chave = $txtChave.Text.Trim()
    if ($chave -notmatch '^(ssh-ed25519|ssh-rsa|ecdsa-sha2-\S+)\s+\S+') {
      Dizer $(if ($pt) { 'Isso não parece uma chave pública. Cola a linha completa que começa por ssh-ed25519.' } else { 'That does not look like a public key. Paste the full line starting with ssh-ed25519.' })
      return
    }
    $kp = CaminhoChave
    $dir = Split-Path $kp
    try {
      if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
      $existentes = @()
      if (Test-Path $kp) { $existentes = @(Get-Content $kp -ErrorAction SilentlyContinue) }
      $material = ($chave -split '\s+')[1]
      if ($existentes | Where-Object { $_ -like "*$material*" }) {
        Dizer $(if ($pt) { 'Essa chave já estava guardada, não dupliquei.' } else { 'That key was already saved, not duplicated.' })
      } else {
        Add-Content -Path $kp -Value $chave -Encoding ASCII -ErrorAction Stop
        Dizer $(if ($pt) { 'Chave guardada.' } else { 'Key saved.' })
      }
      if (EhAdmin) { icacls $kp /inheritance:r /grant 'Administrators:F' /grant 'SYSTEM:F' | Out-Null }
      else { icacls $kp /inheritance:r /grant "${env:USERNAME}:F" | Out-Null }
    } catch {
      Dizer $(if ($pt) { 'Sem permissão para escrever no ficheiro da chave. Fecha o menu, abre-o como administrador e guarda outra vez.' } else { 'No permission to write the key file. Close the menu, open it as administrator and save again.' })
      return
    }
    Dizer $(if ($pt) { 'Permissões do ficheiro corrigidas. A verificar outra vez...' } else { 'File permissions fixed. Checking again...' })
    VerificarLigacao
  }
  (C2 'BtnVer2').Add_Click({ VerificarLigacao })
  (C2 'BtnChave2').Add_Click({ AdicionarChave })
  (C2 'BtnCopiar2').Add_Click({ if ($script:resumoAssistente) { [System.Windows.Clipboard]::SetText($script:resumoAssistente); Dizer $(if ($pt) { 'Resumo copiado.' } else { 'Summary copied.' }) } })
  (C2 'BtnFechar2').Add_Click({ $f2.Close() })
  $f2.Add_ContentRendered({ VerificarLigacao })
  [void]$f2.ShowDialog()
}

$btnLigacao.Add_Click({ MostrarLigacaoAssistente })


$lang.Add_SelectionChanged({
  $pt = ($lang.SelectedIndex -eq 0)
  if ($pt) {
    (Ctl 'Subtitulo').Text='Dar acesso ao assistente · rede privada Tailscale'; (Ctl 'EstadoLigacao').Text='Ligado'
    (Ctl 'TabPrincipal').Header='Principal'; (Ctl 'TabInstalar').Header='Instalar'; (Ctl 'TabDefinicoes').Header='Definições'; (Ctl 'HInstalar').Text='INSTALAR'; (Ctl 'HModelos').Text='MODELOS LOCAIS'; (Ctl 'HServicos').Text='SERVIÇOS LOCAIS DE IA'; (Ctl 'HRegisto').Text='REGISTO'
    (Ctl 'LblModeloLocal').Text='Modelo local'; (Ctl 'LblModeloGemini').Text='Modelo Gemini'
    (Ctl 'HOlhos').Text='OLHOS E MÃOS (UI-TARS) — MODELOS LOCAIS'; (Ctl 'LblOlhosFornecedor').Text='Fornecedor'; (Ctl 'LblOlhosModelo').Text='Modelo (visão)'; (Ctl 'LblOlhosUrl').Text='URL base (OpenAI compatível)'; (Ctl 'LblOlhosChave').Text='Chave API (vazio mantém a atual)'; (Ctl 'TxtOlhosResponses').Text='Usar Responses API'; (Ctl 'BtnOlhosUnsloth').Content='Usar Unsloth'; (Ctl 'BtnOlhosOllama').Content='Usar Ollama'; (Ctl 'BtnOlhosTestar').Content='Testar ligação'; (Ctl 'BtnOlhosAplicar').Content='Aplicar ao UI-TARS'
    (Ctl 'TxtArranqueSistema').Text='Iniciar com o Windows'; (Ctl 'TxtArranqueServicos').Text='Iniciar todos os serviços com o Windows'; (Ctl 'TxtUiTarsJunto').Text='Iniciar UI-TARS junto com o Visão PC (escondido, só no relógio)'
    (Ctl 'NotaServicos').Text='Sem janelas abertas: fechado sem matar, sempre disponível junto ao relógio.'
    $btnInstalar.Content='Instalar selecionados'; $btnLigar.Content='Ativar acesso'; $btnDesligar.Content='Desativar acesso'
    $btnIniciar.Content='Iniciar tudo'; $btnVerificar.Content='Verificar tudo'; $btnParar.Content='Parar tudo'
    $btnGuardar.Content='Guardar definições'; $btnTestar.Content='Testar modelos'; $btnLigacao.Content='Ligação do assistente'
    $descPt=@('rede privada','comandos remotos','ecrã, rato e teclado','agente local · Node.js','modelo Unsloth','ambiente de trabalho','agente gráfico local','modelos locais','modelos locais · porta 11434','assistente local')
    for($i=0;$i -lt 10;$i++){ (Ctl "Desc$i").Text=$descPt[$i] }; AtualizarEstados
    (Ctl 'Nome4').Text='Proxy Gemini local'; (Ctl 'Nome5').Text='Scripts ativar/desativar'
  } else {
    (Ctl 'Subtitulo').Text='Give the assistant access · private Tailscale network'; (Ctl 'EstadoLigacao').Text='Connected'
    (Ctl 'TabPrincipal').Header='Main'; (Ctl 'TabDefinicoes').Header='Settings'; (Ctl 'HInstalar').Text='INSTALL'; (Ctl 'HModelos').Text='LOCAL MODELS'; (Ctl 'HServicos').Text='LOCAL AI SERVICES'; (Ctl 'HRegisto').Text='LOG'
    (Ctl 'LblModeloLocal').Text='Local model'; (Ctl 'LblModeloGemini').Text='Gemini model'
    (Ctl 'HOlhos').Text='EYES AND HANDS (UI-TARS) — LOCAL MODELS'; (Ctl 'LblOlhosFornecedor').Text='Provider'; (Ctl 'LblOlhosModelo').Text='Model (vision)'; (Ctl 'LblOlhosUrl').Text='Base URL (OpenAI compatible)'; (Ctl 'LblOlhosChave').Text='API key (empty keeps current)'; (Ctl 'TxtOlhosResponses').Text='Use Responses API'; (Ctl 'BtnOlhosUnsloth').Content='Use Unsloth'; (Ctl 'BtnOlhosOllama').Content='Use Ollama'; (Ctl 'BtnOlhosTestar').Content='Test connection'; (Ctl 'BtnOlhosAplicar').Content='Apply to UI-TARS'
    (Ctl 'TxtArranqueSistema').Text='Start with Windows'; (Ctl 'TxtArranqueServicos').Text='Start all services with Windows'; (Ctl 'TxtUiTarsJunto').Text='Start UI-TARS together with Visao PC (hidden, tray only)'
    (Ctl 'NotaServicos').Text='No open windows: closed without killing, always available in the tray.'
    $btnInstalar.Content='Install selected'; $btnLigar.Content='Enable access'; $btnDesligar.Content='Disable access'
    $btnIniciar.Content='Start everything'; $btnVerificar.Content='Check everything'; $btnParar.Content='Stop everything'
    $btnGuardar.Content='Save settings'; $btnTestar.Content='Test models'; $btnLigacao.Content='Assistant connection'
    $descEn=@('private network','remote commands','screen, mouse and keyboard','local agent · Node.js','Unsloth model','desktop','local graphical agent','local models','local models · port 11434','local assistant')
    for($i=0;$i -lt 10;$i++){ (Ctl "Desc$i").Text=$descEn[$i] }; AtualizarEstados
    (Ctl 'Nome4').Text='Local Gemini proxy'; (Ctl 'Nome5').Text='Enable/disable scripts'
  }
})
# Caixa "Iniciar UI-TARS junto com o Visao PC": guarda logo na configuracao
# (o tray le olhos_arranque_junto ao arrancar) e, ao marcar, liga ja.
function GuardarUiTarsJunto {
  try {
    $cfgPath = Join-Path $script:PackageRoot 'visao-pc-config.json'
    $cfg = @{}
    if (Test-Path $cfgPath) { (Get-Content $cfgPath -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $cfg[$_.Name] = $_.Value } }
    $cfg['olhos_arranque_junto'] = [bool](Ctl 'ChkUiTarsJunto').IsChecked
    $cfg | ConvertTo-Json | Set-Content $cfgPath -Encoding UTF8
    Registar ("Iniciar UI-TARS junto com o Visao PC: " + $(if ((Ctl 'ChkUiTarsJunto').IsChecked) { 'ON' } else { 'OFF' }))
  } catch { Registar "ERRO a guardar arranque junto do UI-TARS: $($_.Exception.Message)" }
}
(Ctl 'ChkUiTarsJunto').Add_Checked({ GuardarUiTarsJunto; LigarUiTarsRelogio 'junto com o Visao PC' })
(Ctl 'ChkUiTarsJunto').Add_Unchecked({ GuardarUiTarsJunto })
if ($IniciarServicosArranque) { IniciarTodosServicos; return }
AtualizarEstados
# Abrir o Visao PC tambem liga o UI-TARS escondido, se a caixa estiver marcada
if ((Ctl 'ChkUiTarsJunto').IsChecked) { LigarUiTarsRelogio 'junto com o Visao PC' }
[void]$form.ShowDialog()
