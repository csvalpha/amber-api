# Stores yes/no flags as timestamps, so we also know since when they were set, e.g. when a user gave
# consent (see https://github.com/csvalpha/amber-api/issues/436).
class ReplaceBooleanFlagsWithTimestamps < ActiveRecord::Migration[7.2]
  FLAGS = [
    %w[articles Article pinned pinned_at],
    %w[groups Group administrative administrative_at],
    %w[mail_aliases MailAlias smtp_enabled smtp_enabled_at],
    %w[users User ifes_data_sharing_preference ifes_data_sharing_consented_at],
    %w[users User info_in_almanak info_in_almanak_consented_at],
    %w[users User allow_sofia_sharing sofia_sharing_consented_at],
    %w[users User setup_complete setup_completed_at],
    %w[form_responses Form::Response completed completed_at]
  ].freeze

  def up
    FLAGS.each do |table, item_type, flag, column|
      add_column table, column, :datetime

      # The flag was set at the last version that turned it on, which paper_trail stored in
      # object_changes. Records without such a version had it from the start.
      execute <<~SQL.squish
        UPDATE #{table} SET #{column} = COALESCE(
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
    FLAGS.each do |table, _item_type, flag, column|
      add_column table, flag, :boolean, default: false, null: false
      execute "UPDATE #{table} SET #{flag} = TRUE WHERE #{column} IS NOT NULL"
      remove_column table, column
    end
  end
end
