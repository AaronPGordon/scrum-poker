# Scrum Poker

A real-time planning poker application with Jira integration.

## Environment Variables

### Database Configuration
- `DATABASE_URL`: Full PostgreSQL connection URL (e.g., "postgres://user:pass@localhost:5432/scrum_development")
- `SCRUM_DATABASE_PASSWORD`: Database password (if not using DATABASE_URL)

### Redis Configuration
- `REDIS_URL`: Full Redis connection URL (e.g., "redis://:password@localhost:6379/1")
Or individual components:
- `REDIS_HOST`: Redis host
- `REDIS_PORT`: Redis port
- `REDIS_PASSWORD`: Redis password
- `REDIS_DB`: Redis database number

### Jira Configuration
- `JIRA_CLIENT_ID`: Your Jira OAuth client ID
- `JIRA_CLIENT_SECRET`: Your Jira OAuth client secret
- `JIRA_SITE`: Jira API endpoint (defaults to 'https://api.atlassian.com')
- `JIRA_AUTHORIZE_URL`: Jira authorization endpoint (defaults to 'https://auth.atlassian.com/authorize')
- `JIRA_TOKEN_URL`: Jira token endpoint (defaults to 'https://auth.atlassian.com/oauth/token')

## Development

### Prerequisites
- Ruby 3.x
- PostgreSQL
- Redis
- Node.js & Yarn

### Setup
1. Clone the repository
2. Install dependencies:
   ```bash
   bundle install
   yarn install
   ```
3. Set up the database:
   ```bash
   rails db:create db:migrate
   ```
4. Start the development server:
   ```bash
   ./bin/dev
   ```

## Testing
Run the test suite with:
```bash
rails test
```

## Deployment
The application can be deployed using Docker and Kubernetes. See the `charts/` directory for Helm configuration.