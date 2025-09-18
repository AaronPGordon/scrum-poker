module JiraAuthenticatable
  extend ActiveSupport::Concern

  included do
    before_action :require_jira_auth
  end

  private

  def require_jira_auth
    return if jira_authenticated?

    # Store the current path to redirect back after authentication
    session[:return_to] = request.fullpath
    
    # Use a flash notice that will persist through the OAuth redirect
    flash[:notice] = 'Please log in to Jira to continue'
    redirect_to auth_atlassian_path, method: :post
  end

  def jira_authenticated?
    Rails.logger.info "Checking Jira authentication for user: #{current_user&.id}"
    Rails.logger.info "Has Jira connection: #{current_user&.jira_connection.present?}"
    return false unless current_user&.jira_connection&.consent_granted
    
    # Check if token is expired
    if current_user.jira_connection.token_expired?
      Rails.logger.info "Token is expired, attempting refresh"
      begin
        current_user.jira_connection.refresh_access_token!
        Rails.logger.info "Token refresh successful"
      rescue => e
        Rails.logger.error "Failed to refresh Jira token: #{e.message}"
        return false
      end
    end

    true
  end
end
