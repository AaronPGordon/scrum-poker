class User < ApplicationRecord
  has_one :jira_connection, dependent: :destroy
  
  validates :session_id, presence: true, uniqueness: true
end
