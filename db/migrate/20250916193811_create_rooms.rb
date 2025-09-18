 class CreateRooms < ActiveRecord::Migration[7.1]
  def change
    create_table :rooms do |t|
      t.string :name
      t.string :join_code
      t.string :host_id
      t.jsonb :current_ticket, default: {}
      t.boolean :estimates_revealed, default: false

      t.timestamps
    end
    add_index :rooms, :join_code
  end
end
