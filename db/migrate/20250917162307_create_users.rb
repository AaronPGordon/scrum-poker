class CreateUsers < ActiveRecord::Migration[7.1]
  def change
    create_table :users do |t|
      t.string :session_id, null: false
      t.string :name
      t.string :email

      t.timestamps
    end

    add_index :users, :session_id, unique: true
  end
end
