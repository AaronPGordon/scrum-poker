class JiraService
  STORY_POINTS_FIELD = 'customfield_10040' # This might need to be adjusted based on your Jira instance
  API_BASE_URL = 'https://api.atlassian.com'

  def initialize(jira_connection)
    @connection = jira_connection
    @client = setup_client
  end

  def update_story_points(issue_key, points)
    retries = 0
    begin
      refresh_token_if_needed
      
      # First, get the cloud ID
      cloud_response = @client.get('oauth/token/accessible-resources') do |req|
        req.headers['Authorization'] = "Bearer #{@connection.access_token}"
        req.headers['Accept'] = 'application/json'
      end

      Rails.logger.info "Cloud response: #{cloud_response.body}"
      cloud_id = cloud_response.body.first['id']
      
      # Then update the story points
      response = @client.put do |req|
        req.url "ex/jira/#{cloud_id}/rest/api/3/issue/#{issue_key}"
        req.headers['Accept'] = 'application/json'
        req.headers['Content-Type'] = 'application/json'
        req.headers['Authorization'] = "Bearer #{@connection.access_token}"
        req.body = {
          fields: {
            STORY_POINTS_FIELD => points.to_f
          }
        }.to_json
      end

      Rails.logger.info "Update response status: #{response.status}"
      Rails.logger.info "Update response body: #{response.body}"

      return true if response.status == 204
      false
    rescue => e
      Rails.logger.error "Error updating story points: #{e.message}"
      Rails.logger.error "Error backtrace: #{e.backtrace.join("\n")}"
      if retries < 2 && e.is_a?(OAuth2::Error)
        retries += 1
        @connection.refresh_access_token!
        retry
      else
        raise e
      end
    end
  end

  private

  def setup_client
    Faraday.new(url: API_BASE_URL) do |faraday|
      faraday.request :json
      faraday.response :json
      faraday.adapter Faraday.default_adapter
    end
  end

  def refresh_token_if_needed
    @connection.refresh_access_token! if @connection.token_expired?
  end
end