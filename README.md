# TOTVS RM MCP Server

MCP (Model Context Protocol) Server para o banco de dados **ERP TOTVS RM**.  
Permite que modelos de linguagem consultem o esquema do banco e pesquisem tabelas do ERP.

## Ferramentas disponíveis

| Ferramenta | Descrição |
|---|---|
| `totvs_search_tables` | Busca tabelas por nome ou descrição |
| `totvs_get_table_schema` | Retorna colunas, PKs e FKs de uma tabela |
| `totvs_get_table_rules` | Retorna os possíveis valores dos campos de uma tabela |
| `totvs_list_modules` | Lista todos os módulos e prefixos do ERP |
| `totvs_validate_sql` | Valida a sintaxe T-SQL sem executar a consulta |

## Transportes suportados

O servidor pode operar em **dois modos de transporte**:

| Modo | Variável | Descrição |
|---|---|---|
| **HTTP** (StreamableHTTP) | `MCP_TRANSPORT=http` (padrão) | Comunicação via requisições HTTP — suporta múltiplas sessões concorrentes |
| **stdio** | `MCP_TRANSPORT=stdio` | Comunicação via stdin/stdout — ideal para integração direta com clientes MCP |

## Pré-requisitos

- Node.js 18+
- Acesso ao SQL Server do TOTVS RM

## Configuração

Configure as variáveis de ambiente antes de executar. 
Você pode usar um arquivo `.env` ou definir diretamente na configuração do cliente MCP:

| Variável | Padrão | Descrição |
|---|---|---|
| `MCP_TRANSPORT` | `http` | Modo de transporte: `http` (StreamableHTTP) ou `stdio` |
| `MCP_HOST` | `127.0.0.1` | Interface de escuta do servidor HTTP; use `0.0.0.0` para aceitar conexões da LAN |
| `MCP_API_KEY` | *(vazio)* | Token Bearer; obrigatório ao aceitar conexões fora do localhost |
| `PORT` | `3000` | Porta do servidor HTTP/HTTPS |
| `DB_SERVER` | `localhost` | Endereço do SQL Server |
| `DB_PORT` | `1433` | Porta do SQL Server |
| `DB_DATABASE` | *(obrigatório)* | Nome do banco de dados RM |
| `DB_USER` | *(vazio = Windows Auth)* | Usuário SQL |
| `DB_PASSWORD` | *(vazio)* | Senha SQL |
| `DB_TRUST_CERT` | `true` | Confiar no certificado SSL |
| `DB_REQUEST_TIMEOUT` | `30000` | Timeout de requisição em ms |
| `SSL_CERT_PATH` | *(vazio)* | Caminho do certificado PEM; deve ser usado junto com `SSL_KEY_PATH` |
| `SSL_KEY_PATH` | *(vazio)* | Caminho da chave privada PEM; deve ser usado junto com `SSL_CERT_PATH` |
| `SSL_PFX_PATH` | *(vazio)* | Caminho de certificado e chave em arquivo PFX/P12 (prático no Windows); alternativo às variáveis PEM |
| `SSL_PFX_PASSPHRASE` | *(vazio)* | Senha do arquivo PFX, se houver |

## Extrair Documentação do Banco de Dados

- Documentação extraída em `docs/db/tables/` (via `npm run extract` na raiz do projeto)

### Crie um arquivo .env na raiz com a configuração
```bash
MCP_TRANSPORT = "stdio"
DB_SERVER = "localhost"
DB_DATABASE = "EXEMPLO1212606"
DB_USER = "USUARIO"
DB_PASSWORD = "SENHA"
```

### Execute o script para conectar com o banco de dados e gerar a documentação de arquivos .md
```bash
npm run extract
```

## Instalação do MCP

```bash
npm install
npm run build
```

## Iniciar o servidor MCP

### Modo HTTP (padrão)
```bash
# Via variável de ambiente
MCP_TRANSPORT=http npm run start

# Ou apenas (http é o padrão)
npm run start
```

Por padrão, o listener HTTP fica restrito ao próprio computador (`127.0.0.1`). Para publicar na LAN, configure `MCP_HOST=0.0.0.0`, `MCP_API_KEY` e TLS; o servidor recusa inicializar sem HTTPS e token quando o host não é loopback.

### HTTPS na LAN (Windows)

Instale o OpenSSL (1.1.1 ou posterior) e confirme que `openssl.exe` está no `PATH` (o script também procura em locais padrão do OpenSSL e do Git for Windows). Gere um certificado de servidor autoassinado para o nome DNS ou IP pelo qual os clientes acessarão o MCP. Execute no PowerShell a partir da raiz do projeto:

```powershell
.\scripts\New-McpTlsCertificate.ps1 -DnsName "mcp-servidor"
# ou, para acessar pelo IP:
.\scripts\New-McpTlsCertificate.ps1 -IpAddress "192.168.1.50"
# ou para aceitar ambos:
.\scripts\New-McpTlsCertificate.ps1 -DnsName "mcp-servidor" -IpAddress "192.168.1.50"
```

Sem argumentos, o script usa o hostname do computador. Ele usa OpenSSL para gerar `certs\mcp-server.pfx` (chave privada) e `certs\mcp-server.cer` (certificado público), pedindo uma senha para o PFX se `SSL_PFX_PASSPHRASE` não estiver definida no ambiente. A configuração existente de `SSL_PFX_PATH` e `SSL_PFX_PASSPHRASE` continua válida. O `.pfx` fica ignorado pelo Git. Confie no `.cer` no Windows de cada computador cliente antes de conectar (abra `certmgr.msc` e importe em **Autoridades de Certificação Raiz Confiáveis > Certificados**). Nunca distribua o arquivo PFX.

Para parar o servidor atual e iniciar o HTTPS em primeiro plano, execute na raiz do projeto:

```bat
Executar.bat
```

Na página local de teste (`/`), o botão **Executar Run.bat** inicia o script de atualização neste computador. Por segurança, a ação exige a chave MCP configurada e só aceita chamadas locais da própria página; confirme antes de prosseguir, pois o script atualiza o projeto e reinicia serviços.

Na primeira execução, se não houver certificado, o script gera um para o hostname deste computador e o confia no usuário Windows atual. Nas próximas execuções, reutiliza o par existente, preservando a confiança dos clientes. Para acessar por IP, gere antes o certificado com `-IpAddress` (e, se necessário, `-DnsName`); use um endereço estável e acessível pelos clientes. Executar novamente `New-McpTlsCertificate.ps1` substitui o par: os clientes precisarão confiar no novo `.cer`.

O script só encerra um processo Node que corresponda ao servidor MCP deste projeto; se a porta estiver ocupada por outro programa, ele interrompe o fluxo sem encerrá-lo. Mantenha a janela aberta enquanto o servidor estiver em execução e use `Ctrl+C` para pará-lo. Outros computadores clientes precisam confiar no arquivo `.cer`.

No `.env` do computador servidor, configure:

```dotenv
MCP_TRANSPORT=http
MCP_HOST=0.0.0.0
PORT=3000
MCP_API_KEY=COLOQUE_UM_TOKEN_ALEATORIO_FORTE
SSL_PFX_PATH=C:\caminho\do\projeto\certs\mcp-server.pfx
SSL_PFX_PASSPHRASE=SENHA_USADA_NO_PFX
```

Use o hostname ou IP que consta no certificado ao ser solicitado pelo VS Code. O token digitado no VS Code deve ser igual a `MCP_API_KEY`. Libere a porta TCP 3000 somente no perfil de rede privada do Firewall do Windows e restrinja o acesso às redes/dispositivos necessários. Para certificado corporativo, prefira um certificado emitido pela CA da organização e confiável pelos clientes.

### Modo stdio
```bash
# Defina MCP_TRANSPORT=stdio no .env ou diretamente
MCP_TRANSPORT=stdio npm run start
```

> **Nota:** No modo stdio, as mensagens de log são escritas em **stderr** para não interferir no protocolo MCP (que usa stdout).

## Configuração no VS Code (GitHub Copilot)

### Via HTTP / HTTPS (StreamableHTTP)

Adicione ao seu arquivo `.vscode/mcp.json` ou `settings.json`:

```json
{
  "mcp": {
    "servers": {
      "totvs-rm-database-mcp-server": {
        "type": "http",
        "url": "http://localhost:3000/mcp",
        "headers": {
          "Authorization": "Bearer xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
        }
      }
    }
  }
}
```

> Para HTTPS com certificado PEM use `SSL_CERT_PATH` e `SSL_KEY_PATH`; no Windows, também é possível configurar um PFX com `SSL_PFX_PATH` e `SSL_PFX_PASSPHRASE`. O exemplo deste repositório solicita o hostname/IP e o token ao iniciar a conexão.

### Via stdio

```json
{
  "mcp": {
    "servers": {
      "totvs-rm-database-mcp-server": {
        "type": "stdio",
        "command": "node",
        "args": ["dist/index.js"],
        "env": {
          "MCP_TRANSPORT": "stdio",
          "MCP_API_KEY": "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"
        }
      }
    }
  }
}
```

## Segurança

- Todas as ferramentas funcionam **sem conexão com o banco**, lendo apenas os arquivos `.md` locais.
- O listener usa loopback por padrão. A publicação em rede exige HTTPS e `MCP_API_KEY`.

## Estrutura do Projeto

```
ExtrairRAG-BancoDados
├── src/
│   ├── index.ts              # Entry point — inicializa o servidor MCP (stdio)
│   ├── types.ts              # Interfaces e constantes (módulos ERP, ResponseFormat)
│   ├── services/
│   │   └── docs-reader.ts    # Leitor de documentação .md das tabelas
│   └── tools/
│       └── doc-tools.ts      # Ferramentas de schema e documentação
├── dist/                     # Arquivos compilados (gerados pelo build)
├── package.json
└── tsconfig.json
```
