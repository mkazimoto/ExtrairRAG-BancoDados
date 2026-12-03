# Product Overview

## TOTVS RM MCP Server

A Model Context Protocol (MCP) server for querying the TOTVS RM ERP database schema and business rules. This server enables language models to access database metadata without direct database connections, using locally cached documentation extracted from the TOTVS RM database.

### Core Functionality
- **Database Schema Access**: Search and retrieve table schemas, columns, primary keys, and foreign keys
- **Business Rules**: Access field validation rules and possible values for table columns  
- **SQL Validation**: Validate T-SQL syntax without executing queries
- **Module Navigation**: Browse ERP modules and table prefixes
- **Documentation Extraction**: Generate Markdown documentation from the live database

### Key Features
- **Dual Transport Support**: Works in both stdio (direct CLI) and HTTP modes (StreamableHTTP)
- **Security**: All tools operate without database connections, using local documentation files
- **Extensibility**: Includes skills for specialized database operations
- **VS Code Integration**: Compatible with GitHub Copilot and other MCP clients

### Target Users
- Developers working with TOTVS RM databases
- AI assistants that need database context
- Technical documentation teams
- ERP consultants and analysts