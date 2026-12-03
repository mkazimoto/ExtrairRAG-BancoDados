# Investigação: erro `SSL_PFX_PATH` ao executar `Executar.bat`

## Resposta resumida

O erro é emitido por `C:\GIT\ExtrairRAG-BancoDados\Executar.bat` quando não encontra um valor não vazio para `SSL_PFX_PATH` no `.env` da raiz. A verificação local, feita sem exibir valores do arquivo, encontrou que não há uma linha reconhecida `SSL_PFX_PATH=` no `.env` atual. O erro relatado decorre, portanto, de configuração ausente ou não reconhecida, não de defeito demonstrado no script.

O caminho que `Executar.bat` exige é o arquivo `certs\mcp-server.pfx` dentro da raiz do projeto. O próprio fluxo gera esse PFX depois das validações iniciais. O script também exige `SSL_PFX_PASSPHRASE` não vazia.

## Evidências

- **`Executar.bat`, linhas 4–5, 13–19:** muda o diretório de trabalho para a pasta do próprio `.bat`, exige que `.env` exista e lê `PORT`, `SSL_PFX_PATH` e `SSL_PFX_PASSPHRASE` de linhas que começam exatamente com os respectivos nomes e `=`. Espaços antes do nome, variável comentada ou nome com grafia diferente não são reconhecidos por esse leitor.
- **`Executar.bat`, linhas 25–27:** a mensagem observada é emitida se `SSL_PFX_PATH` continuar indefinida após a leitura. A ausência da linha exata foi verificada no `.env` local com busca redirecionada para `nul`; nenhum conteúdo ou segredo do arquivo foi exibido.
- **`Executar.bat`, linhas 29–30 e 41–45:** uma variável vazia provoca a verificação seguinte de senha; um caminho diferente do esperado provoca outra mensagem, que diz que o caminho deve ser o arquivo esperado. A comparação normaliza ambos para caminhos absolutos.
- **`Executar.bat`, linhas 48–59:** após validar a configuração e o build, o fluxo chama `scripts\New-McpTlsCertificate.ps1` com o hostname da máquina e `-TrustCertificate`, depois inicia `npm run start:https`.
- **`scripts\New-McpTlsCertificate.ps1`, linhas 34–50:** cria `certs\mcp-server.pfx` relativo à localização do script e protege o PFX com `SSL_PFX_PASSPHRASE` quando fornecida. A linha 45–46 mostra que o valor é passado à criação do PFX, por isso ele deve ser uma senha escolhida pelo operador, não uma senha publicada.
- **`README.md`, linhas 98–119:** documenta o fluxo HTTPS no Windows, o nome do arquivo PFX gerado (`certs\mcp-server.pfx`) e os nomes das duas variáveis que devem ser configuradas no `.env` do servidor.
- **`src/index.ts`, linhas 154–179:** o servidor lê `SSL_PFX_PATH` e usa o PFX e `SSL_PFX_PASSPHRASE` para criar o servidor HTTPS. Essa é a configuração consumida pelo servidor, enquanto a mensagem relatada especificamente vem da pré-validação de `Executar.bat`.

## Conclusões e recomendações

1. Abra `C:\GIT\ExtrairRAG-BancoDados\.env` localmente, sem compartilhar o arquivo, e inclua uma linha `SSL_PFX_PATH=` iniciada na primeira coluna. Para este checkout, o caminho que o `.bat` compara é `C:\GIT\ExtrairRAG-BancoDados\certs\mcp-server.pfx`. Esse é o destino esperado pelo script, não uma afirmação de que o arquivo já exista.
2. Inclua também `SSL_PFX_PASSPHRASE=` com uma senha escolhida localmente. Não envie essa senha em mensagens, logs ou relatórios. Use texto simples após `=` sem envolver as linhas em comentário. O `.bat` lê essas variáveis com `findstr` e espera que os valores não estejam vazios.
3. Salve `.env` e execute `Executar.bat` novamente. Após as validações, o próprio fluxo cria/substitui o PFX nesse caminho, confia no certificado para o usuário Windows atual e inicia o servidor. Mantenha a janela do processo aberta conforme o README.
4. Se o erro persistir, confira que o nome está escrito exatamente `SSL_PFX_PATH`, que a linha não está comentada e que não há espaços antes do nome; depois confirme que o valor corresponde ao caminho absoluto derivado acima. Se a mensagem mudar para a validação do caminho, isso significa que a variável foi lida, mas não corresponde ao destino exigido.

Nenhum arquivo de código foi alterado, nenhum servidor foi iniciado ou reiniciado e nenhum segredo foi incluído neste relatório.
