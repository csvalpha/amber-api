# The treasurer books an approved declaration in the accounts, independent of whether it is paid
class AddBookingToDeclarations < ActiveRecord::Migration[7.2]
  def change
    change_table :declarations, bulk: true do |t|
      t.string :booking_number
      t.datetime :booked_at
      t.references :booked_by, foreign_key: { to_table: :users, on_delete: :nullify }
    end
  end
end
