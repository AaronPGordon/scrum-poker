class OauthCallbacksController < ApplicationController
  skip_before_action :require_jira_auth
  skip_before_action :verify_authenticity_token, only: [:create]
  
  protect_from_forgery with: :exception, except: :create # Allow the callback from Atlassian

  def atlassian
    client = OAuth2::Client.new(
      Rails.application.config.jira[:client_id],
      Rails.application.config.jira[:client_secret],
      site: Rails.application.config.jira[:site],
      authorize_url: Rails.application.config.jira[:authorize_url],
      token_url: Rails.application.config.jira[:token_url]
    )

    redirect_to client.auth_code.authorize_url(
      audience: 'api.atlassian.com',
      response_type: 'code',
      prompt: current_user&.jira_connection&.consent_granted? ? nil : 'consent',  # Only show consent screen if not previously granted
      login_hint: 'jira.atlassian.com',
      product: 'jira',
      scope: 'read:me read:jira-work offline_access',  # Removed write:jira-work as it's not needed for story point viewing
      redirect_uri: "#{request.base_url}/auth/atlassian/callback",
      state: SecureRandom.hex(24)
    ), allow_other_host: true
  end

  def create
    Rails.logger.info "OAuth callback received with code: #{params[:code].present?}"
    Rails.logger.info "Full params: #{params.inspect}"
    
    client = OAuth2::Client.new(
      Rails.application.config.jira[:client_id],
      Rails.application.config.jira[:client_secret],
      site: Rails.application.config.jira[:site],
      token_url: Rails.application.config.jira[:token_url]
    )

    begin
      token = client.auth_code.get_token(
        params[:code],
        redirect_uri: "#{request.base_url}/auth/atlassian/callback",
        grant_type: 'authorization_code'
      )
      Rails.logger.info "Successfully obtained OAuth token"

      # Get the user's Atlassian account ID
      response = token.get('https://api.atlassian.com/me', headers: {
        'Accept' => 'application/json'
      })
      Rails.logger.info "User info response status: #{response.status}"
      Rails.logger.info "User info response headers: #{response.headers}"
      user_info = response.parsed
      Rails.logger.info "Successfully fetched user info: #{user_info.inspect}"
      
      # First try to find an existing connection for this account
      jira_connection = JiraConnection.find_by(account_id: user_info['account_id'])
      
      if jira_connection && jira_connection.user != current_user
        # If connection exists but belongs to another user, destroy it
        jira_connection.destroy
        jira_connection = nil
      end
      
      # Create or update the connection for the current user
      jira_connection ||= JiraConnection.find_or_initialize_by(user: current_user)
      jira_connection.update!(
        access_token: token.token,
        refresh_token: token.refresh_token,
        token_expires_at: Time.current + token.expires_in.seconds,
        account_id: user_info['account_id'],
        email: user_info['email'],
        consent_granted: true
      )
      Rails.logger.info "Successfully updated Jira connection for user #{current_user.id}"

      # Redirect back to the stored path or root
      redirect_to(session.delete(:return_to) || root_path, notice: 'Successfully connected to Jira!')
    rescue => e
      Rails.logger.error "Failed to connect to Jira: #{e.message}"
      Rails.logger.error "Error details: #{e.inspect}"
      Rails.logger.error "Error backtrace: #{e.backtrace.join("\n")}"
      redirect_to root_path, alert: "Failed to connect to Jira: #{e.message}"
    end
  end

  def failure
    redirect_to root_path, alert: "Failed to connect to Jira: #{params[:message]}"
  end

  def destroy
    if current_user&.jira_connection
      current_user.jira_connection.destroy
      redirect_to root_path, notice: 'Successfully disconnected from Jira'
    else
      redirect_to root_path, alert: 'No Jira connection found'
    end
  end
end