# Stores a yes/no flag as the time it was turned on (#436). `timestamp_flag :pinned` keeps the
# boolean interface (`pinned`, `pinned?`, `pinned=` and the `pinned` scope) on the `pinned_at` column.
module TimestampFlag
  extend ActiveSupport::Concern

  included { class_attribute :timestamp_flags, default: {} }

  class_methods do
    def timestamp_flag(name, column: :"#{name}_at")
      self.timestamp_flags = timestamp_flags.merge(name.to_s => column)
      scope name, -> { where.not(column => nil) }
      define_timestamp_flag_accessors(name, column)
    end

    private

    def define_timestamp_flag_accessors(name, column)
      define_method(name) { self[column].present? }
      alias_method :"#{name}?", name
      define_method(:"#{name}=") do |value|
        self[column] = (self[column] || Time.zone.now if ActiveModel::Type::Boolean.new.cast(value))
      end
    end
  end
end
