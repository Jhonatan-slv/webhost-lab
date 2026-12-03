# WebHost Lab — Comandos utilizados

Responsável: Jhonatan Silva de Camargo · Servidor: WEB-SRV01
Execute os blocos em **PowerShell como Administrador**, indicando em cada seção onde rodar (HOST = Windows 10/11, VM = Windows Server).
Substitua `<SENHA_FORTE>` por uma senha própria. Não publique senhas no relatório.

## Planejamento (valores adotados)

| Item | Valor |
|---|---|
| Hipervisor | Hyper-V |
| Sistema convidado | Windows Server 2022 (Evaluation) |
| vCPU / RAM | 2 / 4 GB |
| Disco | VHDX dinâmico de 60 GB |
| Nome | WEB-SRV01 |
| Rede | Switch virtual **Interno** (`vSwitch-WebHost`) + NAT |
| Rede / IP da VM | 192.168.100.0/24 / 192.168.100.10 |
| IP do host no switch (gateway) | 192.168.100.1 |
| Portas | 80/TCP (HTTP), 3306/TCP (MySQL, só local), 3389/TCP (RDP, só rede do lab) |

---

## Etapa 2 — Criação da VM (HOST)

```powershell
# Verificar suporte e habilitar o Hyper-V
systeminfo | findstr /i "Hyper-V"
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V -All
# (reiniciar o computador)

# Pastas e switch virtual interno + NAT (sem exposição direta à internet)
New-Item -ItemType Directory -Path C:\HyperV\WEB-SRV01 -Force
New-VMSwitch -Name "vSwitch-WebHost" -SwitchType Internal
$idx = (Get-NetAdapter -Name "vEthernet (vSwitch-WebHost)").ifIndex
New-NetIPAddress -IPAddress 192.168.100.1 -PrefixLength 24 -InterfaceIndex $idx
New-NetNat -Name "NAT-WebHost" -InternalIPInterfaceAddressPrefix 192.168.100.0/24

# Criar a VM (Geração 2)
New-VM -Name "WEB-SRV01" -Generation 2 -MemoryStartupBytes 4GB `
  -NewVHDPath "C:\HyperV\WEB-SRV01\WEB-SRV01.vhdx" -NewVHDSizeBytes 60GB `
  -SwitchName "vSwitch-WebHost" -Path "C:\HyperV"
Set-VMProcessor -VMName "WEB-SRV01" -Count 2
Set-VMMemory -VMName "WEB-SRV01" -DynamicMemoryEnabled $false
Add-VMDvdDrive -VMName "WEB-SRV01" -Path "C:\ISO\WindowsServer2022.iso"
$dvd = Get-VMDvdDrive -VMName "WEB-SRV01"
Set-VMFirmware -VMName "WEB-SRV01" -FirstBootDevice $dvd
Start-VM -Name "WEB-SRV01"
vmconnect.exe localhost "WEB-SRV01"

# Registro da configuração (evidência)
Get-VM "WEB-SRV01" | Format-List Name,State,ProcessorCount,MemoryStartup,Generation
Get-VMHardDiskDrive "WEB-SRV01" | Get-VHD | Format-List Path,VhdType,Size,FileSize
```

Instale o Windows Server 2022 **Standard (Desktop Experience)** pelo assistente.

## Etapa 2/3 — Nome, rede e atualizações (VM)

```powershell
Rename-Computer -NewName "WEB-SRV01" -Restart

# IP estático (após reiniciar)
New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.100.10 `
  -PrefixLength 24 -DefaultGateway 192.168.100.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 8.8.8.8,1.1.1.1

# Perfil de rede
Get-NetConnectionProfile
Set-NetConnectionProfile -InterfaceAlias "Ethernet" -NetworkCategory Private

# Atualizações (Configurações > Windows Update) ou:
Install-Module PSWindowsUpdate -Force
Get-WindowsUpdate -AcceptAll -Install -AutoReboot
```

### Testes de conectividade
```powershell
# Na VM
ipconfig /all
ping 192.168.100.1
Test-NetConnection 192.168.100.1
Test-NetConnection google.com -Port 443   # via NAT, apenas saída
# No HOST
ping 192.168.100.10
Test-NetConnection 192.168.100.10 -Port 80
```

## Etapa 4 — IIS e publicação do site (VM)

```powershell
Install-WindowsFeature -Name Web-Server -IncludeManagementTools
Get-Service W3SVC
Get-WindowsFeature Web-Server

# Diretório exclusivo, separado do C:\inetpub\wwwroot (página padrão)
New-Item -ItemType Directory -Path C:\Sites\WebHostLab\css -Force
# Copiar index.html para C:\Sites\WebHostLab\ e style.css para C:\Sites\WebHostLab\css\

# Permissões NTFS (princípio do menor privilégio)
icacls C:\Sites\WebHostLab /inheritance:r
icacls C:\Sites\WebHostLab /grant "Administrators:(OI)(CI)F" "SYSTEM:(OI)(CI)F" "IIS_IUSRS:(OI)(CI)RX" "IUSR:(OI)(CI)RX"
icacls C:\Sites\WebHostLab

# Novo site com binding por IP (porta 80) e por nome (host header webhostlab.local)
Import-Module WebAdministration
Stop-Website -Name "Default Web Site"
New-Website -Name "WebHostLab" -PhysicalPath "C:\Sites\WebHostLab" `
  -Port 80 -IPAddress 192.168.100.10 -ApplicationPool "DefaultAppPool"
New-WebBinding -Name "WebHostLab" -Protocol http -Port 80 -HostHeader "webhostlab.local"
Get-Website
Get-WebBinding -Name "WebHostLab"

# Logs do IIS
(Get-WebConfigurationProperty -Filter "system.applicationHost/sites/siteDefaults/logFile" -Name directory).Value
# Padrão: %SystemDrive%\inetpub\logs\LogFiles\W3SVC<ID_do_site>
Get-ChildItem C:\inetpub\logs\LogFiles -Recurse | Select-Object -First 5
```

Para testar o binding por nome, no HOST (PowerShell admin):
```powershell
Add-Content C:\Windows\System32\drivers\etc\hosts "192.168.100.10  webhostlab.local"
```
Abra `http://192.168.100.10` e `http://webhostlab.local` no navegador do host.

## Etapa 5 — MySQL (VM)

Baixe o **MySQL Installer** (community) em dev.mysql.com. Escolha *Server only*, MySQL Server 8.0, porta 3306, **Legacy/Strong password**, defina senha do `root` e marque "Start the MySQL Server at System Startup" (serviço `MySQL80`).

```powershell
Get-Service MySQL80
# Criar conta administrativa protegida (usar o mysql.exe do instalador)
cd "C:\Program Files\MySQL\MySQL Server 8.0\bin"
.\mysql.exe -u root -p
```

Dentro do cliente MySQL:
```sql
CREATE USER 'webhost_admin'@'localhost' IDENTIFIED BY '<SENHA_FORTE>';
GRANT ALL PRIVILEGES ON webhost_lab.* TO 'webhost_admin'@'localhost';
FLUSH PRIVILEGES;
SOURCE C:/Sites/scripts/webhost_lab.sql;
SHOW DATABASES;
USE webhost_lab;
SHOW TABLES;
SELECT * FROM servicos;
```
Ou, por linha de comando:
```powershell
.\mysql.exe -u webhost_admin -p < C:\Sites\scripts\webhost_lab.sql
.\mysql.exe -u webhost_admin -p -e "SELECT * FROM webhost_lab.servicos;"
```

Restrição de acesso: no `my.ini` (`C:\ProgramData\MySQL\MySQL Server 8.0\my.ini`) mantenha `bind-address=127.0.0.1` e reinicie com `Restart-Service MySQL80`. Verifique:
```powershell
netstat -ano | findstr 3306
Test-NetConnection 127.0.0.1 -Port 3306
```

## Etapa 6 — Segurança e administração (VM)

```powershell
# Política de senha / conta admin
net user Administrator /active:yes   # alterar senha forte pelo painel
Get-LocalUser

# Firewall: apenas portas necessárias
New-NetFirewallRule -DisplayName "WebHostLab HTTP 80" -Direction Inbound -Protocol TCP -LocalPort 80 -Action Allow -Profile Private
New-NetFirewallRule -DisplayName "WebHostLab RDP lab" -Direction Inbound -Protocol TCP -LocalPort 3389 -RemoteAddress 192.168.100.0/24 -Action Allow -Profile Private
New-NetFirewallRule -DisplayName "Bloquear MySQL externo" -Direction Inbound -Protocol TCP -LocalPort 3306 -Action Block
Get-NetFirewallRule -DisplayName "WebHostLab*" | Format-Table DisplayName,Enabled,Direction,Action

# Logs e Visualizador de Eventos
Get-EventLog -LogName System -Newest 10
Get-WinEvent -LogName "Microsoft-IIS-Configuration/Operational" -MaxEvents 10
eventvwr.msc
```

### Backups
```powershell
New-Item -ItemType Directory -Path C:\Backup\site, C:\Backup\banco -Force
robocopy C:\Sites\WebHostLab C:\Backup\site /MIR /LOG:C:\Backup\site_backup.log

$data = Get-Date -Format "yyyyMMdd_HHmm"
& "C:\Program Files\MySQL\MySQL Server 8.0\bin\mysqldump.exe" -u webhost_admin -p webhost_lab > "C:\Backup\banco\webhost_lab_$data.sql"
Get-ChildItem C:\Backup -Recurse | Select-Object FullName,Length,LastWriteTime
```

Teste da cópia: renomeie a pasta do site, restaure com `robocopy C:\Backup\site C:\Sites\WebHostLab /MIR` e reabra a página; para o banco, `DROP DATABASE webhost_lab;` seguido de restauração com `mysql -u webhost_admin -p < arquivo.sql` e nova consulta.

## Etapa 7 — Testes

```powershell
Test-NetConnection 192.168.100.10                 # conectividade
Test-NetConnection 192.168.100.10 -Port 80        # porta HTTP
Get-Service W3SVC, MySQL80                        # serviços
Invoke-WebRequest http://192.168.100.10 -UseBasicParsing | Select StatusCode,StatusDescription
Invoke-WebRequest http://webhostlab.local -UseBasicParsing | Select StatusCode
```
