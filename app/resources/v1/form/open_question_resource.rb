# frozen_string_literal: true

class V1::Form::OpenQuestionResource < V1::ApplicationResource
  self.model = Form::OpenQuestion

  with_timestamps

  attribute :question, :string, writable: true
  attribute :field_type, :string, writable: true
  attribute :required, :boolean, writable: true
  attribute :position, :integer, writable: true

  belongs_to :form, resource: V1::Form::FormResource, writable: true
  has_many :answers, resource: V1::Form::OpenQuestionAnswerResource, always_include_resource_ids: true

  def base_scope
    scope = super
    scope = scope.includes(:answers) if index_action?
    scope
  end
end
