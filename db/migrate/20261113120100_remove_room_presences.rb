class RemoveRoomPresences < ActiveRecord::Migration[7.2]
  def up
    remove_foreign_key :board_room_presences, :users
    drop_table :board_room_presences
    drop_table :study_room_presences

    %w[board_room_presence study_room_presence].each do |model|
      %w[create read update destroy].each do |action|
        Permission.find_by(name: "#{model}.#{action}")&.destroy
      end
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
