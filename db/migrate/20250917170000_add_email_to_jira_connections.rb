class AddEmailToJiraConnections < ActiveRecord::Migration[7.1]
  def change
    add_column :jira_connections, :email, :string
  end
end
