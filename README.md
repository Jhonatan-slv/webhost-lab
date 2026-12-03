# 🖥️ WebHost Lab — Servidor web com Windows Server, IIS e MySQL

Laboratório de **implantação segura de um servidor web** em máquina virtual: Windows Server 2022 no Hyper-V, site publicado no **IIS** e banco de dados **MySQL**, com firewall, permissões NTFS, logs e rotina de backup.

Projeto final da disciplina **Server and Data Center Administration** do curso de Engenharia da Computação da **UniFECAF – Taboão da Serra** (2026). Cliente simulado: *WebCore Solutions*.

> ✅ **Status: concluído.** Ambiente montado e testado em 03/12/2026: site acessível pelo IP e pelo nome, banco consultado, firewall aplicado e backups do site e do banco validados por restauração.

![Windows Server](https://img.shields.io/badge/Windows%20Server%202022-0078D6?style=flat-square&logo=windows&logoColor=white)
![Hyper-V](https://img.shields.io/badge/Hyper--V-5E5E5E?style=flat-square)
![IIS](https://img.shields.io/badge/IIS-0078D4?style=flat-square)
![MySQL](https://img.shields.io/badge/MySQL%208-4479A1?style=flat-square&logo=mysql&logoColor=white)
![PowerShell](https://img.shields.io/badge/PowerShell-5391FE?style=flat-square&logo=powershell&logoColor=white)

---

## 🎯 Cenário

Um cliente hospedava sites institucionais em computadores pessoais, sem controle de acesso, monitoramento, backup ou disponibilidade. O laboratório simula o ambiente ideal: um servidor dedicado, isolado e documentado.

## 🏗️ Arquitetura

```mermaid
flowchart LR
    subgraph HOST["Host Windows 10/11 · Hyper-V"]
        NAT["NAT-WebHost<br/>gateway 192.168.100.1"]
        subgraph SW["vSwitch-WebHost (Interno) · 192.168.100.0/24"]
            VM["WEB-SRV01<br/>Windows Server 2022<br/>192.168.100.10"]
        end
    end
    VM -->|IIS · porta 80| SITE["Site WebHostLab<br/>C:\Sites\WebHostLab"]
    VM -->|MySQL · 3306 só local| DB[("webhost_lab")]
    NAT -->|somente saída| NET((Internet<br/>atualizações))
    BROWSER["Navegador do host"] -->|http://192.168.100.10<br/>http://webhostlab.local| VM
```

## ⚙️ Especificações da VM

| Recurso | Configuração |
| --- | --- |
| Hipervisor | Hyper-V (Geração 2, UEFI) |
| Sistema | Windows Server 2022 Standard (Desktop Experience) |
| vCPU / RAM | 2 vCPU / 4 GB fixos |
| Disco | VHDX dinâmico de 60 GB |
| Nome | WEB-SRV01 |
| Rede | Switch virtual **Interno** + NAT (sem exposição à internet) |
| IP | 192.168.100.10/24 estático · gateway 192.168.100.1 |

## 🌐 Portas e serviços

| Serviço | Porta | Política |
| --- | --- | --- |
| IIS (site WebHostLab) | 80/TCP | Liberada no firewall (perfil Privado) |
| MySQL (MySQL80) | 3306/TCP | Escuta só em 127.0.0.1 + regra de bloqueio externo |
| Área de trabalho remota | 3389/TCP | Liberada só para a rede do laboratório |

## 🔒 Segurança aplicada

- Windows Update até não haver pendências
- Senhas fortes e conta própria no MySQL (`webhost_admin`) em vez do uso rotineiro do `root`
- Firewall liberando apenas as portas necessárias
- Permissões NTFS com menor privilégio: `IIS_IUSRS` e `IUSR` só com leitura e execução
- Site publicado fora de `C:\inetpub\wwwroot`, com o *Default Web Site* parado
- MySQL com `bind-address=127.0.0.1`
- Backups do site (`robocopy`) e do banco (`mysqldump`), validados por restauração

## 📁 Estrutura do repositório

| Caminho | Conteúdo |
| --- | --- |
| [`site/`](site/) | Site publicado no IIS (`index.html` e `css/style.css`) |
| [`sql/webhost_lab.sql`](sql/webhost_lab.sql) | Criação do banco `webhost_lab` e da tabela `servicos` |
| [`docs/comandos_utilizados.md`](docs/comandos_utilizados.md) | Todos os comandos PowerShell e SQL, etapa por etapa |

## 🛠️ Dificuldades e soluções

| Dificuldade | Solução |
| --- | --- |
| Pouco espaço livre no disco do host (14 GB) | Lixeira, Limpeza de Disco e desativação da hibernação (powercfg -h off): 44,9 GB livres |
| Virtualização desligada na BIOS | Intel Virtualization Technology habilitada na BIOS |
| ISO não encontrada pelo Hyper-V | O Windows escondia a extensão e o arquivo virou .iso.iso; corrigido com Rename-Item |
| VM tentou dar boot pela rede (PXE) | Reiniciar e apertar uma tecla em "Press any key to boot from CD or DVD" |
| MySQL Installer pediu o Visual C++ 2019 | Requisito instalado pelo próprio instalador |
| Atualizações do .NET falharam (0x800f0845) | Retry no Windows Update + reinicialização: todas instaladas |
| Ping do host bloqueado pelo firewall padrão | Regra ICMPv4 liberada só para 192.168.100.0/24 |

---

👤 **Jhonatan Silva de Camargo** · [Portfólio](https://jhonatan-slv.github.io/portfolio) · [LinkedIn](https://www.linkedin.com/in/jhonatan-silva-de-camargo-691218367)
