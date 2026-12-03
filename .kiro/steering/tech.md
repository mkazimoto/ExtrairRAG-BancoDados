# Technology Stack

## Core Technologies
- **Runtime**: Node.js 18+ (ES2022 target)
- **Language**: TypeScript with strict mode enabled
- **Protocol**: Model Context Protocol (MCP) SDK 1.12.0
- **Database Driver**: mssql for SQL Server connections
- **HTTP Framework**: Express 5.x for HTTP transport mode
- **Validation**: Zod for runtime type validation
- **SQL Parsing**: node-sql-parser for SQL validation

## Build & Development
- **Compiler**: TypeScript 5.8+ with Node16 module resolution
- **Output Directory**: `C:/MCP/totvs-rm-database-mcp-server/` (configured in tsconfig.json)
- **Test Framework**: Vitest with coverage-v8
- **Module System**: ES modules (package.json "type": "module")

## Configuration Files
- **Environment**: `.env` file for database credentials and settings
- **TypeScript**: `tsconfig.json` with specific compiler options
- **Testing**: `tsconfig.test.json` and `vitest.config.ts`

## Common Commands

### Development
```bash
# Install dependencies
npm install

# Build the project
npm run build

# Development watch mode
npm run dev

# Start the server (HTTP mode - default)
npm run start

# Start in stdio mode
MCP_TRANSPORT=stdio npm run start

# Start in HTTP mode explicitly
npm run start:http
```

### Database Operations
```bash
# Extract database documentation to Markdown files
npm run extract

# Note: Requires .env file with database credentials
```

### Testing
```bash
# Run all tests
npm test

# Run tests in watch mode
npm run test:watch
```

## Project Structure Notes
- **Source Directory**: `src/` contains all TypeScript source files
- **Compiled Output**: `dist/` contains compiled JavaScript files
- **Documentation**: `docs/db/tables/` contains extracted table documentation
- **Skills Directory**: `src/skills/` contains specialized database operation skills
- **Resources**: `resources/` directory copied during build to output location

## Environment Variables
The server requires database connection settings via environment variables:
- `DB_SERVER`, `DB_DATABASE`, `DB_USER`, `DB_PASSWORD` for database connections
- `MCP_TRANSPORT` to set transport mode (`http` or `stdio`)
- `MCP_API_KEY` for authentication in HTTP mode
- `TOTVS_INDEX_FILE`, `TOTVS_DOCS_DIR`, `CACHE_FILE` for documentation paths

## Platform Notes
- **Windows Focused**: Build script uses `robocopy` and Windows-style paths
- **SQL Server**: Specifically designed for TOTVS RM SQL Server databases
- **Mixed Output**: Compiles to `C:/MCP/` directory for deployment