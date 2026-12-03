# Stores articles.pinned, groups.administrative and mail_aliases.smtp_enabled as timestamps, so we
# also know since when they were set (see https://github.com/csvalpha/amber-api/issues/436).
class ReplaceBooleanFlagsWithTimestamps < ActiveRecord::Migration[7.2]
  FLAGS = [
    %w[articles Article pinned],
    %w[groups Group administrative],
    %w[mail_aliases MailAlias smtp_enabled]
  ].freeze

  def up
    FLAGS.each do |table, item_type, flag|
      add_column table, :"#{flag}_at", :datetime

      # The flag was set at the last version that turned it on, which paper_trail stored in
      # object_changes. Records without such a version had it from the start.
      execute <<~SQL.squish
        UPDATE #{table} SET #{flag}_at = COALESCE(
          (SELECT MAX(versions.created_at) FROM versions
           WHERE versions.item_type = '#{item_type}' AND versions.item_id = #{table}.id
             AND versions.object_changes -> '#{flag}' ->> 1 = 'true'),
          #{table}.created_at
        )
        WHERE #{table}.#{flag} = TRUE
      SQL

      remove_column table, flag
    end
  end

  def down
    FLAGS.each do |table, _item_type, flag|
      add_column table, flag, :boolean, default: false, null: false
      execute "UPDATE #{table} SET #{flag} = TRUE WHERE #{flag}_at IS NOT NULL"
      remove_column table, :"#{flag}_at"
    end
  end
end
