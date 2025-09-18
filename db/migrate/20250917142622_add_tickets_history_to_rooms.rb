class AddTicketsHistoryToRooms < ActiveRecord::Migration[7.1]
  def change
    add_column :rooms, :tickets_history, :jsonb
  end
end
