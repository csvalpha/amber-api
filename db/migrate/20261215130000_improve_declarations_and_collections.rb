# Improvements to declarations and collections from https://github.com/csvalpha/amber-ui/issues/1141
class ImproveDeclarationsAndCollections < ActiveRecord::Migration[7.2]
  def change
    # The treasurer caps what a member pays per collection, the rest carries over to the next collection
    add_column :debit_collections, :max_user_amount, :decimal, precision: 8, scale: 2, null: false, default: 200
    # Set on the negative line that moves the part above the cap out of a finalized collection
    add_column :debit_transactions, :carried_over_at, :datetime
    # Set on the positive line that brings that part into the next collection
    # Unique, so two collections created at the same time can not both carry in the same line
    add_reference :debit_transactions, :carried_over_from, type: :integer,
                                                           foreign_key: { to_table: :debit_transactions },
                                                           index: { unique: true, where: 'deleted_at IS NULL' }

    # Only groups the treasurer marked can be chosen as the committee of a declaration
    add_column :groups, :declarations_allowed_at, :datetime

    change_table :declarations, bulk: true do |t|
      t.references :group, type: :integer, foreign_key: true
      t.text :remarks
      # Paid with Alpha's money or card: nothing to pay back to the member
      t.datetime :paid_by_alpha_at
    end
  end
end
