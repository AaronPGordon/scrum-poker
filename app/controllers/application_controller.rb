class ApplicationController < ActionController::Base
  include JiraAuthenticatable
  
  helper_method :current_user, :jira_authenticated?

  private

  def current_user
    @current_user ||= User.find_or_create_by(session_id: session.id.to_s)
  end
end
