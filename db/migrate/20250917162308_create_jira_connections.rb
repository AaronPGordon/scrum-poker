class CreateJiraConnections < ActiveRecord::Migration[7.1]
  def change
    create_table :jira_connections do |t|
      t.references :user, null: false, foreign_key: true
      t.string :access_token, null: false
      t.string :refresh_token, null: false
      t.datetime :token_expires_at
      t.string :account_id, null: false

      t.timestamps
    end
    
    add_index :jira_connections, :account_id, unique: true
  end
end