param([switch]$DcsBridge)
$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Runtime.InteropServices;
using Microsoft.Win32.SafeHandles;

public static class PxnHidV4
{
    const uint DIGCF_PRESENT = 0x2;
    const uint DIGCF_DEVICEINTERFACE = 0x10;
    const uint GENERIC_READ = 0x80000000;
    const uint GENERIC_WRITE = 0x40000000;
    const uint FILE_SHARE_READ = 0x1;
    const uint FILE_SHARE_WRITE = 0x2;
    const uint OPEN_EXISTING = 3;

    [StructLayout(LayoutKind.Sequential)]
    struct SP_DEVICE_INTERFACE_DATA {
        public int cbSize;
        public Guid InterfaceClassGuid;
        public int Flags;
        public IntPtr Reserved;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct HIDD_ATTRIBUTES {
        public int Size;
        public ushort VendorID;
        public ushort ProductID;
        public ushort VersionNumber;
    }

    [StructLayout(LayoutKind.Sequential)]
    struct HIDP_CAPS {
        public ushort Usage;
        public ushort UsagePage;
        public ushort InputReportByteLength;
        public ushort OutputReportByteLength;
        public ushort FeatureReportByteLength;
        [MarshalAs(UnmanagedType.ByValArray, SizeConst=17)]
        public ushort[] Reserved;
        public ushort NumberLinkCollectionNodes;
        public ushort NumberInputButtonCaps;
        public ushort NumberInputValueCaps;
        public ushort NumberInputDataIndices;
        public ushort NumberOutputButtonCaps;
        public ushort NumberOutputValueCaps;
        public ushort NumberOutputDataIndices;
        public ushort NumberFeatureButtonCaps;
        public ushort NumberFeatureValueCaps;
        public ushort NumberFeatureDataIndices;
    }

    [DllImport("hid.dll")]
    static extern void HidD_GetHidGuid(out Guid hidGuid);

    [DllImport("hid.dll", SetLastError=true)]
    static extern bool HidD_GetAttributes(SafeFileHandle handle, ref HIDD_ATTRIBUTES attributes);

    [DllImport("hid.dll", SetLastError=true)]
    static extern bool HidD_GetPreparsedData(SafeFileHandle handle, out IntPtr preparsedData);

    [DllImport("hid.dll", SetLastError=true)]
    static extern bool HidD_FreePreparsedData(IntPtr preparsedData);

    [DllImport("hid.dll")]
    static extern int HidP_GetCaps(IntPtr preparsedData, ref HIDP_CAPS capabilities);

    [DllImport("setupapi.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern IntPtr SetupDiGetClassDevsW(ref Guid classGuid, IntPtr enumerator, IntPtr hwndParent, uint flags);

    [DllImport("setupapi.dll", SetLastError=true)]
    static extern bool SetupDiEnumDeviceInterfaces(IntPtr deviceInfoSet, IntPtr deviceInfoData,
        ref Guid interfaceClassGuid, uint memberIndex, ref SP_DEVICE_INTERFACE_DATA deviceInterfaceData);

    [DllImport("setupapi.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern bool SetupDiGetDeviceInterfaceDetailW(IntPtr deviceInfoSet,
        ref SP_DEVICE_INTERFACE_DATA deviceInterfaceData, IntPtr detailData,
        uint detailDataSize, out uint requiredSize, IntPtr deviceInfoData);

    [DllImport("setupapi.dll")]
    static extern bool SetupDiDestroyDeviceInfoList(IntPtr deviceInfoSet);

    [DllImport("kernel32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern SafeFileHandle CreateFileW(string name, uint access, uint share,
        IntPtr security, uint creation, uint flags, IntPtr template);

    [DllImport("kernel32.dll", SetLastError=true)]
    static extern bool WriteFile(SafeFileHandle file, byte[] buffer, uint bytesToWrite,
        out uint bytesWritten, IntPtr overlapped);

    static IEnumerable<string> HidPaths()
    {
        Guid guid;
        HidD_GetHidGuid(out guid);
        IntPtr set = SetupDiGetClassDevsW(ref guid, IntPtr.Zero, IntPtr.Zero,
            DIGCF_PRESENT | DIGCF_DEVICEINTERFACE);
        if (set == new IntPtr(-1)) yield break;
        try {
            for (uint index = 0; ; index++) {
                SP_DEVICE_INTERFACE_DATA data = new SP_DEVICE_INTERFACE_DATA();
                data.cbSize = Marshal.SizeOf(data);
                if (!SetupDiEnumDeviceInterfaces(set, IntPtr.Zero, ref guid, index, ref data)) break;
                uint needed;
                SetupDiGetDeviceInterfaceDetailW(set, ref data, IntPtr.Zero, 0, out needed, IntPtr.Zero);
                IntPtr detail = Marshal.AllocHGlobal((int)needed);
                try {
                    Marshal.WriteInt32(detail, IntPtr.Size == 8 ? 8 : 6);
                    if (SetupDiGetDeviceInterfaceDetailW(set, ref data, detail, needed, out needed, IntPtr.Zero))
                        yield return Marshal.PtrToStringUni(IntPtr.Add(detail, 4));
                } finally { Marshal.FreeHGlobal(detail); }
            }
        } finally { SetupDiDestroyDeviceInfoList(set); }
    }

    static HIDP_CAPS GetCaps(SafeFileHandle h)
    {
        IntPtr data;
        if (!HidD_GetPreparsedData(h, out data)) throw new Win32Exception(Marshal.GetLastWin32Error());
        try {
            HIDP_CAPS caps = new HIDP_CAPS();
            caps.Reserved = new ushort[17];
            if (HidP_GetCaps(data, ref caps) < 0) throw new InvalidOperationException("Falha ao consultar descritor HID.");
            return caps;
        } finally { HidD_FreePreparsedData(data); }
    }

    public sealed class Session : IDisposable
    {
        internal SafeFileHandle Handle;
        internal int OutputLength;
        public void Dispose() {
            if (Handle != null && !Handle.IsInvalid) {
                try { PxnHidV4.WriteStrength(this, 0); } catch { }
                Handle.Dispose();
            }
        }
    }

    public static Session OpenSession()
    {
        foreach (string path in HidPaths()) {
            SafeFileHandle h = CreateFileW(path, GENERIC_READ | GENERIC_WRITE,
                FILE_SHARE_READ | FILE_SHARE_WRITE, IntPtr.Zero, OPEN_EXISTING, 0, IntPtr.Zero);
            if (h.IsInvalid) { h.Dispose(); continue; }
            HIDD_ATTRIBUTES a = new HIDD_ATTRIBUTES();
            a.Size = Marshal.SizeOf(a);
            if (!HidD_GetAttributes(h, ref a) || a.VendorID != 0x11FF || a.ProductID != 0x0837) {
                h.Dispose(); continue;
            }
            HIDP_CAPS caps;
            try { caps = GetCaps(h); } catch { h.Dispose(); continue; }
            if (caps.OutputReportByteLength < 8) { h.Dispose(); continue; }
            Session s = new Session();
            s.Handle = h;
            s.OutputLength = caps.OutputReportByteLength;
            try {
                WriteStrength(s, 0);
                return s;
            } catch { s.Dispose(); }
        }
        throw new InvalidOperationException("Nao foi possivel abrir a interface bidirecional do PXN.");
    }

    public static void WriteStrength(Session s, int percent)
    {
        percent = Math.Max(0, Math.Min(100, percent));
        byte strength = (byte)Math.Min((percent * 255) / 100, 254);
        Send(s.Handle, strength, s.OutputLength);
    }

    static void Send(SafeFileHandle h, byte strength, int reportLength)
    {
        if (reportLength < 8) throw new InvalidOperationException("Interface sem relatorio de saida compativel.");
        byte[] report = new byte[reportLength];
        // O primeiro byte e o Report ID reservado pelo driver HID do Windows.
        // Ele e removido antes do pacote chegar fisicamente ao endpoint USB.
        report[0] = 0x00;
        report[1] = 0x05;
        report[2] = 0x01;
        report[3] = strength;
        report[4] = strength;
        uint written;
        if (!WriteFile(h, report, (uint)report.Length, out written, IntPtr.Zero) || written != report.Length) {
            int code = Marshal.GetLastWin32Error();
            throw new Win32Exception(code, "Falha ao enviar o pacote ao PXN (Win32 " + code + ").");
        }
    }

}
'@

if ($DcsBridge) {
    Write-Host ''
    Write-Host 'PXN-2113 Pro DCS Bridge' -ForegroundColor Cyan
    Write-Host 'Versao 1.0 Experimental RC | autoria: Matheus Souza Pinheiro' -ForegroundColor Cyan
    Write-Host 'AVISO: ajuste a vibracao somente pelo CONFIGURAR.bat.' -ForegroundColor Yellow
    Write-Host 'Nao altere a vibracao no aplicativo PXN durante o uso.' -ForegroundColor Yellow
    Write-Host 'Aguardando telemetria local na porta UDP 34321...' -ForegroundColor Yellow
    Write-Host 'Abra uma missao no DCS. Use Ctrl+C para encerrar.'
    $master = 100
    $configPath = Join-Path $PSScriptRoot 'PXN-DCS-Config.ini'
    if (Test-Path $configPath) {
        $setting = Get-Content $configPath | Where-Object { $_ -match '^MasterIntensity\s*=\s*\d+' } | Select-Object -First 1
        if ($setting -match '=\s*(\d+)') { $master = [Math]::Max(0, [Math]::Min(100, [int]$Matches[1])) }
    }
    Write-Host "Intensidade geral: $master%" -ForegroundColor Cyan
    $udp = [System.Net.Sockets.UdpClient]::new(34321)
    $udp.Client.Blocking = $false
    $remote = [System.Net.IPEndPoint]::new([System.Net.IPAddress]::Any, 0)
    $announced = $false
    $session = $null
    $target = 0.0
    $current = 0.0
    $previousShells = $null
    $lastShownShells = $null
    $cannonUntil = [DateTime]::MinValue
    $lastCannonLog = [DateTime]::MinValue
    $previousGy = $null
    $impactStrength = 0.0
    $impactUntil = [DateTime]::MinValue
    $lastData = [DateTime]::MinValue
    $zeroTelemetrySince = $null
    $telemetryState = 'waiting'
    $ci = [Globalization.CultureInfo]::InvariantCulture
    try {
        $session = [PxnHidV4]::OpenSession()
        Write-Host 'PXN aberto em modo continuo.' -ForegroundColor Green
        while ($true) {
            $latest = $null
            while ($udp.Available -gt 0) {
                $latest = [Text.Encoding]::ASCII.GetString($udp.Receive([ref]$remote))
            }

            if ($latest -eq 'STOP') {
                $target = 0
                $lastData = [DateTime]::MinValue
            } elseif ($latest) {
                $v = $latest.Split(',')
                if ($v.Count -eq 6) {
                    if (-not $announced) {
                        Write-Host 'Pacotes do DCS recebidos; validando telemetria...' -ForegroundColor Green
                        $announced = $true
                    }
                    $gx = [double]::Parse($v[0], $ci)
                    $gy = [double]::Parse($v[1], $ci)
                    $gz = [double]::Parse($v[2], $ci)
                    $shells = [int]::Parse($v[3], $ci)
                    $accelerationAvailable = ([int]::Parse($v[4], $ci) -ne 0)
                    $payloadAvailable = ([int]::Parse($v[5], $ci) -ne 0)

                    $accelerationHasData = $accelerationAvailable -and (
                        [Math]::Abs($gx) -gt 0.001 -or [Math]::Abs($gy) -gt 0.001 -or [Math]::Abs($gz) -gt 0.001)
                    if ($accelerationHasData) {
                        $zeroTelemetrySince = $null
                        if ($telemetryState -ne 'active') {
                            Write-Host 'TELEMETRIA ATIVA.' -ForegroundColor Green
                            $telemetryState = 'active'
                        }
                    } else {
                        if ($null -eq $zeroTelemetrySince) { $zeroTelemetrySince = [DateTime]::UtcNow }
                        if (([DateTime]::UtcNow - $zeroTelemetrySince).TotalMilliseconds -ge 1500 -and $telemetryState -ne 'blocked') {
                            Write-Host 'TELEMETRIA INDISPONIVEL OU BLOQUEADA PELO SERVIDOR.' -ForegroundColor Red
                            $telemetryState = 'blocked'
                        }
                    }
                    # Escala de G positivo: silencio abaixo de 4 G; 10% em 4 G;
                    # mais 15 pontos por G adicional, limitado a 85%.
                    if ($gy -ge 4.0) { $target = [Math]::Min(85, 10 + 15*($gy - 4.0)) }
                    else { $target = 0 }

                    # Mudanca vertical muito rapida e tratada como impacto separado.
                    if ($accelerationHasData) {
                        if ($null -ne $previousGy) {
                            $shock = [Math]::Abs($gy - $previousGy)
                            if ($shock -ge 0.55) {
                                $candidate = [Math]::Min(95, 25 + 35*$shock)
                                if ($candidate -gt $impactStrength -or [DateTime]::UtcNow -gt $impactUntil) {
                                    $impactStrength = $candidate
                                }
                                $impactUntil = [DateTime]::UtcNow.AddMilliseconds(150)
                            }
                        }
                        $previousGy = $gy
                    } else {
                        $previousGy = $null
                    }
                    # A contagem de municao e a autoridade do canhao. A primeira
                    # amostra apenas cria a referencia; somente uma reducao real
                    # libera a vibracao. Aumento/rearmamento redefine a referencia.
                    if ($payloadAvailable -and $shells -ge 0) {
                        if ($null -eq $lastShownShells -or $shells -ne $lastShownShells) {
                            Write-Host "CANHAO: $shells projeteis" -ForegroundColor DarkGray
                            $lastShownShells = $shells
                        }
                        if ($null -ne $previousShells -and $shells -lt $previousShells) {
                            $spent = $previousShells - $shells
                            $cannonUntil = [DateTime]::UtcNow.AddMilliseconds(150)
                            if (([DateTime]::UtcNow - $lastCannonLog).TotalMilliseconds -ge 250) {
                                Write-Host "CANHAO: disparo confirmado (-$spent)" -ForegroundColor Magenta
                                $lastCannonLog = [DateTime]::UtcNow
                            }
                        }
                        $previousShells = $shells
                    } else {
                        $previousShells = $null
                    }
                    $lastData = [DateTime]::UtcNow
                }
            }

            $telemetryFresh = (([DateTime]::UtcNow - $lastData).TotalMilliseconds -le 300)
            if (-not $telemetryFresh) {
                $target = 0
                $previousGy = $null
                $previousShells = $null
                $lastShownShells = $null
                $cannonUntil = [DateTime]::MinValue
                $zeroTelemetrySince = $null
                $telemetryState = 'waiting'
                $impactStrength = 0
                $impactUntil = [DateTime]::MinValue
            }

            if ($telemetryFresh -and [DateTime]::UtcNow -lt $cannonUntil) {
                # Alternancia rapida para simular a cadencia do canhao.
                if (([Environment]::TickCount64 / 34) % 2 -lt 1) { $desired = 100.0 } else { $desired = 28.0 }
                $current = $desired
            } elseif ([DateTime]::UtcNow -lt $impactUntil) {
                # Impacto nao recebe suavizacao para preservar a pancada curta.
                $current = $impactStrength
            } else {
                # Filtro exponencial: sobe e desce suavemente, sem degraus bruscos.
                $current += ($target - $current) * 0.18
                if ([Math]::Abs($current) -lt 0.5 -and $target -eq 0) { $current = 0 }
            }

            $output = [int][Math]::Round($current * $master / 100.0)
            [PxnHidV4]::WriteStrength($session, $output)
            Start-Sleep -Milliseconds 8
        }
    } finally {
        $udp.Close()
        if ($session) { $session.Dispose() }
    }
    exit
}
