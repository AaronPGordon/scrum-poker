class SessionsController < ApplicationController
  skip_before_action :require_jira_auth

  def destroy
    reset_session
    redirect_to root_path, notice: 'Successfully logged out'
  end
end
