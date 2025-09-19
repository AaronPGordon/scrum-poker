class JiraService
  STORY_POINTS_FIELD = 'customfield_10040' # This might need to be adjusted based on your Jira instance
  API_BASE_URL = 'https://api.atlassian.com'

  def initialize(jira_connection)
    @connection = jira_connection
    @client = setup_client
  end

  def get_cloud_id
    response = @client.get('oauth/token/accessible-resources') do |req|
      req.headers['Authorization'] = "Bearer #{@connection.access_token}"
      req.headers['Accept'] = 'application/json'
    end
    
    Rails.logger.info "Cloud response: #{response.body}"
    response.body.first['id']
  end

  def get_cloud_url
    response = @client.get('oauth/token/accessible-resources') do |req|
      req.headers['Authorization'] = "Bearer #{@connection.access_token}"
      req.headers['Accept'] = 'application/json'
    end
    
    Rails.logger.info "Cloud response: #{response.body}"
    response.body.first['url']
  end

  def search_issues(query, max_results = 5)
    retries = 0
    begin
      refresh_token_if_needed
      cloud_id = get_cloud_id
      cloud_url = get_cloud_url
      
      response = @client.get("ex/jira/#{cloud_id}/rest/api/3/issue/picker") do |req|
        req.headers['Authorization'] = "Bearer #{@connection.access_token}"
        req.headers['Accept'] = 'application/json'
        req.params['query'] = query
        req.params['currentJQL'] = ''
        req.params['showSubTasks'] = true
        req.params['showSubTaskParent'] = true
        req.params['maxResults'] = max_results
      end

      Rails.logger.info "Search response status: #{response.status}"
      
      if response.status == 200
        sections = response.body['sections'] || []
        issues = []
        
        sections.each do |section|
          next unless section['issues']
          section['issues'].each do |issue|
            issues << {
              key: issue['key'],
              summary: issue['summary'],
              url: "#{cloud_url}/browse/#{issue['key']}"
            }
          end
        end
        
        return issues
      end
      
      []
    rescue => e
      Rails.logger.error "Error searching issues: #{e.message}"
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

  def update_story_points(issue_key, points)
    retries = 0
    begin
      refresh_token_if_needed
      cloud_id = get_cloud_id
      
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