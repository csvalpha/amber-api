class RemoveRoomPresences < ActiveRecord::Migration[7.2]
  def up
    remove_foreign_key :board_room_presences, :users
    drop_table :board_room_presences
    drop_table :study_room_presences

    names = %w[board_room_presence study_room_presence].product(%w[create read update destroy])
                                                       .map { |model, action| "#{model}.#{action}" }
    Permission.where(name: names).destroy_all
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
