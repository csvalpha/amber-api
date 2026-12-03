# Stores a yes/no flag as a nullable timestamp, so we also know since when it was set
# (see https://github.com/csvalpha/amber-api/issues/436).
#
#   timestamp_flag :pinned
#
# reads and writes the `pinned_at` column, but keeps the boolean interface the rest of the
# app and the API use: `pinned`, `pinned?`, `pinned = true`, `pinned_changed?(from:, to:)`,
# `saved_change_to_pinned?` and the scopes `pinned` / `not_pinned`. Setting the flag to true
# again keeps the original timestamp, setting it to false (or nil) clears it.
module TimestampFlag
  extend ActiveSupport::Concern

  class_methods do # rubocop:disable Metrics/BlockLength
    def timestamp_flag(name, column: :"#{name}_at")
      scope name, -> { where.not(column => nil) }
      scope :"not_#{name}", -> { where(column => nil) }

      define_timestamp_flag_accessors(name, column)
      define_timestamp_flag_change_tracking(name, column)
    end

    # Filters records on a timestamp flag, accepting the values a JSON:API filter or a boolean
    # gives (e.g. ['true'], 'false', true)
    def where_timestamp_flag(name, value)
      values = Array(value).map { |v| ActiveModel::Type::Boolean.new.cast(v) }.uniq
      return all if values.size != 1

      values.first ? public_send(name) : public_send(:"not_#{name}")
    end

    private

    def define_timestamp_flag_accessors(name, column)
      define_method(name) { self[column].present? }
      alias_method :"#{name}?", name

      define_method(:"#{name}=") do |value|
        self[column] = if ActiveModel::Type::Boolean.new.cast(value)
                         self[column] || attribute_in_database(column) || Time.zone.now
                       end
      end
    end

    def define_timestamp_flag_change_tracking(name, column)
      define_method(:"saved_change_to_#{name}?") do
        before, after = saved_change_to_attribute(column)
        before.present? != after.present?
      end
      define_method(:"#{name}_changed?") do |**options|
        was = attribute_in_database(column).present?
        now = public_send(name)
        was != now && options.fetch(:from, was) == was && options.fetch(:to, now) == now
      end
    end
  end
end
