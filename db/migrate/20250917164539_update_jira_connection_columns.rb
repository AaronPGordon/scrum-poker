class UpdateJiraConnectionColumns < ActiveRecord::Migration[7.1]
  def change
    # Drop and recreate columns without encryption
    remove_column :jira_connections, :access_token
    remove_column :jira_connections, :refresh_token
    add_column :jira_connections, :access_token, :string, null: false
    add_column :jira_connections, :refresh_token, :string, null: false
  end
end
