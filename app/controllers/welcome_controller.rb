class WelcomeController < ApplicationController
  skip_before_action :require_jira_auth

  def index
  end
end
