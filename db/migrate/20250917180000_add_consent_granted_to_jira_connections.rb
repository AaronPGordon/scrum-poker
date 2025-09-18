class AddConsentGrantedToJiraConnections < ActiveRecord::Migration[7.1]
  def change
    add_column :jira_connections, :consent_granted, :boolean, default: false
  end
end
