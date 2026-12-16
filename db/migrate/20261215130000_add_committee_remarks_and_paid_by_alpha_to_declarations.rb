# Improvements to declarations from https://github.com/csvalpha/amber-ui/issues/1141
class AddCommitteeRemarksAndPaidByAlphaToDeclarations < ActiveRecord::Migration[7.2]
  def change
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
