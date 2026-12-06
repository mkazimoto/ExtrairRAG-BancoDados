import { describe, it, expect, beforeEach, vi, afterEach } from 'vitest';

/**
 * NOTA: O módulo src/index.ts executa main() no top-level, o que dificulta
 * testes unitários tradicionais com mocks. Testamos aqui componentes
 * internos exportáveis e comportamento via integração reduzida.
 *
 * Para mockar McpServer usamos uma classe real (não factory arrow) porque
 * new McpServer() requer um constructor válido.
 */

vi.mock('@modelcontextprotocol/sdk/server/mcp.js', () => {
  function MockMcpServer(this: Record<string, ReturnType<typeof vi.fn>>) {
    this.registerResource = vi.fn();
    this.connect = vi.fn().mockResolvedValue(undefined);
  }
  return { McpServer: MockMcpServer };
});

vi.mock('@modelcontextprotocol/sdk/server/stdio.js', () => {
  function MockTransport() {}
  return { StdioServerTransport: MockTransport };
});

vi.mock('@modelcontextprotocol/sdk/server/streamableHttp.js', () => ({
  StreamableHTTPServerTransport: vi.fn((opts) => {
    const sessionId = opts?.sessionIdGenerator?.() ?? 'mock-session';
    opts?.onsessioninitialized?.(sessionId);
    return {
      sessionId,
      handleRequest: vi.fn().mockResolvedValue(undefined),
      onclose: null,
    };
  }),
}));

vi.mock('../src/services/docs-reader.js', () => ({
  getDbIndexMarkdown: vi.fn(() => '# Índice'),
}));

vi.mock('../src/tools/doc-tools.js', () => ({
  registerDocTools: vi.fn(),
}));

vi.mock('../src/tools/sql-validator.js', () => ({
  registerSqlValidator: vi.fn(),
}));

vi.mock('express', async () => {
  const mockApp = {
    use: vi.fn().mockReturnThis(),
    get: vi.fn().mockReturnThis(),
    post: vi.fn().mockReturnThis(),
    all: vi.fn().mockReturnThis(),
    listen: vi.fn((_port, ...args) => {
      const callback = args.find(arg => typeof arg === 'function');
      if (typeof callback === 'function') callback();
      return { close: vi.fn() };
    }),
  };
  const expressFn = vi.fn(() => mockApp) as ReturnType<typeof vi.fn> & { json: ReturnType<typeof vi.fn>; static: ReturnType<typeof vi.fn> };
  expressFn.json = vi.fn(() => vi.fn());
  expressFn.static = vi.fn(() => vi.fn());
  const actual = await vi.importActual('express');
  return { ...(actual as object), default: expressFn };
});

describe('index', () => {
  afterEach(() => {
    vi.restoreAllMocks();
    delete process.env.MCP_TRANSPORT;
    delete process.env.MCP_API_KEY;
    delete process.env.MCP_HOST;
    delete process.env.PORT;
    delete process.env.SSL_CERT_PATH;
    delete process.env.SSL_KEY_PATH;
    delete process.env.SSL_PFX_PATH;
    delete process.env.SSL_PFX_PASSPHRASE;
  });

  describe('createMcpServer (via stdio)', () => {
    beforeEach(() => {
      vi.resetModules();
      process.env.MCP_TRANSPORT = 'stdio';
      delete process.env.MCP_API_KEY;
      delete process.env.PORT;
    });

    it('deve registrar registerDocTools e registerSqlValidator', async () => {
      process.env.MCP_TRANSPORT = 'stdio';
      await import('../src/index.js');

      const { registerDocTools } = await import('../src/tools/doc-tools.js');
      const { registerSqlValidator } = await import('../src/tools/sql-validator.js');

      expect(registerDocTools).toHaveBeenCalled();
      expect(registerSqlValidator).toHaveBeenCalled();
    });
  });

  describe('isLoopbackAddress', () => {
    beforeEach(() => {
      vi.resetModules();
      process.env.MCP_TRANSPORT = 'stdio';
    });

    it('reconhece endereços locais IPv4, IPv6 e IPv4 mapeado em IPv6', async () => {
      const { isLoopbackAddress } = await import('../src/index.js');

      expect(isLoopbackAddress('127.0.0.1')).toBe(true);
      expect(isLoopbackAddress('127.0.0.2')).toBe(true);
      expect(isLoopbackAddress('::1')).toBe(true);
      expect(isLoopbackAddress('::ffff:127.0.0.1')).toBe(true);
      expect(isLoopbackAddress('192.168.1.10')).toBe(false);
      expect(isLoopbackAddress(undefined)).toBe(false);
    });
  });

  describe('modo HTTP', () => {
    beforeEach(() => {
      vi.resetModules();
      process.env.MCP_TRANSPORT = 'http';
      process.env.PORT = '0';
      delete process.env.MCP_API_KEY;
    });

    it('deve iniciar servidor HTTP sem erros', async () => {
      await expect(import('../src/index.js')).resolves.toBeDefined();
    });

    it('deve recusar conexões de rede sem configurar HTTPS', async () => {
      process.env.MCP_HOST = '0.0.0.0';
      const exitSpy = vi.spyOn(process, 'exit').mockReturnValue(undefined as never);
      const stderrSpy = vi.spyOn(process.stderr, 'write').mockReturnValue(true);

      await import('../src/index.js');

      expect(stderrSpy).toHaveBeenCalledWith(expect.stringContaining('HTTPS é obrigatório'));
      expect(exitSpy).toHaveBeenCalledWith(1);
    });

    it('deve recusar conexões de rede sem token de autenticação', async () => {
      process.env.MCP_HOST = '0.0.0.0';
      process.env.SSL_PFX_PATH = 'unused.pfx';
      const exitSpy = vi.spyOn(process, 'exit').mockReturnValue(undefined as never);
      const stderrSpy = vi.spyOn(process.stderr, 'write').mockReturnValue(true);

      await import('../src/index.js');

      expect(stderrSpy).toHaveBeenCalledWith(expect.stringContaining('MCP_API_KEY é obrigatório'));
      expect(exitSpy).toHaveBeenCalledWith(1);
    });
  });

  describe('carregamento sem MCP_API_KEY', () => {
    beforeEach(() => {
      vi.resetModules();
      process.env.MCP_TRANSPORT = 'stdio';
      delete process.env.MCP_API_KEY;
    });

    it('deve carregar sem erros', async () => {
      await expect(import('../src/index.js')).resolves.toBeDefined();
    });
  });
});
