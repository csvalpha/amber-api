class RemoveBooks < ActiveRecord::Migration[7.2]
  def up
    drop_table :books

    names = %w[create read update destroy].map { |action| "book.#{action}" }
    Permission.where(name: names).destroy_all
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
