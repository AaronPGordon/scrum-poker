class HealthController < ApplicationController
  skip_before_action :require_jira_auth
  
  def show
    health_status = {
      status: "ok",
      timestamp: Time.current,
      environment: Rails.env,
      database: database_connected?
    }

    render json: health_status
  end

  private

  def database_connected?
    ActiveRecord::Base.connection.active?
    "ok"
  rescue StandardError => e
    "error: #{e.message}"
  end
end
