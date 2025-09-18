# Configure Jira OAuth settings with environment variables or defaults
Rails.application.config.jira = {
  client_id: ENV['JIRA_CLIENT_ID'] || Rails.application.credentials.dig(:jira, :client_id),
  client_secret: ENV['JIRA_CLIENT_SECRET'] || Rails.application.credentials.dig(:jira, :client_secret),
  site: ENV['JIRA_SITE'] || 'https://api.atlassian.com',
  authorize_url: ENV['JIRA_AUTHORIZE_URL'] || 'https://auth.atlassian.com/authorize',
  token_url: ENV['JIRA_TOKEN_URL'] || 'https://auth.atlassian.com/oauth/token'
}
