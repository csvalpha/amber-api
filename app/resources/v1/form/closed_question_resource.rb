# frozen_string_literal: true

class V1::Form::ClosedQuestionResource < V1::ApplicationResource
  self.model = Form::ClosedQuestion

  with_timestamps

  attribute :question, :string, writable: true
  attribute :field_type, :string, writable: true
  attribute :required, :boolean, writable: true
  attribute :position, :integer, writable: true

  belongs_to :form, resource: V1::Form::FormResource, writable: true
  has_many :options, resource: V1::Form::ClosedQuestionOptionResource, always_include_resource_ids: true

  def base_scope
    scope = super
    scope = scope.includes(:options) if index_action?
    scope
  end
end
