module Requests
  module JsonHelpers
    def json
      JSON.parse(request.body)
    end

    # The body of the last request made, for examples that make their own request instead of `request`
    def last_json
      JSON.parse(last_response.body)
    end

    def last_ids
      last_json['data'].map { |o| o['id'].to_i }
    end

    def json_object_ids
      @json_object_ids ||= json['data'].map { |o| o['id'].to_i }
    end

    def record_type(record)
      record.class.to_s.split('::').last.pluralize.underscore
    end
  end
end
