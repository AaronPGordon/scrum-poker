class JiraConnection < ApplicationRecord
  belongs_to :user
  
  validates :access_token, presence: true
  validates :refresh_token, presence: true
  validates :account_id, presence: true, uniqueness: { scope: :user_id }
  
  def token_expired?
    token_expires_at.present? && token_expires_at < Time.current
  end

  def refresh_access_token!
    client = OAuth2::Client.new(
      Rails.application.credentials.jira[:client_id],
      Rails.application.credentials.jira[:client_secret],
      site: 'https://auth.atlassian.com',
      token_url: '/oauth/token'
    )

    oauth_token = OAuth2::AccessToken.new(
      client,
      access_token,
      refresh_token: refresh_token
    )

    new_token = oauth_token.refresh!
    
    update!(
      access_token: new_token.token,
      refresh_token: new_token.refresh_token,
      token_expires_at: Time.current + new_token.expires_in.seconds
    )
  end
end